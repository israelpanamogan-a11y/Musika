"""Admin operations: suspension, audit log and 3% booking fee alignment

Revision ID: 0009
Revises: 0008
"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "0009"
down_revision = "0008"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column(
        "users",
        sa.Column("is_suspended", sa.Boolean(), server_default=sa.text("false"), nullable=False),
    )
    op.add_column(
        "users",
        sa.Column("suspended_reason", sa.String(length=500), server_default="", nullable=False),
    )
    op.add_column(
        "users",
        sa.Column("suspended_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.create_index("ix_users_role", "users", ["role"])
    op.create_index("ix_users_suspended", "users", ["is_suspended"])

    op.create_table(
        "admin_audit_log",
        sa.Column(
            "id",
            postgresql.UUID(as_uuid=True),
            server_default=sa.text("gen_random_uuid()"),
            nullable=False,
        ),
        sa.Column("admin_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("admin_name", sa.String(length=120), server_default="", nullable=False),
        sa.Column("admin_email", sa.String(length=255), server_default="", nullable=False),
        sa.Column("action", sa.String(length=80), nullable=False),
        sa.Column("target_type", sa.String(length=40), server_default="", nullable=False),
        sa.Column("target_id", sa.String(length=80), server_default="", nullable=False),
        sa.Column("summary", sa.Text(), server_default="", nullable=False),
        sa.Column("before", postgresql.JSONB(astext_type=sa.Text()), nullable=True),
        sa.Column("after", postgresql.JSONB(astext_type=sa.Text()), nullable=True),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(
            ["admin_id"], ["users.id"], name="fk_admin_audit_log_admin_id_users", ondelete="SET NULL"
        ),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_admin_audit_log_created", "admin_audit_log", ["created_at"])
    op.create_index(
        "ix_admin_audit_log_action", "admin_audit_log", ["action", "created_at"]
    )

    # Docs, pitch and the financial model all quote 3%. The older 5% trial is
    # retired, so align the existing singleton row and its default.
    op.execute(
        "UPDATE monetization_config SET booking_fee_percent = 3.00 "
        "WHERE id = 1 AND booking_fee_percent = 5.00"
    )
    op.alter_column(
        "monetization_config",
        "booking_fee_percent",
        existing_type=sa.Numeric(5, 2),
        server_default=sa.text("3.00"),
        existing_nullable=False,
    )


def downgrade() -> None:
    op.alter_column(
        "monetization_config",
        "booking_fee_percent",
        existing_type=sa.Numeric(5, 2),
        server_default=sa.text("5.00"),
        existing_nullable=False,
    )
    op.execute(
        "UPDATE monetization_config SET booking_fee_percent = 5.00 "
        "WHERE id = 1 AND booking_fee_percent = 3.00"
    )
    op.drop_index("ix_admin_audit_log_action", table_name="admin_audit_log")
    op.drop_index("ix_admin_audit_log_created", table_name="admin_audit_log")
    op.drop_table("admin_audit_log")
    op.drop_index("ix_users_suspended", table_name="users")
    op.drop_index("ix_users_role", table_name="users")
    op.drop_column("users", "suspended_at")
    op.drop_column("users", "suspended_reason")
    op.drop_column("users", "is_suspended")
