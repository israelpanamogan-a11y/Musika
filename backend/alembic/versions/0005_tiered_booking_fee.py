"""Tiered booking fee snapshot

Revision ID: 0005
Revises: 0004

Adds the fee snapshot stored when a booking is confirmed, and backfills
already-booked/completed gigs with the 5% rate that was in force before the
tiered free-account model.
"""
from alembic import op
import sqlalchemy as sa

revision = "0005"
down_revision = "0004"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("gigs", sa.Column("booking_fee_rate", sa.Numeric(5, 2), nullable=True))
    op.add_column("gigs", sa.Column("booking_fee_amount", sa.Numeric(10, 2), nullable=True))

    # Existing confirmed bookings keep the rate they were made under.
    op.execute(
        """
        UPDATE gigs
        SET booking_fee_rate = 5.00,
            booking_fee_amount = LEAST(500, GREATEST(100, ROUND(budget * 0.05)))
        WHERE status IN ('booked', 'completed')
          AND booking_fee_rate IS NULL
        """
    )


def downgrade() -> None:
    op.drop_column("gigs", "booking_fee_amount")
    op.drop_column("gigs", "booking_fee_rate")
