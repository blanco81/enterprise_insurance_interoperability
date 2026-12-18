#!/usr/bin/env bash
# ============================================================================
# scaffold_insurance_monorepo.sh
# Esqueleto inicial para la Plataforma de Inteligencia de Cartera Empresarial
# Monolito modular + arquitectura hexagonal + FastAPI + NuxtJS
# Persistencia relacional PostgreSQL y grafo de conocimiento Neo4j/Cypher.
#
# Uso:
#   ./scaffold_insurance_monorepo.sh <nombre-proyecto> ["descripción"]
#
# Ejemplo:
#   ./scaffold_insurance_monorepo.sh portfolio-intelligence
# ============================================================================
set -euo pipefail

uso() {
  cat <<'HELP'
Uso:
  ./scaffold_insurance_monorepo.sh <nombre-proyecto> ["descripción"]

Genera un monorepo con:
  - backend FastAPI organizado mediante arquitectura hexagonal
  - dominio inicial: Organization, ClientCompany, Insurer, Policy,
    Coverage, Asset, Risk y Evidence
  - PostgreSQL + SQLAlchemy + Alembic
  - Neo4j Community + Cypher + restricciones versionadas
  - contexto organizacional (tenant context) desde el inicio
  - frontend Nuxt 3
  - Docker Compose, Makefile, tests y documentación

El script no instala dependencias ni necesita conexión a Internet.
HELP
}

