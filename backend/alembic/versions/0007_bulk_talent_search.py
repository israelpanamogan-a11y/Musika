"""Bulk Talent Search

Revision ID: 0007
Revises: 0006

Adds the paid bulk-search packages, purchases, payment transactions, search
sessions, shortlists, invitations, and the musician talent-search fields.
"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "0007"
down_revision = "0006"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column(
        "musician_profiles",
        sa.Column("primary_role", sa.String(length=60), server_default="", nullable=False),
    )
    op.add_column(
        "musician_profiles",
        sa.Column("experience_level", sa.String(length=30), server_default="", nullable=False),
    )
    op.add_column(
        "musician_profiles",
        sa.Column(
            "years_experience", sa.Integer(), server_default=sa.text("0"), nullable=False
        ),
    )
    op.add_column(
        "musician_profiles",
        sa.Column(
            "availability_status", sa.String(length=30), server_default="available", nullable=False
        ),
    )
    op.add_column(
        "musician_profiles",
        sa.Column("performance_type", sa.String(length=30), server_default="", nullable=False),
    )
    op.add_column(
        "musician_profiles",
        sa.Column(
            "skills",
            sa.ARRAY(sa.String(length=80)),
            server_default=sa.text("'{}'::varchar[]"),
            nullable=False,
        ),
    )
    op.add_column(
        "musician_profiles",
        sa.Column("qualifications", sa.Text(), server_default="", nullable=False),
    )
    op.add_column(
        "musician_profiles",
        sa.Column("province", sa.String(length=80), server_default="", nullable=False),
    )
    op.add_column(
        "musician_profiles",
        sa.Column("region", sa.String(length=80), server_default="", nullable=False),
    )
    op.add_column(
        "musician_profiles",
        sa.Column(
            "open_to_opportunities", sa.Boolean(), server_default=sa.text("true"), nullable=False
        ),
    )

    op.create_table(
        "bulk_search_packages",
        sa.Column("code", sa.String(length=30), nullable=False),
        sa.Column("name", sa.String(length=80), nullable=False),
        sa.Column("description", sa.Text(), server_default="", nullable=False),
        sa.Column("price", sa.Numeric(10, 2), nullable=False),
        sa.Column("shortlist_limit", sa.Integer(), nullable=False),
        sa.Column(
            "features",
            sa.ARRAY(sa.String(length=120)),
            server_default=sa.text("'{}'::varchar[]"),
            nullable=False,
        ),
        sa.Column("sort_order", sa.Integer(), server_default=sa.text("0"), nullable=False),
        sa.Column("active", sa.Boolean(), server_default=sa.text("true"), nullable=False),
        sa.PrimaryKeyConstraint("code"),
    )
    op.execute(
        """
        INSERT INTO bulk_search_packages
            (code, name, description, price, shortlist_limit, features, sort_order, active)
        VALUES
            ('basic', 'Basic Bulk Search',
             'Advanced filters and a shortlist for a focused recruitment search.',
             499, 30,
             ARRAY['Up to 30 musician profiles',
                   'Advanced talent filters',
                   'Save multiple profiles',
                   'Send recruitment invitations',
                   'Downloadable shortlist']::varchar[],
             1, true),
            ('advanced', 'Advanced Bulk Search',
             'Expanded discovery, comparison and bulk invitations for a larger search.',
             699, 60,
             ARRAY['Up to 60 musician profiles',
                   'All Basic features',
                   'More extensive discovery',
                   'Advanced talent comparison',
                   'Bulk recruitment invitations',
                   'Downloadable recruitment shortlist']::varchar[],
             2, true),
            ('professional', 'Professional Bulk Search',
             'The widest discovery and a recruitment report for high-volume hiring.',
             999, 100,
             ARRAY['Up to 100 musician profiles',
                   'All Advanced features',
                   'Expanded talent discovery',
                   'Advanced profile comparison',
                   'Bulk recruitment invitations',
                   'Exportable shortlist and recruitment report']::varchar[],
             3, true)
        ON CONFLICT (code) DO NOTHING
        """
    )

    op.create_table(
        "bulk_search_purchases",
        sa.Column("id", postgresql.UUID(as_uuid=True), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column("recruiter_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("package_code", sa.String(length=30), nullable=False),
        sa.Column("price", sa.Numeric(10, 2), nullable=False),
        sa.Column("shortlist_limit", sa.Integer(), nullable=False),
        sa.Column("status", sa.String(length=30), server_default="pending_payment", nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.Column("activated_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.ForeignKeyConstraint(
            ["recruiter_id"], ["users.id"],
            name="fk_bulk_search_purchases_recruiter_id_users", ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["package_code"], ["bulk_search_packages.code"],
            name="fk_bulk_search_purchases_package_code", ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(
        "ix_bulk_search_purchases_recruiter",
        "bulk_search_purchases",
        ["recruiter_id", "created_at"],
    )

    op.create_table(
        "payment_transactions",
        sa.Column("id", postgresql.UUID(as_uuid=True), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column("purchase_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("recruiter_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("provider", sa.String(length=40), server_default="manual", nullable=False),
        sa.Column("payment_reference", sa.String(length=80), nullable=False),
        sa.Column("provider_reference", sa.String(length=160), nullable=True),
        sa.Column("amount", sa.Numeric(10, 2), nullable=False),
        sa.Column("currency", sa.String(length=3), server_default="PHP", nullable=False),
        sa.Column("status", sa.String(length=30), server_default="pending", nullable=False),
        sa.Column("verified_by", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("verified_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.ForeignKeyConstraint(
            ["purchase_id"], ["bulk_search_purchases.id"],
            name="fk_payment_transactions_purchase_id_bulk_search_purchases", ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["recruiter_id"], ["users.id"],
            name="fk_payment_transactions_recruiter_id_users", ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["verified_by"], ["users.id"],
            name="fk_payment_transactions_verified_by_users", ondelete="SET NULL",
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("purchase_id", name="uq_payment_transactions_purchase_id"),
        sa.UniqueConstraint("payment_reference"),
    )

    op.create_table(
        "bulk_search_sessions",
        sa.Column("id", postgresql.UUID(as_uuid=True), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column("purchase_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("recruiter_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("package_code", sa.String(length=30), nullable=False),
        sa.Column("title", sa.String(length=150), server_default="Bulk search", nullable=False),
        sa.Column("shortlist_limit", sa.Integer(), nullable=False),
        sa.Column("status", sa.String(length=30), server_default="active", nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.ForeignKeyConstraint(
            ["purchase_id"], ["bulk_search_purchases.id"],
            name="fk_bulk_search_sessions_purchase_id_bulk_search_purchases", ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["recruiter_id"], ["users.id"],
            name="fk_bulk_search_sessions_recruiter_id_users", ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["package_code"], ["bulk_search_packages.code"],
            name="fk_bulk_search_sessions_package_code", ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("purchase_id", name="uq_bulk_search_sessions_purchase_id"),
    )
    op.create_index(
        "ix_bulk_search_sessions_recruiter",
        "bulk_search_sessions",
        ["recruiter_id", "created_at"],
    )

    op.create_table(
        "bulk_search_shortlists",
        sa.Column("id", postgresql.UUID(as_uuid=True), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column("session_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("musician_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.ForeignKeyConstraint(
            ["session_id"], ["bulk_search_sessions.id"],
            name="fk_bulk_search_shortlists_session_id_bulk_search_sessions", ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["musician_id"], ["users.id"],
            name="fk_bulk_search_shortlists_musician_id_users", ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint(
            "session_id", "musician_id", name="uq_bulk_search_shortlists_session_musician"
        ),
    )
    op.create_index("ix_bulk_search_shortlists_session", "bulk_search_shortlists", ["session_id"])

    op.create_table(
        "bulk_search_invitations",
        sa.Column("id", postgresql.UUID(as_uuid=True), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column("session_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("musician_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("invite_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("project_name", sa.String(length=150), nullable=False),
        sa.Column("description", sa.Text(), server_default="", nullable=False),
        sa.Column("role_needed", sa.String(length=80), server_default="", nullable=False),
        sa.Column("location", sa.String(length=120), server_default="", nullable=False),
        sa.Column("performance_date", sa.Date(), nullable=True),
        sa.Column("compensation", sa.Numeric(10, 2), nullable=True),
        sa.Column("requirements", sa.Text(), server_default="", nullable=False),
        sa.Column("message", sa.Text(), server_default="", nullable=False),
        sa.Column("status", sa.String(length=20), server_default="pending", nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.ForeignKeyConstraint(
            ["session_id"], ["bulk_search_sessions.id"],
            name="fk_bulk_search_invitations_session_id_bulk_search_sessions", ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["musician_id"], ["users.id"],
            name="fk_bulk_search_invitations_musician_id_users", ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["invite_id"], ["invites.id"],
            name="fk_bulk_search_invitations_invite_id_invites", ondelete="SET NULL",
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint(
            "session_id", "musician_id", name="uq_bulk_search_invitations_session_musician"
        ),
    )
    op.create_index("ix_bulk_search_invitations_session", "bulk_search_invitations", ["session_id"])


def downgrade() -> None:
    op.drop_table("bulk_search_invitations")
    op.drop_table("bulk_search_shortlists")
    op.drop_table("bulk_search_sessions")
    op.drop_table("payment_transactions")
    op.drop_table("bulk_search_purchases")
    op.drop_table("bulk_search_packages")

    op.drop_column("musician_profiles", "open_to_opportunities")
    op.drop_column("musician_profiles", "region")
    op.drop_column("musician_profiles", "province")
    op.drop_column("musician_profiles", "qualifications")
    op.drop_column("musician_profiles", "skills")
    op.drop_column("musician_profiles", "performance_type")
    op.drop_column("musician_profiles", "availability_status")
    op.drop_column("musician_profiles", "years_experience")
    op.drop_column("musician_profiles", "experience_level")
    op.drop_column("musician_profiles", "primary_role")
