"""Configuración común de OpenTelemetry hacia Langfuse por OTLP/HTTP."""

import base64

from opentelemetry import trace
from opentelemetry.exporter.otlp.proto.http.trace_exporter import OTLPSpanExporter
from opentelemetry.sdk.resources import Resource
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor

from app.config import get_settings

_configured = False


def _build_otlp_exporter() -> OTLPSpanExporter:
    settings = get_settings()

    # El endpoint configurado representa la raíz OTLP.
    # El exporter necesita la ruta específica para trazas.
    endpoint = settings.otel_exporter_otlp_endpoint.rstrip("/")

    if not endpoint.endswith("/v1/traces"):
        endpoint = f"{endpoint}/v1/traces"

    headers = {}

    # Langfuse utiliza autenticación HTTP Basic.
    if settings.langfuse_public_key and settings.langfuse_secret_key:
        credentials = (
            f"{settings.langfuse_public_key}:{settings.langfuse_secret_key}"
        )
        encoded_credentials = base64.b64encode(
            credentials.encode("utf-8")
        ).decode("ascii")

        headers["Authorization"] = f"Basic {encoded_credentials}"

    return OTLPSpanExporter(
        endpoint=endpoint,
        headers=headers,
    )


def configure_telemetry() -> None:
    global _configured

    settings = get_settings()

    if _configured or not settings.otel_enabled:
        return

    provider = TracerProvider(
        resource=Resource.create(
            {"service.name": settings.otel_service_name}
        )
    )

    provider.add_span_processor(
        BatchSpanProcessor(_build_otlp_exporter())
    )

    trace.set_tracer_provider(provider)
    _configured = True


def instrument_fastapi(app, engine=None) -> None:
    settings = get_settings()

    if not settings.otel_enabled:
        return

    configure_telemetry()

    from opentelemetry.instrumentation.fastapi import FastAPIInstrumentor

    FastAPIInstrumentor.instrument_app(app)

    if engine is not None:
        from opentelemetry.instrumentation.sqlalchemy import (
            SQLAlchemyInstrumentor,
        )

        SQLAlchemyInstrumentor().instrument(engine=engine)


def instrument_celery() -> None:
    settings = get_settings()

    if not settings.otel_enabled:
        return

    configure_telemetry()

    from opentelemetry.instrumentation.celery import CeleryInstrumentor

    CeleryInstrumentor().instrument()