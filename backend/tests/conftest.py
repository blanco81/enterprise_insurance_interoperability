"""Configuración del entorno para ejecutar las pruebas."""

import os

os.environ.setdefault("APP_ENV", "test")
os.environ.setdefault("OTEL_ENABLED", "false")

os.environ.setdefault(
    "DATABASE_URL",
    "sqlite+pysqlite:///:memory:",
)

os.environ.setdefault("NEO4J_PASSWORD", "test-password")
os.environ.setdefault("REDIS_URL", "redis://localhost:6379/1")
os.environ.setdefault("CELERY_BROKER_URL", "redis://localhost:6379/2")
os.environ.setdefault("CELERY_RESULT_BACKEND", "redis://localhost:6379/3")