case "${1:-}" in -h|--help) uso; exit 0;; esac
if [[ $# -lt 1 ]]; then uso >&2; exit 1; fi

PROJECT="$1"
DESCRIPTION="${2:-Plataforma de inteligencia de cartera empresarial multicompañía.}"
if [[ ! "$PROJECT" =~ ^[a-z][a-z0-9-]*$ ]]; then
  echo "ERROR: usa kebab-case: portfolio-intelligence" >&2
  exit 1
fi
ROOT="$PROJECT"
DB_NAME="${PROJECT//-/_}"
mkdir -p "$ROOT"

# Escribe solo archivos nuevos: permite volver a ejecutar el scaffold sin
# sobrescribir cambios realizados manualmente.
write_file() {
  local path="$1"
  if [[ -e "$path" ]]; then
    echo "  = $path (existente; se conserva)"
    cat >/dev/null
    return 0
  fi
  mkdir -p "$(dirname "$path")"
  cat > "$path"
  echo "  + $path"
}

section() { printf '\n==> %s\n' "$1"; }

# Sustituye marcadores únicamente en archivos generados con placeholders.
replace_project_tokens() {
  local f="$1"
  PROJECT_ESC=${PROJECT//&/\\&}
  DESCRIPTION_ESC=${DESCRIPTION//\\/\\\\}
  DESCRIPTION_ESC=${DESCRIPTION_ESC//&/\\&}
  sed -i \
    -e "s|__PROJECT__|$PROJECT_ESC|g" \
    -e "s|__DESCRIPTION__|$DESCRIPTION_ESC|g" \
    -e "s|__DB_NAME__|$DB_NAME|g" "$f"
}

section "Raíz del monorepo"
write_file "$ROOT/README.md" <<'EOF'
# __PROJECT__

__DESCRIPTION__

Monorepo para una plataforma de inteligencia de cartera empresarial
multicompañía. Backend y frontend forman una única solución; el backend se
organiza como monolito modular con arquitectura hexagonal.

## Stack inicial

- Backend: Python 3.14.4, FastAPI, Pydantic, SQLAlchemy, Alembic.
- Persistencia relacional: PostgreSQL.
- Grafo de conocimiento: Neo4j Community y Cypher.
- Frontend: Nuxt 3, TypeScript y Pinia.
- Infraestructura local: Docker Compose.

## Inicio

```bash
cp .env.example .env
docker compose up --build
```

- Frontend: http://localhost:3000
- API: http://localhost:8000
- Documentación API: http://localhost:8000/docs
- PostgreSQL: localhost:5432
- Neo4j Browser: http://localhost:7474

## Dominio inicial

`Organization` representa la correduría y el contexto de aislamiento.
`ClientCompany` representa la empresa asegurada. El modelo incorpora además
`Insurer`, `Policy`, `Coverage`, `Asset`, `Risk` y `Evidence`.

## Responsabilidades de persistencia

- PostgreSQL: organizaciones, metadatos operativos y relacionales, documentos,
  ejecuciones y simulaciones futuras.
- Neo4j: relaciones de cartera y conocimiento entre empresas, pólizas,
  aseguradoras, coberturas, activos, riesgos y evidencias.
- Los documentos originales se almacenarán fuera de ambas bases; PostgreSQL
  conservará sus metadatos y referencias.

No duplicar automáticamente todos los atributos en ambas bases. Cada caso de
uso debe definir qué almacén es fuente de verdad para cada dato.

## Tenancy y seguridad

El contexto de organización se introduce desde el primer caso de uso. Las
consultas de negocio deben recibir un `TenantContext`; no se acepta un
`tenant_id` arbitrario desde el cuerpo HTTP. La autenticación y autorización
completas se incorporarán en una etapa posterior, pero el entorno inicial no
debe exponerse públicamente ni utilizar datos personales reales sin controles.

Usar datos sintéticos por defecto. Aplicar minimización, trazabilidad,
retención y controles de tratamiento conforme a la LGPD desde el diseño.

## Evolución

1. Completar casos de uso y validaciones del dominio.
2. Incorporar documentos, extracción y evidencias.
3. Añadir consulta en lenguaje natural/RAG agéntico con herramientas de solo
   lectura y consultas parametrizadas.
4. Añadir simulación determinista con supuestos explícitos.
5. Incorporar autenticación, autorización, roles y permisos antes de un uso
   multiusuario o despliegue público.

## Convenciones

Código y nombres técnicos en inglés; documentación y comentarios en español.
EOF
replace_project_tokens "$ROOT/README.md"

write_file "$ROOT/DECISIONS.md" <<'EOF'
# Decisiones de arquitectura

## D01 — Monolito modular hexagonal

Una aplicación FastAPI con `domain`, `ports`, `services` y `adapters`. No se
introducen microservicios ni un framework adicional de inyección.

## D02 — PostgreSQL y Neo4j con responsabilidades explícitas

PostgreSQL persiste datos relacionales y metadatos operativos. Neo4j mantiene
las relaciones del grafo de conocimiento. No se replica el mismo modelo
completo en ambos motores sin una necesidad concreta.

## D03 — Neo4j y Cypher

Neo4j Community es el motor inicial del grafo. Cypher es el lenguaje de
consulta. Las restricciones se versionan en `neo4j/constraints/`, separadas
de las migraciones Alembic.

## D04 — Contexto organizacional desde el inicio

`Organization` es el tenant. Los casos de uso reciben un `TenantContext`
construido en el backend. No se confía en un identificador de organización
suministrado libremente por el cliente HTTP. Las consultas deben filtrar por
organización y las pruebas deben comprobar aislamiento entre tenants.

## D05 — Autenticación y autorización aplazadas, no la seguridad

La autenticación, sesiones, roles y permisos funcionales se implementarán
posteriormente. Desde el inicio se mantienen separación organizacional,
configuración segura, datos sintéticos, auditoría técnica y protección del
entorno local.

## D06 — Temporalidad y procedencia

Distinguir la vigencia en el mundo real (`valid_from`, `valid_to`) del momento
en que el sistema registró el dato (`recorded_at`). Los cambios contractuales
se representarán como eventos/documentos de modificación vinculados a la
póliza, evitando crear simultáneamente varias abstracciones de versión sin
necesidad demostrada.

## D07 — LGPD y minimización

Usar datos sintéticos o anonimizados en pruebas. Los datos seudonimizados
siguen requiriendo protección. No registrar contenido documental sensible en
logs ni enviar datos personales a proveedores externos sin evaluación previa.
EOF

write_file "$ROOT/.env.example" <<'EOF'
APP_NAME=__PROJECT__
APP_ENV=development
API_PORT=8000
FRONTEND_PORT=3000

POSTGRES_DB=__DB_NAME__
POSTGRES_USER=app
POSTGRES_PASSWORD=app_local_only
DATABASE_URL=postgresql+psycopg://app:app_local_only@db:5432/__DB_NAME__

NEO4J_URI=bolt://neo4j:7687
NEO4J_USER=neo4j
NEO4J_PASSWORD=neo4j_local_only
NEO4J_DATABASE=neo4j

CORS_ORIGINS=["http://localhost:3000"]
EOF
replace_project_tokens "$ROOT/.env.example"

write_file "$ROOT/.gitignore" <<'EOF'
.env
.venv/
__pycache__/
*.py[cod]
.pytest_cache/
.ruff_cache/
.mypy_cache/
node_modules/
.nuxt/
.output/
dist/
coverage.xml
htmlcov/
.idea/
.vscode/
.DS_Store
storage/
EOF

write_file "$ROOT/.python-version" <<'EOF'
3.14.4
EOF

write_file "$ROOT/Makefile" <<'EOF'
.PHONY: up down logs ps test lint format smoke

up:
	docker compose up --build -d

down:
	docker compose down

logs:
	docker compose logs -f --tail=100

ps:
	docker compose ps

test:
	docker compose exec api pytest -q

lint:
	docker compose exec api ruff check app tests

format:
	docker compose exec api ruff format app tests

smoke:
	bash scripts/smoke_stack.sh
EOF

write_file "$ROOT/docker-compose.yml" <<'EOF'
services:
  db:
    image: postgres:16-alpine
    environment:
      POSTGRES_DB: ${POSTGRES_DB}
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
    ports:
      - "127.0.0.1:5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U ${POSTGRES_USER} -d ${POSTGRES_DB}"]
      interval: 5s
      timeout: 3s
      retries: 20

  neo4j:
    image: neo4j:5-community
    environment:
      NEO4J_AUTH: ${NEO4J_USER}/${NEO4J_PASSWORD}
      NEO4J_server_memory_heap_initial__size: 256m
      NEO4J_server_memory_heap_max__size: 512m
      NEO4J_server_memory_pagecache_size: 256m
    ports:
      - "127.0.0.1:7474:7474"
      - "127.0.0.1:7687:7687"
    volumes:
      - neo4j_data:/data
      - ./neo4j/constraints:/var/lib/neo4j/import/constraints:ro
    healthcheck:
      test: ["CMD-SHELL", "cypher-shell -u ${NEO4J_USER} -p ${NEO4J_PASSWORD} 'RETURN 1' >/dev/null 2>&1"]
      interval: 10s
      timeout: 5s
      retries: 20

  api:
    build: ./backend
    env_file: .env
    environment:
      DATABASE_URL: ${DATABASE_URL}
      NEO4J_URI: ${NEO4J_URI}
      NEO4J_USER: ${NEO4J_USER}
      NEO4J_PASSWORD: ${NEO4J_PASSWORD}
      NEO4J_DATABASE: ${NEO4J_DATABASE}
    ports:
      - "127.0.0.1:${API_PORT:-8000}:8000"
    depends_on:
      db:
        condition: service_healthy
      neo4j:
        condition: service_healthy
    command: ["sh", "-c", "alembic upgrade head && uvicorn app.main:app --host 0.0.0.0 --port 8000"]

  frontend:
    build: ./frontend
    environment:
      NUXT_API_BASE: http://api:8000
    ports:
      - "127.0.0.1:${FRONTEND_PORT:-3000}:3000"
    depends_on:
      - api

volumes:
  postgres_data:
  neo4j_data:
EOF

section "Backend: estructura hexagonal y configuración"
write_file "$ROOT/backend/Dockerfile" <<'EOF'
FROM python:3.14.4-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
EOF

write_file "$ROOT/backend/requirements.txt" <<'EOF'
fastapi>=0.115,<1
uvicorn[standard]>=0.30,<1
pydantic>=2.8,<3
pydantic-settings>=2.4,<3
SQLAlchemy>=2.0,<3
psycopg[binary]>=3.2,<4
alembic>=1.13,<2
neo4j>=5.25,<6
pytest>=8,<9
httpx>=0.27,<1
ruff>=0.6,<1
EOF

write_file "$ROOT/backend/pyproject.toml" <<'EOF'
[tool.pytest.ini_options]
pythonpath = ["."]
testpaths = ["tests"]

[tool.ruff]
line-length = 100
target-version = "py314"

[tool.ruff.lint]
select = ["E", "F", "I", "UP"]
EOF

write_file "$ROOT/backend/alembic.ini" <<'EOF'
[alembic]
script_location = alembic
prepend_sys_path = .
sqlalchemy.url = postgresql+psycopg://app:app_local_only@localhost:5432/app

[loggers]
keys = root,sqlalchemy,alembic
[handlers]
keys = console
[formatters]
keys = generic
[logger_root]
level = WARN
handlers = console
qualname =
[logger_sqlalchemy]
level = WARN
handlers =
qualname = sqlalchemy.engine
[logger_alembic]
level = INFO
handlers =
qualname = alembic
[handler_console]
class = StreamHandler
args = (sys.stderr,)
level = NOTSET
formatter = generic
[formatter_generic]
format = %(levelname)-5.5s [%(name)s] %(message)s
 datefmt = %H:%M:%S
EOF

write_file "$ROOT/backend/alembic/env.py" <<'EOF'
from logging.config import fileConfig
from alembic import context
from sqlalchemy import engine_from_config, pool
from app.adapters.db.models import Base
from app.config import get_settings

config = context.config
if config.config_file_name is not None:
    fileConfig(config.config_file_name)
config.set_main_option("sqlalchemy.url", get_settings().database_url)
target_metadata = Base.metadata


def run_migrations_offline() -> None:
    context.configure(url=get_settings().database_url, target_metadata=target_metadata,
                      literal_binds=True, dialect_opts={"paramstyle": "named"})
    with context.begin_transaction():
        context.run_migrations()


def run_migrations_online() -> None:
    connectable = engine_from_config(config.get_section(config.config_ini_section) or {},
                                      prefix="sqlalchemy.", poolclass=pool.NullPool)
    with connectable.connect() as connection:
        context.configure(connection=connection, target_metadata=target_metadata)
        with context.begin_transaction():
            context.run_migrations()

if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()
EOF

write_file "$ROOT/backend/alembic/script.py.mako" <<'EOF'
"""${message}"""
from alembic import op
import sqlalchemy as sa
${imports if imports else ""}
revision = ${repr(up_revision)}
d down_revision = ${repr(down_revision)}
branch_labels = ${repr(branch_labels)}
depends_on = ${repr(depends_on)}

def upgrade() -> None:
    ${upgrades if upgrades else "pass"}

def downgrade() -> None:
    ${downgrades if downgrades else "pass"}
EOF
# Correct a template token typo in the generated Mako template.
sed -i 's/^d down_revision/down_revision/' "$ROOT/backend/alembic/script.py.mako"

write_file "$ROOT/backend/alembic/versions/0001_initial_organizations.py" <<'EOF'
"""Create organizations table."""
from alembic import op
import sqlalchemy as sa

revision = "0001_organizations"
down_revision = None
branch_labels = None
depends_on = None

def upgrade() -> None:
    op.create_table(
        "organizations",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("name", sa.String(200), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
    )
    op.create_table(
        "client_companies",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("organization_id", sa.String(36), sa.ForeignKey("organizations.id"), nullable=False),
        sa.Column("name", sa.String(250), nullable=False),
        sa.Column("tax_id", sa.String(32), nullable=True),
    )
    op.create_index("ix_client_companies_organization_id", "client_companies", ["organization_id"])
    op.bulk_insert(
        sa.table("organizations", sa.column("id", sa.String), sa.column("name", sa.String)),
        [{"id": "00000000-0000-4000-8000-000000000001", "name": "Organización de desarrollo"}],
    )

def downgrade() -> None:
    op.drop_index("ix_client_companies_organization_id", table_name="client_companies")
    op.drop_table("client_companies")
    op.drop_table("organizations")
EOF

# Paquetes Python
for d in app app/domain app/domain/entities app/ports app/services app/adapters app/adapters/db app/adapters/graph app/adapters/http app/adapters/storage tests; do
  write_file "$ROOT/backend/$d/__init__.py" <<'EOF'
"""Paquete de la aplicación."""
EOF
done

write_file "$ROOT/backend/app/config.py" <<'EOF'
from functools import lru_cache
from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")
    app_name: str = "Portfolio Intelligence"
    database_url: str = "postgresql+psycopg://app:app_local_only@localhost:5432/app"
    neo4j_uri: str = "bolt://localhost:7687"
    neo4j_user: str = "neo4j"
    neo4j_password: str = "neo4j_local_only"
    neo4j_database: str = "neo4j"
    cors_origins: list[str] = ["http://localhost:3000"]

@lru_cache
def get_settings() -> Settings:
    return Settings()
EOF

write_file "$ROOT/backend/app/domain/tenant.py" <<'EOF'
"""Contexto organizacional. La identidad se inyecta desde el backend."""
from dataclasses import dataclass

@dataclass(frozen=True, slots=True)
class TenantContext:
    organization_id: str

    def __post_init__(self) -> None:
        if not self.organization_id.strip():
            raise ValueError("organization_id es obligatorio")
EOF

write_file "$ROOT/backend/app/domain/entities/portfolio.py" <<'EOF'
"""Entidades puras del dominio inicial; no dependen de frameworks ni SDKs."""
from dataclasses import dataclass, field
from datetime import datetime
from enum import StrEnum

class EpistemicStatus(StrEnum):
    DECLARED = "DECLARED"
    INFERRED = "INFERRED"
    PROPOSED = "PROPOSED"
    CONFIRMED = "CONFIRMED"

@dataclass(slots=True)
class Organization:
    id: str
    name: str

@dataclass(slots=True)
class ClientCompany:
    id: str
    name: str
    tax_id: str | None = None  # CNPJ cuando corresponda; no asumir unicidad global.

@dataclass(slots=True)
class Insurer:
    id: str
    name: str

@dataclass(slots=True)
class Policy:
    id: str
    policy_number: str
    insurer_id: str
    valid_from: datetime | None = None
    valid_to: datetime | None = None

@dataclass(slots=True)
class Coverage:
    id: str
    name: str
    limit_amount: float | None = None
    currency: str = "BRL"

@dataclass(slots=True)
class Asset:
    id: str
    name: str
    asset_type: str

@dataclass(slots=True)
class Risk:
    id: str
    name: str

@dataclass(slots=True)
class Evidence:
    id: str
    source_type: str
    source_reference: str
    epistemic_status: EpistemicStatus = EpistemicStatus.DECLARED
    confidence: float | None = None
    valid_from: datetime | None = None
    valid_to: datetime | None = None
    recorded_at: datetime = field(default_factory=datetime.utcnow)
EOF

write_file "$ROOT/backend/app/ports/portfolio_repository.py" <<'EOF'
from typing import Protocol
from app.domain.entities.portfolio import ClientCompany
from app.domain.tenant import TenantContext

class PortfolioRepository(Protocol):
    def list_client_companies(self, tenant: TenantContext) -> list[ClientCompany]: ...
    def add_client_company(self, tenant: TenantContext, company: ClientCompany) -> ClientCompany: ...
EOF

write_file "$ROOT/backend/app/ports/knowledge_graph.py" <<'EOF'
from typing import Protocol, Any
from app.domain.tenant import TenantContext

class KnowledgeGraph(Protocol):
    def upsert_client_company(self, tenant: TenantContext, company_id: str, name: str) -> None: ...
    def list_client_companies(self, tenant: TenantContext) -> list[dict[str, Any]]: ...
EOF

write_file "$ROOT/backend/app/services/portfolio.py" <<'EOF'
from app.domain.entities.portfolio import ClientCompany
from app.domain.tenant import TenantContext
from app.ports.portfolio_repository import PortfolioRepository
from app.ports.knowledge_graph import KnowledgeGraph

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
EOF

write_file "$ROOT/backend/app/adapters/db/models.py" <<'EOF'
import sqlalchemy as sa
from datetime import datetime
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column

class Base(DeclarativeBase):
    pass

class OrganizationORM(Base):
    __tablename__ = "organizations"
    id: Mapped[str] = mapped_column(sa.String(36), primary_key=True)
    name: Mapped[str] = mapped_column(sa.String(200), nullable=False)
    created_at: Mapped[datetime] = mapped_column(sa.DateTime(timezone=True), server_default=sa.func.now())

class ClientCompanyORM(Base):
    __tablename__ = "client_companies"
    id: Mapped[str] = mapped_column(sa.String(36), primary_key=True)
    organization_id: Mapped[str] = mapped_column(sa.ForeignKey("organizations.id"), index=True)
    name: Mapped[str] = mapped_column(sa.String(250), nullable=False)
    tax_id: Mapped[str | None] = mapped_column(sa.String(32), nullable=True)
EOF

write_file "$ROOT/backend/app/adapters/db/session.py" <<'EOF'
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from app.config import get_settings

engine = create_engine(get_settings().database_url, pool_pre_ping=True)
SessionLocal = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)
EOF

write_file "$ROOT/backend/app/adapters/db/repository.py" <<'EOF'
from sqlalchemy import select
from sqlalchemy.orm import Session
from app.adapters.db.models import ClientCompanyORM
from app.domain.entities.portfolio import ClientCompany
from app.domain.tenant import TenantContext

class SqlAlchemyPortfolioRepository:
    def __init__(self, session: Session) -> None:
        self._session = session

    def list_client_companies(self, tenant: TenantContext) -> list[ClientCompany]:
        rows = self._session.scalars(select(ClientCompanyORM).where(
            ClientCompanyORM.organization_id == tenant.organization_id)).all()
        return [ClientCompany(id=row.id, name=row.name, tax_id=row.tax_id) for row in rows]

    def add_client_company(self, tenant: TenantContext, company: ClientCompany) -> ClientCompany:
        row = ClientCompanyORM(id=company.id, organization_id=tenant.organization_id,
                               name=company.name, tax_id=company.tax_id)
        self._session.add(row)
        self._session.commit()
        return company
EOF

write_file "$ROOT/backend/app/adapters/graph/driver.py" <<'EOF'
from neo4j import GraphDatabase, Driver
from app.config import get_settings

_settings = get_settings()
driver: Driver = GraphDatabase.driver(
    _settings.neo4j_uri,
    auth=(_settings.neo4j_user, _settings.neo4j_password),
)

def close_driver() -> None:
    driver.close()
EOF

write_file "$ROOT/backend/app/adapters/graph/repository.py" <<'EOF'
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
            session.run(query, company_id=company_id,
                        tenant_id=tenant.organization_id, name=name).consume()

    def list_client_companies(self, tenant: TenantContext) -> list[dict[str, Any]]:
        query = """
        MATCH (c:ClientCompany {tenant_id: $tenant_id})
        RETURN c.id AS id, c.name AS name ORDER BY c.name
        """
        with self._driver.session(database=self._database) as session:
            return [record.data() for record in session.run(
                query, tenant_id=tenant.organization_id)]
EOF

write_file "$ROOT/backend/app/adapters/factory.py" <<'EOF'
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

# Modo de desarrollo: tenant fijo configurable. No se toma del body HTTP.
# Antes de un despliegue multiusuario debe sustituirse por identidad autenticada.
DEV_ORGANIZATION_ID = "00000000-0000-4000-8000-000000000001"

def get_tenant_context() -> TenantContext:
    return TenantContext(organization_id=DEV_ORGANIZATION_ID)

def get_db() -> Generator[Session, None, None]:
    session = SessionLocal()
    try:
        yield session
    finally:
        session.close()

def get_portfolio_service(session: Session = Depends(get_db)) -> PortfolioService:
    settings = get_settings()
    return PortfolioService(
        SqlAlchemyPortfolioRepository(session),
        Neo4jKnowledgeGraph(driver, settings.neo4j_database),
    )
EOF

write_file "$ROOT/backend/app/adapters/http/portfolio.py" <<'EOF'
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
EOF

write_file "$ROOT/backend/app/main.py" <<'EOF'
from contextlib import asynccontextmanager
from fastapi import FastAPI
from app.adapters.graph.driver import close_driver
from app.adapters.http.portfolio import router as portfolio_router
from app.config import get_settings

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
    return app

app = create_app()
EOF

section "Neo4j: restricciones y modelo inicial"
write_file "$ROOT/neo4j/constraints/001_constraints.cypher" <<'EOF'
// Ejecutar una vez contra la base neo4j (por ejemplo, desde Neo4j Browser).
// Las constraints no se aplican automáticamente al arrancar la API.
CREATE CONSTRAINT organization_id IF NOT EXISTS
FOR (n:Organization) REQUIRE n.id IS UNIQUE;

CREATE CONSTRAINT client_company_tenant_id IF NOT EXISTS
FOR (n:ClientCompany) REQUIRE (n.tenant_id, n.id) IS UNIQUE;

CREATE CONSTRAINT insurer_id IF NOT EXISTS
FOR (n:Insurer) REQUIRE n.id IS UNIQUE;

CREATE CONSTRAINT policy_tenant_id IF NOT EXISTS
FOR (n:Policy) REQUIRE (n.tenant_id, n.id) IS UNIQUE;

CREATE CONSTRAINT coverage_tenant_id IF NOT EXISTS
FOR (n:Coverage) REQUIRE (n.tenant_id, n.id) IS UNIQUE;

CREATE CONSTRAINT asset_tenant_id IF NOT EXISTS
FOR (n:Asset) REQUIRE (n.tenant_id, n.id) IS UNIQUE;

CREATE CONSTRAINT risk_tenant_id IF NOT EXISTS
FOR (n:Risk) REQUIRE (n.tenant_id, n.id) IS UNIQUE;

CREATE CONSTRAINT evidence_tenant_id IF NOT EXISTS
FOR (n:Evidence) REQUIRE (n.tenant_id, n.id) IS UNIQUE;
EOF

write_file "$ROOT/neo4j/README.md" <<'EOF'
# Neo4j y Cypher

El grafo inicial contempla estos tipos de nodos:

- `Organization`
- `ClientCompany`
- `Insurer`
- `Policy`
- `Coverage`
- `Asset`
- `Risk`
- `Evidence`

Relaciones de referencia (se irán incorporando por casos de uso):

```cypher
(:Organization)-[:HAS_CLIENT]->(:ClientCompany)
(:ClientCompany)-[:HAS_POLICY]->(:Policy)
(:Policy)-[:ISSUED_BY]->(:Insurer)
(:Policy)-[:INCLUDES_COVERAGE]->(:Coverage)
(:ClientCompany)-[:HAS_ASSET]->(:Asset)
(:Asset)-[:EXPOSED_TO]->(:Risk)
(:Coverage)-[:PROTECTS]->(:Asset)
(:Coverage)-[:COVERS_RISK]->(:Risk)
(:Evidence)-[:SUPPORTS]->(:Policy|:Coverage|:Asset|:Risk)
```

Los nodos con información privada de una correduría deben incluir `tenant_id`.
Las consultas de negocio deben filtrar por el tenant del contexto autenticado o
de desarrollo. No confiar en filtros construidos por el LLM ni en valores del
cliente HTTP. Revisar que las relaciones no permitan atravesar datos de otro
tenant.

Temporalidad: distinguir vigencia (`valid_from`, `valid_to`) del registro en
el sistema (`recorded_at`). Las modificaciones contractuales se modelarán como
eventos/documentos vinculados a la póliza, según los casos reales del piloto.
EOF

section "Frontend Nuxt 3"
write_file "$ROOT/frontend/Dockerfile" <<'EOF'
FROM node:20-alpine
WORKDIR /app
COPY package*.json ./
RUN npm install
COPY . .
EXPOSE 3000
CMD ["npm", "run", "dev", "--", "--host", "0.0.0.0"]
EOF

write_file "$ROOT/frontend/package.json" <<'EOF'
{
  "name": "__PROJECT__-frontend",
  "private": true,
  "type": "module",
  "scripts": {"dev": "nuxt dev --host 0.0.0.0", "build": "nuxt build", "preview": "nuxt preview"},
  "dependencies": {"@pinia/nuxt": "^0.9.0", "nuxt": "^3.15.0", "pinia": "^2.3.0", "vue": "^3.5.0"},
  "devDependencies": {}
}
EOF
replace_project_tokens "$ROOT/frontend/package.json"

write_file "$ROOT/frontend/nuxt.config.ts" <<'EOF'
export default defineNuxtConfig({
  compatibilityDate: '2025-01-01',
  devtools: { enabled: true },
  modules: ['@pinia/nuxt'],
  runtimeConfig: {
    public: { apiBase: process.env.NUXT_API_BASE || 'http://localhost:8000' }
  }
})
EOF

write_file "$ROOT/frontend/app.vue" <<'EOF'
<template>
  <NuxtPage />
</template>
EOF

write_file "$ROOT/frontend/pages/index.vue" <<'EOF'
<script setup lang="ts">
const config = useRuntimeConfig()
const companies = ref<Array<{ id: string; name: string; tax_id?: string | null }>>([])
const companyName = ref('')
const errorMessage = ref('')
const loading = ref(false)

async function loadCompanies() {
  loading.value = true
  errorMessage.value = ''
  try {
    companies.value = await $fetch('/api/portfolio/companies', { baseURL: config.public.apiBase })
  } catch {
    errorMessage.value = 'No fue posible cargar las empresas. Comprueba que la API esté disponible.'
  } finally {
    loading.value = false
  }
}

async function addCompany() {
  if (!companyName.value.trim()) return
  try {
    await $fetch('/api/portfolio/companies', {
      baseURL: config.public.apiBase,
      method: 'POST',
      body: { name: companyName.value.trim() }
    })
    companyName.value = ''
    await loadCompanies()
  } catch {
    errorMessage.value = 'No fue posible registrar la empresa.'
  }
}

onMounted(loadCompanies)
</script>

<template>
  <main class="page">
    <h1>Inteligencia de cartera empresarial</h1>
    <p>Esqueleto inicial: empresas cliente de la correduría.</p>
    <form @submit.prevent="addCompany">
      <input v-model="companyName" placeholder="Nombre de la empresa" maxlength="250" />
      <button type="submit">Registrar empresa</button>
    </form>
    <p v-if="errorMessage" class="error">{{ errorMessage }}</p>
    <p v-if="loading">Cargando...</p>
    <ul>
      <li v-for="company in companies" :key="company.id">{{ company.name }}</li>
    </ul>
  </main>
</template>

<style scoped>
.page { max-width: 900px; margin: 3rem auto; padding: 0 1.5rem; font-family: sans-serif; }
form { display: flex; gap: .75rem; margin: 1.5rem 0; }
input { flex: 1; padding: .7rem; }
button { padding: .7rem 1rem; cursor: pointer; }
.error { color: #b42318; }
</style>
EOF

section "Tests y utilidades"
write_file "$ROOT/backend/tests/test_domain.py" <<'EOF'
import pytest
from app.domain.tenant import TenantContext
from app.domain.entities.portfolio import ClientCompany, EpistemicStatus, Evidence

def test_tenant_context_requires_organization_id():
    with pytest.raises(ValueError):
        TenantContext("")

def test_client_company_is_domain_entity():
    company = ClientCompany(id="company-1", name="Empresa de prueba", tax_id="00000000000100")
    assert company.name == "Empresa de prueba"

def test_evidence_defaults_to_declared():
    evidence = Evidence(id="e-1", source_type="document", source_reference="doc-1")
    assert evidence.epistemic_status == EpistemicStatus.DECLARED
EOF

write_file "$ROOT/backend/tests/test_api.py" <<'EOF'
from fastapi.testclient import TestClient
from app.main import app

client = TestClient(app)

def test_health_endpoint():
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"
EOF

write_file "$ROOT/scripts/smoke_stack.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
API_URL="${API_URL:-http://localhost:8000}"
FRONTEND_URL="${FRONTEND_URL:-http://localhost:3000}"
curl --fail --silent "$API_URL/health" >/dev/null
echo "API: OK"
curl --fail --silent "$FRONTEND_URL" >/dev/null
echo "Frontend: OK"
EOF
chmod +x "$ROOT/scripts/smoke_stack.sh"

write_file "$ROOT/.github/workflows/ci.yml" <<'EOF'
name: CI
on: [push, pull_request]
jobs:
  backend:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: backend
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: '3.14.4'
      - run: pip install -r requirements.txt
      - run: ruff check app tests
      - run: pytest -q
EOF

# -----------------------------------------------------------------------------
# Entorno integrado y centralizado: sustituye las configuraciones iniciales.
# Todo el entorno local se prepara mediante ./setup.sh.
# -----------------------------------------------------------------------------
write_force() {
  local path="$1"
  mkdir -p "$(dirname "$path")"
  cat > "$path"
  echo "  * $path (configuración integrada)"
}

write_force "$ROOT/docker-compose.yml" <<'__FILE_END_docker_compose_yml__'
name: portfolio-intelligence

x-backend-env: &backend-env
  APP_ENV: ${APP_ENV:-development}
  APP_NAME: ${APP_NAME:-portfolio-intelligence}
  PYTHONUNBUFFERED: "1"
  DATABASE_URL: postgresql+psycopg://${POSTGRES_USER:-portfolio}:${POSTGRES_PASSWORD}@postgres:5432/${POSTGRES_DB:-portfolio}
  NEO4J_URI: bolt://neo4j:7687
  NEO4J_USER: ${NEO4J_USER:-neo4j}
  NEO4J_PASSWORD: ${NEO4J_PASSWORD}
  REDIS_URL: redis://:${REDIS_PASSWORD}@redis:6379/0
  CELERY_BROKER_URL: redis://:${REDIS_PASSWORD}@redis:6379/0
  CELERY_RESULT_BACKEND: redis://:${REDIS_PASSWORD}@redis:6379/1
  DEV_TENANT_ID: ${DEV_TENANT_ID}
  CORS_ORIGINS: ${CORS_ORIGINS:-'["http://localhost:3000"]'}
  DOCUMENT_STORAGE_PATH: /code/data/documents
  AI_PROVIDER: ${AI_PROVIDER:-cloudflare}
  CLOUDFLARE_ACCOUNT_ID: ${CLOUDFLARE_ACCOUNT_ID:-}
  CLOUDFLARE_API_TOKEN: ${CLOUDFLARE_API_TOKEN:-}
  CLOUDFLARE_LLM_MODEL: ${CLOUDFLARE_LLM_MODEL:-@cf/meta/llama-3.3-70b-instruct-fp8-fast}
  CLOUDFLARE_EMBEDDING_MODEL: ${CLOUDFLARE_EMBEDDING_MODEL:-@cf/baai/bge-m3}
  BACKGROUND_JOBS_ENABLED: "true"
  OTEL_ENABLED: ${OTEL_ENABLED:-true}
  OTEL_SERVICE_NAME: ${OTEL_SERVICE_NAME:-portfolio-api}
  OTEL_EXPORTER_OTLP_ENDPOINT: ${OTEL_EXPORTER_OTLP_ENDPOINT:-http://langfuse-web:3000/api/public/otel}
  OTEL_EXPORTER_OTLP_PROTOCOL: ${OTEL_EXPORTER_OTLP_PROTOCOL:-http/protobuf}
  OTEL_EXPORTER_OTLP_HEADERS: ${OTEL_EXPORTER_OTLP_HEADERS:-}
  LANGFUSE_PUBLIC_KEY: ${LANGFUSE_PUBLIC_KEY}
  LANGFUSE_SECRET_KEY: ${LANGFUSE_SECRET_KEY}
  LANGFUSE_BASE_URL: http://langfuse-web:3000

services:
  postgres:
    image: pgvector/pgvector:pg16
    container_name: portfolio-postgres
    restart: unless-stopped
    environment:
      POSTGRES_USER: ${POSTGRES_USER:-portfolio}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      POSTGRES_DB: ${POSTGRES_DB:-portfolio}
    ports:
      - "127.0.0.1:${POSTGRES_PORT:-5432}:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data
      - ./infrastructure/postgres/init-databases.sh:/docker-entrypoint-initdb.d/10-init-databases.sh:ro
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U \"$${POSTGRES_USER}\" -d \"$${POSTGRES_DB}\""]
      interval: 5s
      timeout: 3s
      retries: 15
      start_period: 10s
    mem_limit: 512m

  neo4j:
    image: neo4j:5-community
    container_name: portfolio-neo4j
    restart: unless-stopped
    environment:
      NEO4J_AUTH: ${NEO4J_USER:-neo4j}/${NEO4J_PASSWORD}
      NEO4J_server_memory_heap_initial__size: 256m
      NEO4J_server_memory_heap_max__size: 384m
      NEO4J_server_memory_pagecache_size: 256m
    ports:
      - "127.0.0.1:${NEO4J_HTTP_PORT:-7474}:7474"
      - "127.0.0.1:${NEO4J_BOLT_PORT:-7687}:7687"
    volumes:
      - neo4j_data:/data
      - neo4j_logs:/logs
      - ./infrastructure/neo4j/constraints.cypher:/var/lib/neo4j/import/portfolio-constraints.cypher:ro
    healthcheck:
      test: ["CMD-SHELL", "cypher-shell -u \"$${NEO4J_AUTH%%/*}\" -p \"$${NEO4J_AUTH#*/}\" 'RETURN 1' >/dev/null 2>&1"]
      interval: 10s
      timeout: 5s
      retries: 15
      start_period: 40s
    mem_limit: 768m

  redis:
    image: redis:7-alpine
    container_name: portfolio-redis
    restart: unless-stopped
    command: >-
      redis-server --appendonly yes --requirepass ${REDIS_PASSWORD}
      --maxmemory ${REDIS_MAXMEMORY:-192mb} --maxmemory-policy noeviction
    ports:
      - "127.0.0.1:${REDIS_PORT:-6379}:6379"
    volumes:
      - redis_data:/data
    environment:
      REDIS_PASSWORD: ${REDIS_PASSWORD}
    healthcheck:
      test: ["CMD-SHELL", "redis-cli -a \"$${REDIS_PASSWORD}\" ping | grep -q PONG"]
      interval: 5s
      timeout: 3s
      retries: 12
    mem_limit: 128m

  clickhouse:
    image: clickhouse/clickhouse-server:24.8
    container_name: portfolio-clickhouse
    restart: unless-stopped
    environment:
      CLICKHOUSE_DB: default
      CLICKHOUSE_USER: ${CLICKHOUSE_USER:-clickhouse}
      CLICKHOUSE_PASSWORD: ${CLICKHOUSE_PASSWORD}
      CLICKHOUSE_DEFAULT_ACCESS_MANAGEMENT: "1"
    ports:
      - "127.0.0.1:${CLICKHOUSE_HTTP_PORT:-8123}:8123"
      - "127.0.0.1:${CLICKHOUSE_NATIVE_PORT:-9009}:9000"
    volumes:
      - clickhouse_data:/var/lib/clickhouse
      - clickhouse_logs:/var/log/clickhouse-server
    healthcheck:
      test: ["CMD", "clickhouse-client", "--user", "${CLICKHOUSE_USER:-clickhouse}", "--password", "${CLICKHOUSE_PASSWORD}", "--query", "SELECT 1"]
      interval: 10s
      timeout: 5s
      retries: 15
      start_period: 20s
    mem_limit: 512m

  minio:
    image: minio/minio:RELEASE.2025-04-22T22-12-26Z
    container_name: portfolio-minio
    restart: unless-stopped
    command: server /data --console-address ":9001"
    environment:
      MINIO_ROOT_USER: ${MINIO_ROOT_USER:-portfolio_minio}
      MINIO_ROOT_PASSWORD: ${MINIO_ROOT_PASSWORD}
    ports:
      - "127.0.0.1:${MINIO_API_PORT:-9000}:9000"
      - "127.0.0.1:${MINIO_CONSOLE_PORT:-9001}:9001"
    volumes:
      - minio_data:/data
    healthcheck:
      test: ["CMD-SHELL", "wget -q -O /dev/null http://127.0.0.1:9000/minio/health/live || exit 1"]
      interval: 10s
      timeout: 5s
      retries: 12
    mem_limit: 256m

  minio-init:
    image: minio/mc:RELEASE.2025-04-16T18-13-26Z
    container_name: portfolio-minio-init
    depends_on:
      minio:
        condition: service_healthy
    entrypoint: >-
      /bin/sh -c 'mc alias set local http://minio:9000 "$${MINIO_ROOT_USER}" "$${MINIO_ROOT_PASSWORD}" &&
      mc mb --ignore-existing local/$${LANGFUSE_S3_EVENT_UPLOAD_BUCKET}'
    environment:
      MINIO_ROOT_USER: ${MINIO_ROOT_USER:-portfolio_minio}
      MINIO_ROOT_PASSWORD: ${MINIO_ROOT_PASSWORD}
      LANGFUSE_S3_EVENT_UPLOAD_BUCKET: ${LANGFUSE_S3_EVENT_UPLOAD_BUCKET:-langfuse}
    restart: "no"

  langfuse-web:
    image: langfuse/langfuse:3
    container_name: portfolio-langfuse-web
    restart: unless-stopped
    depends_on:
      postgres:
        condition: service_healthy
      redis:
        condition: service_healthy
      clickhouse:
        condition: service_healthy
      minio-init:
        condition: service_completed_successfully
    ports:
      - "127.0.0.1:${LANGFUSE_PORT:-3010}:3000"
    environment: &langfuse-env
      DATABASE_URL: postgresql://${POSTGRES_USER:-portfolio}:${POSTGRES_PASSWORD}@postgres:5432/langfuse
      CLICKHOUSE_URL: http://clickhouse:8123
      CLICKHOUSE_MIGRATION_URL: clickhouse://clickhouse:9000
      CLICKHOUSE_USER: ${CLICKHOUSE_USER:-clickhouse}
      CLICKHOUSE_PASSWORD: ${CLICKHOUSE_PASSWORD}
      CLICKHOUSE_CLUSTER_ENABLED: "false"
      REDIS_CONNECTION_STRING: redis://:${REDIS_PASSWORD}@redis:6379/2
      NEXTAUTH_URL: http://localhost:${LANGFUSE_PORT:-3010}
      NEXTAUTH_SECRET: ${LANGFUSE_NEXTAUTH_SECRET}
      SALT: ${LANGFUSE_SALT}
      TELEMETRY_ENABLED: "false"
      LANGFUSE_INIT_ORG_ID: ${LANGFUSE_INIT_ORG_ID:-portfolio-org}
      LANGFUSE_INIT_ORG_NAME: ${LANGFUSE_INIT_ORG_NAME:-Portfolio Intelligence}
      LANGFUSE_INIT_PROJECT_ID: ${LANGFUSE_INIT_PROJECT_ID:-portfolio-dev}
      LANGFUSE_INIT_PROJECT_NAME: ${LANGFUSE_INIT_PROJECT_NAME:-Portfolio Intelligence Development}
      LANGFUSE_INIT_PROJECT_PUBLIC_KEY: ${LANGFUSE_INIT_PROJECT_PUBLIC_KEY}
      LANGFUSE_INIT_PROJECT_SECRET_KEY: ${LANGFUSE_INIT_PROJECT_SECRET_KEY}
      LANGFUSE_INIT_USER_EMAIL: ${LANGFUSE_INIT_USER_EMAIL:-admin@portfolio.local}
      LANGFUSE_INIT_USER_NAME: ${LANGFUSE_INIT_USER_NAME:-Portfolio Local Admin}
      LANGFUSE_INIT_USER_PASSWORD: ${LANGFUSE_INIT_USER_PASSWORD}
      LANGFUSE_S3_EVENT_UPLOAD_ENABLED: "true"
      LANGFUSE_S3_EVENT_UPLOAD_BUCKET: ${LANGFUSE_S3_EVENT_UPLOAD_BUCKET:-langfuse}
      LANGFUSE_S3_EVENT_UPLOAD_REGION: us-east-1
      LANGFUSE_S3_EVENT_UPLOAD_ENDPOINT: http://minio:9000
      LANGFUSE_S3_EVENT_UPLOAD_ACCESS_KEY_ID: ${MINIO_ROOT_USER:-portfolio_minio}
      LANGFUSE_S3_EVENT_UPLOAD_SECRET_ACCESS_KEY: ${MINIO_ROOT_PASSWORD}
      LANGFUSE_S3_EVENT_UPLOAD_FORCE_PATH_STYLE: "true"
    healthcheck:
      test: ["CMD-SHELL", "wget -q -O /dev/null http://127.0.0.1:3000/api/public/health || exit 1"]
      interval: 15s
      timeout: 5s
      retries: 20
      start_period: 90s
    mem_limit: 768m

  langfuse-worker:
    image: langfuse/langfuse-worker:3
    container_name: portfolio-langfuse-worker
    restart: unless-stopped
    depends_on:
      langfuse-web:
        condition: service_healthy
    environment: *langfuse-env
    mem_limit: 512m

  api:
    build:
      context: ./backend
      dockerfile: Dockerfile
    container_name: portfolio-api
    restart: unless-stopped
    working_dir: /code
    command: >-
      sh -c "alembic upgrade head && uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload"
    environment:
      <<: *backend-env
    ports:
      - "127.0.0.1:${API_PORT:-8000}:8000"
    volumes:
      - ./backend:/code
      - ./data:/code/data
    depends_on:
      postgres:
        condition: service_healthy
      neo4j:
        condition: service_healthy
      redis:
        condition: service_healthy
      langfuse-web:
        condition: service_healthy
    healthcheck:
      test: ["CMD", "python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health', timeout=3)"]
      interval: 10s
      timeout: 5s
      retries: 12
      start_period: 40s
    mem_limit: 768m

  worker:
    build:
      context: ./backend
      dockerfile: Dockerfile
    container_name: portfolio-celery-worker
    restart: unless-stopped
    command: celery -A app.worker:celery_app worker --loglevel=INFO -Q ingestion,knowledge,simulation
    environment:
      <<: *backend-env
      OTEL_SERVICE_NAME: portfolio-celery-worker
    volumes:
      - ./backend:/code
      - ./data:/code/data
    depends_on:
      postgres:
        condition: service_healthy
      neo4j:
        condition: service_healthy
      redis:
        condition: service_healthy
      langfuse-web:
        condition: service_healthy
    mem_limit: 512m

  frontend:
    build:
      context: ./frontend
      dockerfile: Dockerfile
    container_name: portfolio-frontend
    restart: unless-stopped
    working_dir: /app
    environment:
      NODE_ENV: development
      NUXT_API_BASE: http://api:8000
    ports:
      - "127.0.0.1:${FRONTEND_PORT:-3000}:3000"
    volumes:
      - ./frontend:/app
      - frontend_node_modules:/app/node_modules
    depends_on:
      api:
        condition: service_healthy
    mem_limit: 512m

volumes:
  postgres_data:
  neo4j_data:
  neo4j_logs:
  redis_data:
  clickhouse_data:
  clickhouse_logs:
  minio_data:
  frontend_node_modules:
__FILE_END_docker_compose_yml__
write_force "$ROOT/.env.example" <<'__FILE_END__env_example__'
# Plataforma de Inteligencia de Cartera Empresarial Multicompañía
# setup.sh crea .env y completa automáticamente los secretos locales.

APP_ENV=development
APP_NAME=portfolio-intelligence

# PostgreSQL 16 + pgvector
POSTGRES_USER=portfolio
POSTGRES_PASSWORD=
POSTGRES_DB=portfolio
POSTGRES_PORT=5432

# Neo4j Community 5
NEO4J_USER=neo4j
NEO4J_PASSWORD=
NEO4J_HTTP_PORT=7474
NEO4J_BOLT_PORT=7687

# Redis compartido: DB 0/1 Celery, DB 2 Langfuse
REDIS_PASSWORD=
REDIS_PORT=6379
REDIS_MAXMEMORY=192mb

# ClickHouse y MinIO para Langfuse
CLICKHOUSE_USER=clickhouse
CLICKHOUSE_PASSWORD=
CLICKHOUSE_HTTP_PORT=8123
CLICKHOUSE_NATIVE_PORT=9009
MINIO_ROOT_USER=portfolio_minio
MINIO_ROOT_PASSWORD=
MINIO_API_PORT=9000
MINIO_CONSOLE_PORT=9001
LANGFUSE_S3_EVENT_UPLOAD_BUCKET=langfuse

# Aplicación
API_PORT=8000
FRONTEND_PORT=3000
CORS_ORIGINS='["http://localhost:3000"]'
DEV_TENANT_ID=00000000-0000-4000-8000-000000000001

# Cloudflare Workers AI. El token es la única credencial externa que aporta el usuario.
AI_PROVIDER=cloudflare
CLOUDFLARE_ACCOUNT_ID=
CLOUDFLARE_API_TOKEN=
CLOUDFLARE_LLM_MODEL=@cf/meta/llama-3.3-70b-instruct-fp8-fast
CLOUDFLARE_EMBEDDING_MODEL=@cf/baai/bge-m3

# Langfuse: setup.sh genera automáticamente usuario, organización, proyecto y API keys.
LANGFUSE_PORT=3010
LANGFUSE_NEXTAUTH_SECRET=
LANGFUSE_SALT=
LANGFUSE_INIT_ORG_ID=portfolio-org
LANGFUSE_INIT_ORG_NAME="Portfolio Intelligence"
LANGFUSE_INIT_PROJECT_ID=portfolio-dev
LANGFUSE_INIT_PROJECT_NAME="Portfolio Intelligence Development"
LANGFUSE_INIT_PROJECT_PUBLIC_KEY=
LANGFUSE_INIT_PROJECT_SECRET_KEY=
LANGFUSE_INIT_USER_EMAIL=admin@portfolio.local
LANGFUSE_INIT_USER_NAME="Portfolio Local Admin"
LANGFUSE_INIT_USER_PASSWORD=
LANGFUSE_PUBLIC_KEY=
LANGFUSE_SECRET_KEY=
LANGFUSE_BASE_URL=http://langfuse-web:3000

# OpenTelemetry -> Langfuse OTLP/HTTP
OTEL_ENABLED=true
OTEL_SERVICE_NAME=portfolio-api
OTEL_EXPORTER_OTLP_ENDPOINT=http://langfuse-web:3000/api/public/otel
OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf
OTEL_EXPORTER_OTLP_HEADERS=
__FILE_END__env_example__
write_force "$ROOT/setup.sh" <<'__FILE_END_setup_sh__'
#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"
COMPOSE_FILE="${COMPOSE_FILE:-docker-compose.yml}"
ENV_FILE="${ENV_FILE:-.env}"

log() { printf '\n[%s] %s\n' "$(date '+%H:%M:%S')" "$*"; }
die() { printf '\nERROR: %s\n' "$*" >&2; exit 1; }

command -v docker >/dev/null 2>&1 || die "Docker no está instalado o no está en PATH."
docker compose version >/dev/null 2>&1 || die "Se necesita Docker Compose v2 (docker compose)."
command -v openssl >/dev/null 2>&1 || die "Se necesita OpenSSL para generar secretos locales."
[[ -f "$COMPOSE_FILE" ]] || die "No se encuentra $COMPOSE_FILE. Ejecuta setup.sh desde la raíz del proyecto generado."
[[ -f .env.example ]] || die "No se encuentra .env.example."

if [[ ! -f "$ENV_FILE" ]]; then
  cp .env.example "$ENV_FILE"
  log "Creado $ENV_FILE desde .env.example"
fi

# Carga las variables locales (el archivo generado usa asignaciones shell válidas).
set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

set_env() {
  local key="$1" value="$2" tmp
  tmp="$(mktemp)"
  local stored="$value"
  # .env también debe poder cargarse como shell; citar valores con espacios.
  if [[ "$value" == *[[:space:]]* ]]; then stored="'$value'"; fi
  if grep -qE "^${key}=" "$ENV_FILE"; then
    awk -v key="$key" -v value="$stored" 'BEGIN{FS=OFS="="} $1==key {$0=key "=" value; found=1} {print} END{if(!found) print key "=" value}' "$ENV_FILE" > "$tmp"
  else
    cat "$ENV_FILE" > "$tmp"
    printf '\n%s=%s\n' "$key" "$stored" >> "$tmp"
  fi
  cat "$tmp" > "$ENV_FILE"
  rm -f "$tmp"
  export "$key=$value"
}

random_hex() { openssl rand -hex "${1:-32}"; }
ensure_secret() {
  local key="$1" bytes="${2:-32}" current
  current="${!key:-}"
  if [[ -z "$current" || "$current" == change-me-local || "$current" == *_dev_only* || "$current" == change_this* ]]; then
    set_env "$key" "$(random_hex "$bytes")"
  fi
}

log "Generando secretos que falten (sin sobrescribir los existentes)"
ensure_secret POSTGRES_PASSWORD
ensure_secret NEO4J_PASSWORD
ensure_secret REDIS_PASSWORD
ensure_secret CLICKHOUSE_PASSWORD
ensure_secret MINIO_ROOT_PASSWORD
ensure_secret LANGFUSE_NEXTAUTH_SECRET
ensure_secret LANGFUSE_SALT
ensure_secret LANGFUSE_INIT_USER_PASSWORD

if [[ -z "${LANGFUSE_INIT_PROJECT_PUBLIC_KEY:-}" ]]; then
  set_env LANGFUSE_INIT_PROJECT_PUBLIC_KEY "pk-lf-$(random_hex 20)"
fi
if [[ -z "${LANGFUSE_INIT_PROJECT_SECRET_KEY:-}" ]]; then
  set_env LANGFUSE_INIT_PROJECT_SECRET_KEY "sk-lf-$(random_hex 32)"
fi
# Mantener las credenciales que usa el SDK de la aplicación sincronizadas con el proyecto inicial.
set_env LANGFUSE_PUBLIC_KEY "${LANGFUSE_INIT_PROJECT_PUBLIC_KEY}"
set_env LANGFUSE_SECRET_KEY "${LANGFUSE_INIT_PROJECT_SECRET_KEY}"
OTEL_BASIC="$(printf '%s:%s' "$LANGFUSE_INIT_PROJECT_PUBLIC_KEY" "$LANGFUSE_INIT_PROJECT_SECRET_KEY" | base64 | tr -d '\n')"
set_env OTEL_EXPORTER_OTLP_HEADERS "Authorization=Basic ${OTEL_BASIC}"

# La única credencial que no puede generarse localmente es la de la cuenta Cloudflare.
# Se solicita aquí de forma opcional, sin editar archivos manualmente.
if [[ -t 0 ]]; then
  if [[ -z "${CLOUDFLARE_ACCOUNT_ID:-}" ]]; then
    read -r -p "Cloudflare Account ID (Enter para configurar IA más adelante): " CF_ACCOUNT_ID
    [[ -n "$CF_ACCOUNT_ID" ]] && set_env CLOUDFLARE_ACCOUNT_ID "$CF_ACCOUNT_ID"
  fi
  if [[ -z "${CLOUDFLARE_API_TOKEN:-}" && -n "${CLOUDFLARE_ACCOUNT_ID:-}" ]]; then
    read -r -s -p "Cloudflare API Token (entrada oculta; Enter para omitir): " CF_API_TOKEN
    printf '\n'
    [[ -n "$CF_API_TOKEN" ]] && set_env CLOUDFLARE_API_TOKEN "$CF_API_TOKEN"
  fi
fi

# Recargar el entorno con los valores recién generados.
set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

log "Validando configuración de Docker Compose"
docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE" config --quiet

DC=(docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE")

wait_healthy() {
  local container="$1" timeout="${2:-180}" elapsed=0 status
  while (( elapsed < timeout )); do
    status="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$container" 2>/dev/null || true)"
    if [[ "$status" == healthy || "$status" == running ]]; then
      return 0
    fi
    if [[ "$status" == unhealthy || "$status" == exited || "$status" == dead ]]; then
      docker logs --tail 80 "$container" >&2 || true
      die "El contenedor $container terminó en estado $status."
    fi
    sleep 3
    elapsed=$((elapsed + 3))
  done
  docker logs --tail 80 "$container" >&2 || true
  die "Tiempo de espera agotado esperando $container."
}

log "Iniciando infraestructura de datos y observabilidad"
"${DC[@]}" up -d postgres neo4j redis clickhouse minio
wait_healthy portfolio-postgres 180
wait_healthy portfolio-neo4j 240
wait_healthy portfolio-redis 120
wait_healthy portfolio-clickhouse 180
wait_healthy portfolio-minio 120

log "Asegurando base de datos independiente para Langfuse"
DB_EXISTS="$("${DC[@]}" exec -T postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -tAc "SELECT 1 FROM pg_database WHERE datname='langfuse'")"
if [[ "$DB_EXISTS" != "1" ]]; then
  "${DC[@]}" exec -T postgres psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "CREATE DATABASE langfuse OWNER \"$POSTGRES_USER\";"
fi

log "Aplicando restricciones e índices de Neo4j automáticamente"
"${DC[@]}" exec -T neo4j cypher-shell -u "$NEO4J_USER" -p "$NEO4J_PASSWORD" -f /var/lib/neo4j/import/portfolio-constraints.cypher

log "Construyendo e iniciando API, Celery, Langfuse y frontend"
"${DC[@]}" up -d --build
wait_healthy portfolio-langfuse-web 300
wait_healthy portfolio-api 240
wait_healthy portfolio-frontend 180
wait_running() {
  local container="$1" timeout="${2:-90}" elapsed=0 status
  while (( elapsed < timeout )); do
    status="$(docker inspect -f '{{.State.Status}}' "$container" 2>/dev/null || true)"
    [[ "$status" == running ]] && return 0
    [[ "$status" == exited || "$status" == dead ]] && { docker logs --tail 80 "$container" >&2 || true; die "$container no permanece activo."; }
    sleep 3
    elapsed=$((elapsed + 3))
  done
  docker logs --tail 80 "$container" >&2 || true
  die "Tiempo de espera agotado esperando $container."
}
wait_running portfolio-celery-worker 90
wait_running portfolio-langfuse-worker 90

log "Inicialización completada"
printf '\nAplicación:       http://localhost:%s\n' "$FRONTEND_PORT"
printf 'API:              http://localhost:%s/docs\n' "$API_PORT"
printf 'Langfuse:         http://localhost:%s\n' "$LANGFUSE_PORT"
printf 'Neo4j Browser:    http://localhost:%s\n' "$NEO4J_HTTP_PORT"
printf 'MinIO Console:    http://localhost:%s\n' "$MINIO_CONSOLE_PORT"
printf '\nUsuario inicial Langfuse: %s\n' "$LANGFUSE_INIT_USER_EMAIL"
printf 'Contraseña inicial Langfuse: %s\n' "$LANGFUSE_INIT_USER_PASSWORD"
printf '\nLas credenciales y claves generadas quedan guardadas en %s. No lo subas al repositorio.\n' "$ENV_FILE"
if [[ -z "${CLOUDFLARE_API_TOKEN:-}" || -z "${CLOUDFLARE_ACCOUNT_ID:-}" ]]; then
  printf '\nAVISO: Cloudflare AI no queda operativo hasta proporcionar CLOUDFLARE_ACCOUNT_ID y CLOUDFLARE_API_TOKEN en %s. El resto del entorno puede arrancar.\n' "$ENV_FILE"
fi
__FILE_END_setup_sh__
write_force "$ROOT/infrastructure/postgres/init-databases.sh" <<'__FILE_END_infrastructure_postgres_init_databases_sh__'
#!/usr/bin/env bash
set -euo pipefail

# Crea una base independiente para Langfuse en la misma instancia PostgreSQL.
# POSTGRES_USER se recibe del entorno del contenedor oficial de PostgreSQL.
psql --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
  --set=langfuse_owner="$POSTGRES_USER" \
  --set=ON_ERROR_STOP=1 <<'SQL'
CREATE DATABASE langfuse OWNER :"langfuse_owner";
SQL
__FILE_END_infrastructure_postgres_init_databases_sh__
write_force "$ROOT/infrastructure/neo4j/constraints.cypher" <<'__FILE_END_infrastructure_neo4j_constraints_cypher__'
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
__FILE_END_infrastructure_neo4j_constraints_cypher__
write_force "$ROOT/README.md" <<'__FILE_END_README_md__'
# __PROJECT__

__DESCRIPTION__

Monorepo de la Plataforma de Inteligencia de Cartera Empresarial Multicompañía. Backend y frontend forman una única solución; el backend es un monolito modular con arquitectura hexagonal.

## Stack y ejecución

- Python 3.14.4, FastAPI, Celery y LangGraph.
- PostgreSQL + pgvector y Neo4j Community/Cypher.
- Redis para Celery y colas internas de Langfuse.
- Nuxt 3.
- OpenTelemetry exportando trazas a Langfuse self-hosted.
- Cloudflare Workers AI para Llama 3.3 70B FP8 Fast y BGE-M3.

### Inicio automatizado

Desde la raíz del proyecto ejecuta únicamente:

```bash
./setup.sh
```

El script crea `.env` si falta, genera secretos locales, valida Docker Compose, inicia las bases y servicios de observabilidad, crea la base de Langfuse si falta, aplica restricciones de Neo4j y construye API, worker y frontend. No requiere crear manualmente el usuario/proyecto de Langfuse.

URLs locales: frontend `http://localhost:3000`, API `http://localhost:8000/docs`, Langfuse `http://localhost:3010`, Neo4j Browser `http://localhost:7474`. Las credenciales locales de Langfuse se imprimen al terminar y quedan en `.env`.

Cloudflare requiere un `CLOUDFLARE_ACCOUNT_ID` y `CLOUDFLARE_API_TOKEN` de una cuenta autorizada. El resto del entorno puede arrancar sin ellos, pero las funciones remotas de IA no estarán disponibles.

`.env` contiene secretos y no debe subirse al repositorio. La configuración es para desarrollo local, con puertos ligados a localhost.

## Dominio y persistencia

`Organization` es el contexto de aislamiento; `ClientCompany` representa la empresa asegurada. El dominio inicial incluye `Insurer`, `Policy`, `Coverage`, `Asset`, `Risk` y `Evidence`. PostgreSQL conserva datos relacionales/metadatos; Neo4j mantiene las relaciones de conocimiento. Los originales documentales se guardan fuera de ambas bases.
__FILE_END_README_md__

write_force "$ROOT/.gitignore" <<'__GITIGNORE_CENTRAL__'
.env
.env.*
!.env.example
data/
.venv/
__pycache__/
*.py[cod]
.pytest_cache/
.ruff_cache/
.mypy_cache/
node_modules/
.nuxt/
.output/
dist/
coverage.xml
htmlcov/
.idea/
.vscode/
.DS_Store
*.log
__GITIGNORE_CENTRAL__

write_force "$ROOT/neo4j/constraints/001_constraints.cypher" <<'__NEO4J_LEGACY_CONSTRAINTS__'
// Archivo espejo de infraestructura/neo4j/constraints.cypher.
// La aplicación automática utiliza el archivo de infraestructura.
CREATE CONSTRAINT organization_id IF NOT EXISTS FOR (n:Organization) REQUIRE n.id IS UNIQUE;
CREATE CONSTRAINT client_company_id IF NOT EXISTS FOR (n:ClientCompany) REQUIRE n.id IS UNIQUE;
CREATE CONSTRAINT insurer_id IF NOT EXISTS FOR (n:Insurer) REQUIRE n.id IS UNIQUE;
CREATE CONSTRAINT policy_id IF NOT EXISTS FOR (n:Policy) REQUIRE n.id IS UNIQUE;
CREATE CONSTRAINT coverage_id IF NOT EXISTS FOR (n:Coverage) REQUIRE n.id IS UNIQUE;
CREATE CONSTRAINT asset_id IF NOT EXISTS FOR (n:Asset) REQUIRE n.id IS UNIQUE;
CREATE CONSTRAINT risk_id IF NOT EXISTS FOR (n:Risk) REQUIRE n.id IS UNIQUE;
CREATE CONSTRAINT evidence_id IF NOT EXISTS FOR (n:Evidence) REQUIRE n.id IS UNIQUE;
__NEO4J_LEGACY_CONSTRAINTS__

write_force "$ROOT/backend/Dockerfile" <<'__EXTRA_backend_Dockerfile__'
FROM python:3.14.4-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
WORKDIR /code
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
__EXTRA_backend_Dockerfile__
write_force "$ROOT/backend/requirements.txt" <<'__EXTRA_backend_requirements_txt__'
fastapi>=0.115,<1
uvicorn[standard]>=0.30,<1
pydantic>=2.8,<3
pydantic-settings>=2.4,<3
SQLAlchemy>=2.0,<3
psycopg[binary]>=3.2,<4
alembic>=1.13,<2
neo4j>=5.25,<6
celery[redis]>=5.4,<6
langfuse>=3,<4
opentelemetry-api>=1.28,<2
opentelemetry-sdk>=1.28,<2
opentelemetry-exporter-otlp-proto-http>=1.28,<2
opentelemetry-instrumentation-fastapi>=0.49b0
opentelemetry-instrumentation-sqlalchemy>=0.49b0
opentelemetry-instrumentation-celery>=0.49b0
pytest>=8,<9
httpx>=0.27,<1
ruff>=0.6,<1
__EXTRA_backend_requirements_txt__
write_force "$ROOT/backend/app/config.py" <<'__EXTRA_backend_app_config_py__'
from functools import lru_cache
from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    model_config = SettingsConfigDict(extra="ignore")
    app_name: str = "Portfolio Intelligence"
    app_env: str = "development"
    database_url: str
    neo4j_uri: str = "bolt://neo4j:7687"
    neo4j_user: str = "neo4j"
    neo4j_password: str
    neo4j_database: str = "neo4j"
    redis_url: str
    celery_broker_url: str
    celery_result_backend: str
    dev_tenant_id: str = "00000000-0000-4000-8000-000000000001"
    cors_origins: list[str] = ["http://localhost:3000"]
    document_storage_path: str = "/code/data/documents"
    ai_provider: str = "cloudflare"
    cloudflare_account_id: str = ""
    cloudflare_api_token: str = ""
    cloudflare_llm_model: str = "@cf/meta/llama-3.3-70b-instruct-fp8-fast"
    cloudflare_embedding_model: str = "@cf/baai/bge-m3"
    otel_enabled: bool = True
    otel_service_name: str = "portfolio-api"
    otel_exporter_otlp_endpoint: str = "http://langfuse-web:3000/api/public/otel"
    langfuse_public_key: str = ""
    langfuse_secret_key: str = ""
    langfuse_base_url: str = "http://langfuse-web:3000"

@lru_cache
def get_settings() -> Settings:
    return Settings()
__EXTRA_backend_app_config_py__
write_force "$ROOT/backend/app/observability.py" <<'__EXTRA_backend_app_observability_py__'
"""Configuración común de OpenTelemetry hacia Langfuse por OTLP/HTTP."""
from opentelemetry import trace
from opentelemetry.exporter.otlp.proto.http.trace_exporter import OTLPSpanExporter
from opentelemetry.sdk.resources import Resource
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor
from app.config import get_settings

_configured = False

def configure_telemetry() -> None:
    global _configured
    settings = get_settings()
    if _configured or not settings.otel_enabled:
        return
    provider = TracerProvider(resource=Resource.create({"service.name": settings.otel_service_name}))
    provider.add_span_processor(BatchSpanProcessor(OTLPSpanExporter()))
    trace.set_tracer_provider(provider)
    _configured = True

def instrument_fastapi(app, engine=None) -> None:
    settings = get_settings()
    if not settings.otel_enabled:
        return
    configure_telemetry()
    from opentelemetry.instrumentation.fastapi import FastAPIInstrumentor
    FastAPIInstrumentor.instrument_app(app)
    if engine is not None:
        from opentelemetry.instrumentation.sqlalchemy import SQLAlchemyInstrumentor
        SQLAlchemyInstrumentor().instrument(engine=engine)

def instrument_celery() -> None:
    settings = get_settings()
    if not settings.otel_enabled:
        return
    configure_telemetry()
    from opentelemetry.instrumentation.celery import CeleryInstrumentor
    CeleryInstrumentor().instrument()
__EXTRA_backend_app_observability_py__
write_force "$ROOT/backend/app/worker.py" <<'__EXTRA_backend_app_worker_py__'
"""Punto de entrada del worker Celery del monolito."""
from celery import Celery
from app.config import get_settings
from app.observability import instrument_celery

settings = get_settings()
celery_app = Celery(
    "portfolio",
    broker=settings.celery_broker_url,
    backend=settings.celery_result_backend,
    include=["app.tasks"],
)
celery_app.conf.update(
    task_serializer="json",
    result_serializer="json",
    accept_content=["json"],
    task_acks_late=True,
    worker_prefetch_multiplier=1,
    task_create_missing_queues=True,
)
instrument_celery()
__EXTRA_backend_app_worker_py__
write_force "$ROOT/backend/app/tasks.py" <<'__EXTRA_backend_app_tasks_py__'
"""Tareas base: los casos de uso reales se incorporarán por módulo."""
from app.worker import celery_app

@celery_app.task(name="system.healthcheck")
def healthcheck_task() -> dict[str, str]:
    return {"status": "ok"}
__EXTRA_backend_app_tasks_py__
write_force "$ROOT/backend/app/main.py" <<'__EXTRA_backend_app_main_py__'
from contextlib import asynccontextmanager
from fastapi import FastAPI
from app.adapters.graph.driver import close_driver
from app.adapters.http.portfolio import router as portfolio_router
from app.config import get_settings
from app.observability import instrument_fastapi
from app.adapters.db.session import engine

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
__EXTRA_backend_app_main_py__
write_force "$ROOT/backend/app/adapters/factory.py" <<'__EXTRA_backend_app_adapters_factory_py__'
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
__EXTRA_backend_app_adapters_factory_py__
write_force "$ROOT/Makefile" <<'__EXTRA_Makefile__'
.PHONY: up down logs ps test lint format smoke

up:
	./setup.sh

down:
	docker compose down

logs:
	docker compose logs -f --tail=100

ps:
	docker compose ps

test:
	docker compose exec api pytest -q

lint:
	docker compose exec api ruff check app tests

format:
	docker compose exec api ruff format app tests

smoke:
	bash scripts/smoke_stack.sh
__EXTRA_Makefile__

# Crear los directorios de datos y proteger secretos locales.
mkdir -p "$ROOT/data/documents" "$ROOT/data/exports"
if ! grep -qxF '.env' "$ROOT/.gitignore"; then printf '\n.env\n' >> "$ROOT/.gitignore"; fi
chmod +x "$ROOT/setup.sh" "$ROOT/infrastructure/postgres/init-databases.sh"

# El README y la configuración son por proyecto; tokens de nombre/descripción.
replace_project_tokens "$ROOT/README.md"

find "$ROOT" -type f -name '*.sh' -exec chmod +x {} \;

echo
echo "============================================================"
echo " Esqueleto generado: $ROOT"
echo "============================================================"
echo "Inicio centralizado:"
echo "  cd $ROOT"
echo "  ./setup.sh"
echo
echo "El setup crea .env y secretos, inicializa PostgreSQL/Neo4j/Redis,"
echo "Langfuse/ClickHouse/MinIO, aplica constraints y arranca API/Celery/Nuxt."
echo "Solo las credenciales externas de Cloudflare requieren autorización previa."
