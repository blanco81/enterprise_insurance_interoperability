from typing import Any

from neo4j import Driver

from app.domain.tenant import TenantContext


class Neo4jKnowledgeGraph:
    """Adaptador Neo4j. Todas las operaciones reciben el tenant explícitamente."""

    def __init__(self, driver: Driver, database: str = "neo4j") -> None:
        self._driver = driver
        self._database = database

    def upsert_client_company(self, tenant: TenantContext, company_id: str, name: str) -> None:
        query = """
        MERGE (o:Organization {id: $tenant_id})
        MERGE (c:ClientCompany {id: $company_id, tenant_id: $tenant_id})
        SET c.name = $name, c.updated_at = datetime()
        MERGE (o)-[:HAS_CLIENT]->(c)
        """
        with self._driver.session(database=self._database) as session:
            session.run(
                query, company_id=company_id, tenant_id=tenant.organization_id, name=name
            ).consume()

    def list_client_companies(self, tenant: TenantContext) -> list[dict[str, Any]]:
        query = """
        MATCH (c:ClientCompany {tenant_id: $tenant_id})
        RETURN c.id AS id, c.name AS name ORDER BY c.name
        """
        with self._driver.session(database=self._database) as session:
            return [
                record.data() for record in session.run(query, tenant_id=tenant.organization_id)
            ]
