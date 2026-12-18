from app.domain.entities.portfolio import ClientCompany
from app.domain.tenant import TenantContext
from app.ports.knowledge_graph import KnowledgeGraph
from app.ports.portfolio_repository import PortfolioRepository


class PortfolioService:
    def __init__(self, repository: PortfolioRepository, graph: KnowledgeGraph) -> None:
        self._repository = repository
        self._graph = graph

    def list_companies(self, tenant: TenantContext) -> list[ClientCompany]:
        return self._repository.list_client_companies(tenant)

    def register_company(self, tenant: TenantContext, company: ClientCompany) -> ClientCompany:
        if not company.name.strip():
            raise ValueError("El nombre de la empresa es obligatorio")
        saved = self._repository.add_client_company(tenant, company)
        self._graph.upsert_client_company(tenant, saved.id, saved.name)
        return saved
