from uuid import uuid4

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field

from app.adapters.factory import get_portfolio_service, get_tenant_context
from app.domain.entities.portfolio import ClientCompany
from app.domain.tenant import TenantContext
from app.services.portfolio import PortfolioService

router = APIRouter(prefix="/portfolio", tags=["portfolio"])


class ClientCompanyIn(BaseModel):
    name: str = Field(min_length=1, max_length=250)
    tax_id: str | None = Field(default=None, max_length=32)


class ClientCompanyOut(BaseModel):
    id: str
    name: str
    tax_id: str | None = None


@router.get("/companies", response_model=list[ClientCompanyOut])
def list_companies(
    service: PortfolioService = Depends(get_portfolio_service),
    tenant: TenantContext = Depends(get_tenant_context),
):
    return service.list_companies(tenant)


@router.post("/companies", response_model=ClientCompanyOut, status_code=201)
def create_company(
    payload: ClientCompanyIn,
    service: PortfolioService = Depends(get_portfolio_service),
    tenant: TenantContext = Depends(get_tenant_context),
):
    try:
        company = ClientCompany(id=str(uuid4()), name=payload.name.strip(), tax_id=payload.tax_id)
        return service.register_company(tenant, company)
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc
