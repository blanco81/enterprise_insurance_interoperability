from collections.abc import Generator
from fastapi import Depends
from sqlalchemy.orm import Session
from app.adapters.db.repository import SqlAlchemyPortfolioRepository
from app.adapters.db.session import SessionLocal
from app.adapters.graph.driver import driver
from app.adapters.graph.repository import Neo4jKnowledgeGraph
from app.config import get_settings
from app.domain.tenant import TenantContext
from app.services.portfolio import PortfolioService

def get_tenant_context() -> TenantContext:
    return TenantContext(organization_id=get_settings().dev_tenant_id)

def get_db() -> Generator[Session, None, None]:
    session = SessionLocal()
    try:
        yield session
    finally:
        session.close()

def get_portfolio_service(session: Session = Depends(get_db)) -> PortfolioService:
    settings = get_settings()
    return PortfolioService(SqlAlchemyPortfolioRepository(session),
                            Neo4jKnowledgeGraph(driver, settings.neo4j_database))
