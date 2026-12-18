from typing import Any, Protocol

from app.domain.tenant import TenantContext


class KnowledgeGraph(Protocol):
    def upsert_client_company(self, tenant: TenantContext, company_id: str, name: str) -> None: ...
    def list_client_companies(self, tenant: TenantContext) -> list[dict[str, Any]]: ...
