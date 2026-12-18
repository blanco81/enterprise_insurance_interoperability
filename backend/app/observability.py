"""Configuración común de OpenTelemetry hacia Langfuse por OTLP/HTTP."""
from opentelemetry import trace
from opentelemetry.exporter.otlp.proto.http.trace_exporter import OTLPSpanExporter
from opentelemetry.sdk.resources import Resource
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor
from app.config import get_settings

_configured = False

def configure_telemetry() -> None:
    global _configured
    settings = get_settings()
    if _configured or not settings.otel_enabled:
        return
    provider = TracerProvider(resource=Resource.create({"service.name": settings.otel_service_name}))
    provider.add_span_processor(BatchSpanProcessor(OTLPSpanExporter()))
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
        from opentelemetry.instrumentation.sqlalchemy import SQLAlchemyInstrumentor
        SQLAlchemyInstrumentor().instrument(engine=engine)

def instrument_celery() -> None:
    settings = get_settings()
    if not settings.otel_enabled:
        return
    configure_telemetry()
    from opentelemetry.instrumentation.celery import CeleryInstrumentor
    CeleryInstrumentor().instrument()
