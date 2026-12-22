"""Recruitment placements and ₱175 success fees

Revision ID: 0008
Revises: 0007
"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "0008"
down_revision = "0007"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "recruitment_placements",
        sa.Column("id", postgresql.UUID(as_uuid=True), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column("recruiter_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("musician_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("client_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("invite_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("opportunity_key", sa.String(length=200), nullable=False),
        sa.Column("project_name", sa.String(length=160), nullable=False),
        sa.Column("description", sa.Text(), server_default="", nullable=False),
        sa.Column("role_needed", sa.String(length=80), server_default="", nullable=False),
        sa.Column("location", sa.String(length=120), server_default="", nullable=False),
        sa.Column("performance_date", sa.Date(), nullable=True),
        sa.Column("compensation", sa.Numeric(10, 2), nullable=True),
        sa.Column("requirements", sa.Text(), server_default="", nullable=False),
        sa.Column("message", sa.Text(), server_default="", nullable=False),
        sa.Column("fee_amount", sa.Numeric(10, 2), server_default=sa.text("175"), nullable=False),
        sa.Column("fee_payer", sa.String(length=20), server_default="recruiter", nullable=False),
        sa.Column("status", sa.String(length=30), server_default="pending_musician", nullable=False),
        sa.Column("payment_status", sa.String(length=20), server_default="pending", nullable=False),
        sa.Column("musician_accepted_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("client_confirmed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("successful_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("verified_by", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("verified_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("disputed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("dispute_note", sa.Text(), server_default="", nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.ForeignKeyConstraint(["recruiter_id"], ["users.id"], name="fk_recruitment_placements_recruiter_id_users", ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["musician_id"], ["users.id"], name="fk_recruitment_placements_musician_id_users", ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["client_id"], ["users.id"], name="fk_recruitment_placements_client_id_users", ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["invite_id"], ["invites.id"], name="fk_recruitment_placements_invite_id_invites", ondelete="SET NULL"),
        sa.ForeignKeyConstraint(["verified_by"], ["users.id"], name="fk_recruitment_placements_verified_by_users", ondelete="SET NULL"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint(
            "recruiter_id", "musician_id", "opportunity_key",
            name="uq_recruitment_placements_opportunity",
        ),
    )
    op.create_index(
        "ix_recruitment_placements_recruiter",
        "recruitment_placements",
        ["recruiter_id", "created_at"],
    )
    op.create_index(
        "ix_recruitment_placements_client",
        "recruitment_placements",
        ["client_id", "created_at"],
    )

    op.create_table(
        "recruitment_fee_transactions",
        sa.Column("id", postgresql.UUID(as_uuid=True), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column("placement_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("payer", sa.String(length=20), nullable=False),
        sa.Column("amount", sa.Numeric(10, 2), nullable=False),
        sa.Column("status", sa.String(length=20), server_default="pending", nullable=False),
        sa.Column("provider", sa.String(length=40), server_default="manual", nullable=False),
        sa.Column("provider_reference", sa.String(length=200), nullable=True),
        sa.Column("recorded_by", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.Column("paid_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.ForeignKeyConstraint(["placement_id"], ["recruitment_placements.id"], name="fk_recruitment_fee_transactions_placement_id", ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["recorded_by"], ["users.id"], name="fk_recruitment_fee_transactions_recorded_by_users", ondelete="SET NULL"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("placement_id", name="uq_recruitment_fee_transactions_placement"),
    )

    op.create_table(
        "recruitment_placement_audits",
        sa.Column("id", postgresql.UUID(as_uuid=True), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column("placement_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("actor_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("action", sa.String(length=80), nullable=False),
        sa.Column("from_status", sa.String(length=30), nullable=True),
        sa.Column("to_status", sa.String(length=30), nullable=True),
        sa.Column("note", sa.Text(), server_default="", nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.ForeignKeyConstraint(["placement_id"], ["recruitment_placements.id"], name="fk_recruitment_placement_audits_placement_id", ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["actor_id"], ["users.id"], name="fk_recruitment_placement_audits_actor_id_users", ondelete="SET NULL"),
        sa.PrimaryKeyConstraint("id"),
    )


def downgrade() -> None:
    op.drop_table("recruitment_placement_audits")
    op.drop_table("recruitment_fee_transactions")
    op.drop_index("ix_recruitment_placements_client", table_name="recruitment_placements")
    op.drop_index("ix_recruitment_placements_recruiter", table_name="recruitment_placements")
    op.drop_table("recruitment_placements")
