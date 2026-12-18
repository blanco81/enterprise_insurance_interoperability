"""Punto de entrada del worker Celery del monolito."""

from celery import Celery

from app.config import get_settings
from app.observability import instrument_celery

settings = get_settings()
celery_app = Celery(
    "portfolio",
    broker=settings.celery_broker_url,
    backend=settings.celery_result_backend,
    include=["app.tasks"],
)
celery_app.conf.update(
    task_serializer="json",
    result_serializer="json",
    accept_content=["json"],
    task_acks_late=True,
    worker_prefetch_multiplier=1,
    task_create_missing_queues=True,
)
instrument_celery()
