"""Membership plans, entitlements and manual membership payments

Revision ID: 0010
Revises: 0009
"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "0010"
down_revision = "0009"
branch_labels = None
depends_on = None

PLANS = [
    {
        "code": "venue_pass",
        "role": "client",
        "name": "Founding Venue Pass",
        "description": "Unlimited standard gig postings for 30 days.",
        "price": 299,
        "duration_days": 30,
        "sort_order": 1,
        "active": True,
    },
    {
        "code": "musician_pro",
        "role": "musician",
        "name": "Musician Pro",
        "description": "Profile and discovery extras for working musicians.",
        "price": 99,
        "duration_days": 30,
        "sort_order": 2,
        "active": True,
    },
    {
        "code": "venue_pro",
        "role": "client",
        "name": "Venue Pro",
        "description": "Expanded venue tools and priority event support.",
        "price": 999,
        "duration_days": 30,
        "sort_order": 3,
        "active": True,
    },
    {
        "code": "recruiter_pro",
        "role": "recruiter",
        "name": "Recruiter Pro",
        "description": "Recruiter workspace extras for high-volume sourcing.",
        "price": 799,
        "duration_days": 30,
        "sort_order": 4,
        "active": True,
    },
]


def upgrade() -> None:
    op.create_table(
        "membership_plans",
        sa.Column("code", sa.String(length=40), nullable=False),
        sa.Column("role", sa.String(length=20), nullable=False),
        sa.Column("name", sa.String(length=80), nullable=False),
        sa.Column("description", sa.Text(), server_default="", nullable=False),
        sa.Column("price", sa.Numeric(10, 2), nullable=False),
        sa.Column("duration_days", sa.Integer(), server_default=sa.text("30"), nullable=False),
        sa.Column("sort_order", sa.Integer(), server_default=sa.text("0"), nullable=False),
        sa.Column("active", sa.Boolean(), server_default=sa.text("true"), nullable=False),
        sa.PrimaryKeyConstraint("code"),
    )

    op.create_table(
        "user_memberships",
        sa.Column(
            "id",
            postgresql.UUID(as_uuid=True),
            server_default=sa.text("gen_random_uuid()"),
            nullable=False,
        ),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("plan_code", sa.String(length=40), nullable=False),
        sa.Column("status", sa.String(length=20), server_default="active", nullable=False),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("renewal_count", sa.Integer(), server_default=sa.text("0"), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(
            ["user_id"], ["users.id"], name="fk_user_memberships_user_id_users", ondelete="CASCADE"
        ),
        sa.ForeignKeyConstraint(
            ["plan_code"],
            ["membership_plans.code"],
            name="fk_user_memberships_plan_code",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("user_id", "plan_code", name="uq_user_memberships_user_plan"),
    )

    op.create_table(
        "membership_payments",
        sa.Column(
            "id",
            postgresql.UUID(as_uuid=True),
            server_default=sa.text("gen_random_uuid()"),
            nullable=False,
        ),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("plan_code", sa.String(length=40), nullable=False),
        sa.Column("amount", sa.Numeric(10, 2), nullable=False),
        sa.Column("payment_reference", sa.String(length=160), nullable=False),
        sa.Column("status", sa.String(length=20), server_default="pending", nullable=False),
        sa.Column("verified_by", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("verified_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("membership_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["users.id"],
            name="fk_membership_payments_user_id_users",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["plan_code"],
            ["membership_plans.code"],
            name="fk_membership_payments_plan_code",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["verified_by"],
            ["users.id"],
            name="fk_membership_payments_verified_by_users",
            ondelete="SET NULL",
        ),
        sa.ForeignKeyConstraint(
            ["membership_id"],
            ["user_memberships.id"],
            name="fk_membership_payments_membership_id",
            ondelete="SET NULL",
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("payment_reference"),
    )

    plan_table = sa.table(
        "membership_plans",
        sa.column("code", sa.String),
        sa.column("role", sa.String),
        sa.column("name", sa.String),
        sa.column("description", sa.Text),
        sa.column("price", sa.Numeric),
        sa.column("duration_days", sa.Integer),
        sa.column("sort_order", sa.Integer),
        sa.column("active", sa.Boolean),
    )
    op.bulk_insert(plan_table, PLANS)


def downgrade() -> None:
    op.drop_table("membership_payments")
    op.drop_table("user_memberships")
    op.drop_table("membership_plans")
