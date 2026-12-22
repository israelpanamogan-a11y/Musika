import datetime as dt
import decimal
import uuid

from sqlalchemy import (
    Date,
    DateTime,
    ForeignKey,
    Index,
    Numeric,
    String,
    Text,
    UniqueConstraint,
    func,
    text,
)
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class RecruitmentPlacement(Base):
    """A recruiter -> musician -> hiring-client placement.

    The ₱175 fee is created only after the placement is officially successful.
    Payment is recorded separately and stays pending until a real/manual
    verification.
    """

    __tablename__ = "recruitment_placements"

    __table_args__ = (
        UniqueConstraint(
            "recruiter_id",
            "musician_id",
            "opportunity_key",
            name="uq_recruitment_placements_opportunity",
        ),
        Index("ix_recruitment_placements_recruiter", "recruiter_id", "created_at"),
        Index("ix_recruitment_placements_client", "client_id", "created_at"),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4, server_default=text("gen_random_uuid()")
    )
    recruiter_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE", name="fk_recruitment_placements_recruiter_id_users"),
        nullable=False,
    )
    musician_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE", name="fk_recruitment_placements_musician_id_users"),
        nullable=False,
    )
    client_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE", name="fk_recruitment_placements_client_id_users"),
        nullable=False,
    )
    invite_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("invites.id", ondelete="SET NULL", name="fk_recruitment_placements_invite_id_invites"),
        nullable=True,
    )
    opportunity_key: Mapped[str] = mapped_column(String(200), nullable=False)
    project_name: Mapped[str] = mapped_column(String(160), nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False, default="", server_default="")
    role_needed: Mapped[str] = mapped_column(String(80), nullable=False, default="", server_default="")
    location: Mapped[str] = mapped_column(String(120), nullable=False, default="", server_default="")
    performance_date: Mapped[dt.date | None] = mapped_column(Date, nullable=True)
    compensation: Mapped[decimal.Decimal | None] = mapped_column(Numeric(10, 2), nullable=True)
    requirements: Mapped[str] = mapped_column(Text, nullable=False, default="", server_default="")
    message: Mapped[str] = mapped_column(Text, nullable=False, default="", server_default="")

    fee_amount: Mapped[decimal.Decimal] = mapped_column(
        Numeric(10, 2), nullable=False, default=decimal.Decimal("175"), server_default=text("175")
    )
    fee_payer: Mapped[str] = mapped_column(String(20), nullable=False, default="recruiter", server_default="recruiter")
    status: Mapped[str] = mapped_column(
        String(30), nullable=False, default="pending_musician", server_default="pending_musician"
    )
    payment_status: Mapped[str] = mapped_column(
        String(20), nullable=False, default="pending", server_default="pending"
    )

    musician_accepted_at: Mapped[dt.datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    client_confirmed_at: Mapped[dt.datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    successful_at: Mapped[dt.datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    verified_by: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="SET NULL", name="fk_recruitment_placements_verified_by_users"),
        nullable=True,
    )
    verified_at: Mapped[dt.datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    disputed_at: Mapped[dt.datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    dispute_note: Mapped[str] = mapped_column(Text, nullable=False, default="", server_default="")

    created_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    updated_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now(), onupdate=func.now()
    )


class RecruitmentFeeTransaction(Base):
    __tablename__ = "recruitment_fee_transactions"

    __table_args__ = (
        UniqueConstraint("placement_id", name="uq_recruitment_fee_transactions_placement"),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4, server_default=text("gen_random_uuid()")
    )
    placement_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("recruitment_placements.id", ondelete="CASCADE", name="fk_recruitment_fee_transactions_placement_id"),
        nullable=False,
    )
    payer: Mapped[str] = mapped_column(String(20), nullable=False)
    amount: Mapped[decimal.Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    status: Mapped[str] = mapped_column(String(20), nullable=False, default="pending", server_default="pending")
    provider: Mapped[str] = mapped_column(String(40), nullable=False, default="manual", server_default="manual")
    provider_reference: Mapped[str | None] = mapped_column(String(200), nullable=True)
    recorded_by: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="SET NULL", name="fk_recruitment_fee_transactions_recorded_by_users"),
        nullable=True,
    )
    created_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    paid_at: Mapped[dt.datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    updated_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now(), onupdate=func.now()
    )


class RecruitmentPlacementAudit(Base):
    __tablename__ = "recruitment_placement_audits"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4, server_default=text("gen_random_uuid()")
    )
    placement_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("recruitment_placements.id", ondelete="CASCADE", name="fk_recruitment_placement_audits_placement_id"),
        nullable=False,
    )
    actor_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="SET NULL", name="fk_recruitment_placement_audits_actor_id_users"),
        nullable=True,
    )
    action: Mapped[str] = mapped_column(String(80), nullable=False)
    from_status: Mapped[str | None] = mapped_column(String(30), nullable=True)
    to_status: Mapped[str | None] = mapped_column(String(30), nullable=True)
    note: Mapped[str] = mapped_column(Text, nullable=False, default="", server_default="")
    created_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
