from sqlalchemy import select
from sqlalchemy.orm import Session

from app.adapters.db.models import ClientCompanyORM
from app.domain.entities.portfolio import ClientCompany
from app.domain.tenant import TenantContext


class SqlAlchemyPortfolioRepository:
    def __init__(self, session: Session) -> None:
        self._session = session

    def list_client_companies(self, tenant: TenantContext) -> list[ClientCompany]:
        rows = self._session.scalars(
            select(ClientCompanyORM).where(
                ClientCompanyORM.organization_id == tenant.organization_id
            )
        ).all()
        return [ClientCompany(id=row.id, name=row.name, tax_id=row.tax_id) for row in rows]

    def add_client_company(self, tenant: TenantContext, company: ClientCompany) -> ClientCompany:
        row = ClientCompanyORM(
            id=company.id,
            organization_id=tenant.organization_id,
            name=company.name,
            tax_id=company.tax_id,
        )
        self._session.add(row)
        self._session.commit()
        return company
