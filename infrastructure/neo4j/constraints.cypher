// Restricciones e índices del grafo de cartera. Aplicación idempotente.
CREATE CONSTRAINT organization_id IF NOT EXISTS FOR (n:Organization) REQUIRE n.id IS UNIQUE;
CREATE CONSTRAINT client_company_id IF NOT EXISTS FOR (n:ClientCompany) REQUIRE n.id IS UNIQUE;
CREATE CONSTRAINT insurer_id IF NOT EXISTS FOR (n:Insurer) REQUIRE n.id IS UNIQUE;
CREATE CONSTRAINT policy_id IF NOT EXISTS FOR (n:Policy) REQUIRE n.id IS UNIQUE;
CREATE CONSTRAINT coverage_id IF NOT EXISTS FOR (n:Coverage) REQUIRE n.id IS UNIQUE;
CREATE CONSTRAINT asset_id IF NOT EXISTS FOR (n:Asset) REQUIRE n.id IS UNIQUE;
CREATE CONSTRAINT risk_id IF NOT EXISTS FOR (n:Risk) REQUIRE n.id IS UNIQUE;
CREATE CONSTRAINT evidence_id IF NOT EXISTS FOR (n:Evidence) REQUIRE n.id IS UNIQUE;

CREATE INDEX client_company_tenant_id IF NOT EXISTS FOR (n:ClientCompany) ON (n.tenant_id);
CREATE INDEX insurer_tenant_id IF NOT EXISTS FOR (n:Insurer) ON (n.tenant_id);
CREATE INDEX policy_tenant_id IF NOT EXISTS FOR (n:Policy) ON (n.tenant_id);
CREATE INDEX coverage_tenant_id IF NOT EXISTS FOR (n:Coverage) ON (n.tenant_id);
CREATE INDEX asset_tenant_id IF NOT EXISTS FOR (n:Asset) ON (n.tenant_id);
CREATE INDEX risk_tenant_id IF NOT EXISTS FOR (n:Risk) ON (n.tenant_id);
CREATE INDEX evidence_tenant_id IF NOT EXISTS FOR (n:Evidence) ON (n.tenant_id);
