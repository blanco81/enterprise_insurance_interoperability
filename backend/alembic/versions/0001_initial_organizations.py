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
