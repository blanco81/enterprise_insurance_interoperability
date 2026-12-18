import pytest

from app.domain.entities.portfolio import ClientCompany, EpistemicStatus, Evidence
from app.domain.tenant import TenantContext


def test_tenant_context_requires_organization_id():
    with pytest.raises(ValueError):
        TenantContext("")


def test_client_company_is_domain_entity():
    company = ClientCompany(id="company-1", name="Empresa de prueba", tax_id="00000000000100")
    assert company.name == "Empresa de prueba"


def test_evidence_defaults_to_declared():
    evidence = Evidence(id="e-1", source_type="document", source_reference="doc-1")
    assert evidence.epistemic_status == EpistemicStatus.DECLARED
