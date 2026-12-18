from typing import Protocol

from app.domain.entities.portfolio import ClientCompany
from app.domain.tenant import TenantContext


class PortfolioRepository(Protocol):
    def list_client_companies(self, tenant: TenantContext) -> list[ClientCompany]: ...
    def add_client_company(
        self, tenant: TenantContext, company: ClientCompany
    ) -> ClientCompany: ...
