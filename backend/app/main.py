from contextlib import asynccontextmanager

from fastapi import FastAPI

from app.adapters.db.session import engine
from app.adapters.graph.driver import close_driver
from app.adapters.http.portfolio import router as portfolio_router
from app.config import get_settings
from app.observability import instrument_fastapi


@asynccontextmanager
async def lifespan(app: FastAPI):
    yield
    close_driver()


def create_app() -> FastAPI:
    settings = get_settings()
    app = FastAPI(title=f"{settings.app_name} API", version="0.1.0", lifespan=lifespan)

    @app.get("/health", tags=["system"])
    def health() -> dict[str, str]:
        return {"status": "ok"}

    app.include_router(portfolio_router, prefix="/api")
    instrument_fastapi(app, engine=engine)
    return app


app = create_app()
