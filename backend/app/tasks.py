"""Tareas base: los casos de uso reales se incorporarán por módulo."""

from app.worker import celery_app


@celery_app.task(name="system.healthcheck")
def healthcheck_task() -> dict[str, str]:
    return {"status": "ok"}
