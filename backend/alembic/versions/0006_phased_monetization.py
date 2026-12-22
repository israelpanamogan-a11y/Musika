"""Phased monetization framework

Revision ID: 0006
Revises: 0005

Adds:
- the admin role value
- gigs.booked_at (monthly successful-booking counts)
- the monetization_config singleton
- resets the superseded 6%/5% fee snapshots; Phase 3 now uses its own 3% fee
"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "0006"
down_revision = "0005"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute("ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'admin'")

    op.add_column("gigs", sa.Column("booked_at", sa.DateTime(timezone=True), nullable=True))
    op.execute(
        """
        UPDATE gigs
        SET booked_at = updated_at
        WHERE status IN ('booked', 'completed')
          AND booked_at IS NULL
        """
    )
    # The old 6%/5% membership-fee trial is superseded by the phased model.
    # No money was processed, so clear the old snapshots rather than present
    # them as current Phase 3 records.
    op.execute("UPDATE gigs SET booking_fee_rate = NULL, booking_fee_amount = NULL")

    op.create_table(
        "monetization_config",
        sa.Column("id", sa.Integer(), server_default=sa.text("1"), nullable=False),
        sa.Column(
            "booking_fee_percent",
            sa.Numeric(5, 2),
            server_default=sa.text("3.00"),
            nullable=False,
        ),
        sa.Column(
            "booking_fees_enabled",
            sa.Boolean(),
            server_default=sa.text("false"),
            nullable=False,
        ),
        sa.Column(
            "promotions_enabled",
            sa.Boolean(),
            server_default=sa.text("false"),
            nullable=False,
        ),
        sa.Column(
            "boost_7d_price", sa.Numeric(10, 2), server_default=sa.text("199"), nullable=False
        ),
        sa.Column(
            "boost_30d_price", sa.Numeric(10, 2), server_default=sa.text("499"), nullable=False
        ),
        sa.Column(
            "spotlight_price", sa.Numeric(10, 2), server_default=sa.text("299"), nullable=False
        ),
        sa.Column(
            "subscriptions_enabled",
            sa.Boolean(),
            server_default=sa.text("false"),
            nullable=False,
        ),
        sa.Column(
            "plans_defined", sa.Boolean(), server_default=sa.text("false"), nullable=False
        ),
        sa.Column(
            "payments_enabled", sa.Boolean(), server_default=sa.text("false"), nullable=False
        ),
        sa.Column(
            "payment_integration_ready",
            sa.Boolean(),
            server_default=sa.text("false"),
            nullable=False,
        ),
        sa.Column(
            "monthly_booking_target", sa.Integer(), server_default=sa.text("50"), nullable=False
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column("updated_by", postgresql.UUID(as_uuid=True), nullable=True),
        sa.ForeignKeyConstraint(
            ["updated_by"],
            ["users.id"],
            name="fk_monetization_config_updated_by_users",
            ondelete="SET NULL",
        ),
        sa.PrimaryKeyConstraint("id"),
    )
    op.execute(
        """
        INSERT INTO monetization_config (id)
        VALUES (1)
        ON CONFLICT (id) DO NOTHING
        """
    )


def downgrade() -> None:
    op.drop_table("monetization_config")
    op.drop_column("gigs", "booked_at")
    # PostgreSQL cannot remove an enum value safely; leave 'admin' in place.
