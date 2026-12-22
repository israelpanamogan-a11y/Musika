import datetime as dt
import decimal
import uuid

from sqlalchemy import Date, DateTime, ForeignKey, Index, Numeric, String, Text, func, text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base
from app.db.enums import GIG_STATUS


class Gig(Base):
    __tablename__ = "gigs"

    __table_args__ = (
        Index("ix_gigs_status_date", "status", "date"),
        Index("ix_gigs_location", "location"),
        Index("ix_gigs_title_trgm", text("title gin_trgm_ops"), postgresql_using="gin"),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4, server_default=text("gen_random_uuid()")
    )
    client_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE", name="fk_gigs_client_id_users"),
        nullable=False,
    )
    title: Mapped[str] = mapped_column(String(150), nullable=False)
    genre_needed: Mapped[str] = mapped_column(String(80), nullable=False, default="", server_default="")
    location: Mapped[str] = mapped_column(String(120), nullable=False, default="", server_default="")
    date: Mapped[dt.date | None] = mapped_column(Date, nullable=True)
    budget: Mapped[decimal.Decimal] = mapped_column(
        Numeric(10, 2), nullable=False, default=decimal.Decimal("0"), server_default=text("0")
    )
    # Snapshot of the applicable venue booking fee at confirmation. Open gigs
    # leave these null and show the venue's current tier instead, so a fee is
    # never charged before a booking exists.
    booking_fee_rate: Mapped[decimal.Decimal | None] = mapped_column(Numeric(5, 2), nullable=True)
    booking_fee_amount: Mapped[decimal.Decimal | None] = mapped_column(Numeric(10, 2), nullable=True)
    description: Mapped[str] = mapped_column(Text, nullable=False, default="", server_default="")
    status: Mapped[str] = mapped_column(GIG_STATUS, nullable=False, default="open")
    # When the venue confirmed a booking. Used for the monthly successful-
    # booking count that gates Phase 5.
    booked_at: Mapped[dt.datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    updated_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now(), onupdate=func.now()
    )
