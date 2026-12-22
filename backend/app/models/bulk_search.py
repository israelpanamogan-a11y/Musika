import datetime as dt
import decimal
import uuid

from sqlalchemy import (
    ARRAY,
    Boolean,
    Date,
    DateTime,
    ForeignKey,
    Index,
    Integer,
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


class BulkSearchPackage(Base):
    __tablename__ = "bulk_search_packages"

    code: Mapped[str] = mapped_column(String(30), primary_key=True)
    name: Mapped[str] = mapped_column(String(80), nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False, default="", server_default="")
    price: Mapped[decimal.Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    shortlist_limit: Mapped[int] = mapped_column(Integer, nullable=False)
    features: Mapped[list[str]] = mapped_column(
        ARRAY(String(120)), nullable=False, default=list, server_default=text("'{}'::varchar[]")
    )
    sort_order: Mapped[int] = mapped_column(Integer, nullable=False, default=0, server_default=text("0"))
    active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True, server_default=text("true"))


class BulkSearchPurchase(Base):
    __tablename__ = "bulk_search_purchases"

    __table_args__ = (
        Index("ix_bulk_search_purchases_recruiter", "recruiter_id", "created_at"),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4, server_default=text("gen_random_uuid()")
    )
    recruiter_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE", name="fk_bulk_search_purchases_recruiter_id_users"),
        nullable=False,
    )
    package_code: Mapped[str] = mapped_column(
        String(30),
        ForeignKey("bulk_search_packages.code", ondelete="RESTRICT", name="fk_bulk_search_purchases_package_code"),
        nullable=False,
    )
    price: Mapped[decimal.Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    shortlist_limit: Mapped[int] = mapped_column(Integer, nullable=False)
    # pending_payment | paid | cancelled | refunded
    status: Mapped[str] = mapped_column(
        String(30), nullable=False, default="pending_payment", server_default="pending_payment"
    )
    created_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    activated_at: Mapped[dt.datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    updated_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now(), onupdate=func.now()
    )


class PaymentTransaction(Base):
    __tablename__ = "payment_transactions"

    __table_args__ = (
        UniqueConstraint("purchase_id", name="uq_payment_transactions_purchase_id"),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4, server_default=text("gen_random_uuid()")
    )
    purchase_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey(
            "bulk_search_purchases.id",
            ondelete="CASCADE",
            name="fk_payment_transactions_purchase_id_bulk_search_purchases",
        ),
        nullable=False,
    )
    recruiter_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE", name="fk_payment_transactions_recruiter_id_users"),
        nullable=False,
    )
    provider: Mapped[str] = mapped_column(
        String(40), nullable=False, default="manual", server_default="manual"
    )
    payment_reference: Mapped[str] = mapped_column(String(80), nullable=False, unique=True)
    provider_reference: Mapped[str | None] = mapped_column(String(160), nullable=True)
    amount: Mapped[decimal.Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    currency: Mapped[str] = mapped_column(String(3), nullable=False, default="PHP", server_default="PHP")
    # pending | paid | failed | refunded
    status: Mapped[str] = mapped_column(String(30), nullable=False, default="pending", server_default="pending")
    verified_by: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="SET NULL", name="fk_payment_transactions_verified_by_users"),
        nullable=True,
    )
    verified_at: Mapped[dt.datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    updated_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now(), onupdate=func.now()
    )


class BulkSearchSession(Base):
    __tablename__ = "bulk_search_sessions"

    __table_args__ = (
        UniqueConstraint("purchase_id", name="uq_bulk_search_sessions_purchase_id"),
        Index("ix_bulk_search_sessions_recruiter", "recruiter_id", "created_at"),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4, server_default=text("gen_random_uuid()")
    )
    purchase_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey(
            "bulk_search_purchases.id",
            ondelete="CASCADE",
            name="fk_bulk_search_sessions_purchase_id_bulk_search_purchases",
        ),
        nullable=False,
    )
    recruiter_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE", name="fk_bulk_search_sessions_recruiter_id_users"),
        nullable=False,
    )
    package_code: Mapped[str] = mapped_column(
        String(30),
        ForeignKey("bulk_search_packages.code", ondelete="RESTRICT", name="fk_bulk_search_sessions_package_code"),
        nullable=False,
    )
    title: Mapped[str] = mapped_column(String(150), nullable=False, default="Bulk search", server_default="Bulk search")
    shortlist_limit: Mapped[int] = mapped_column(Integer, nullable=False)
    status: Mapped[str] = mapped_column(String(30), nullable=False, default="active", server_default="active")
    created_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    updated_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now(), onupdate=func.now()
    )


class BulkSearchShortlist(Base):
    __tablename__ = "bulk_search_shortlists"

    __table_args__ = (
        UniqueConstraint("session_id", "musician_id", name="uq_bulk_search_shortlists_session_musician"),
        Index("ix_bulk_search_shortlists_session", "session_id"),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4, server_default=text("gen_random_uuid()")
    )
    session_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey(
            "bulk_search_sessions.id",
            ondelete="CASCADE",
            name="fk_bulk_search_shortlists_session_id_bulk_search_sessions",
        ),
        nullable=False,
    )
    musician_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE", name="fk_bulk_search_shortlists_musician_id_users"),
        nullable=False,
    )
    created_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )


class BulkSearchInvitation(Base):
    __tablename__ = "bulk_search_invitations"

    __table_args__ = (
        UniqueConstraint("session_id", "musician_id", name="uq_bulk_search_invitations_session_musician"),
        Index("ix_bulk_search_invitations_session", "session_id"),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4, server_default=text("gen_random_uuid()")
    )
    session_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey(
            "bulk_search_sessions.id",
            ondelete="CASCADE",
            name="fk_bulk_search_invitations_session_id_bulk_search_sessions",
        ),
        nullable=False,
    )
    musician_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE", name="fk_bulk_search_invitations_musician_id_users"),
        nullable=False,
    )
    invite_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("invites.id", ondelete="SET NULL", name="fk_bulk_search_invitations_invite_id_invites"),
        nullable=True,
    )
    project_name: Mapped[str] = mapped_column(String(150), nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False, default="", server_default="")
    role_needed: Mapped[str] = mapped_column(String(80), nullable=False, default="", server_default="")
    location: Mapped[str] = mapped_column(String(120), nullable=False, default="", server_default="")
    performance_date: Mapped[dt.date | None] = mapped_column(Date, nullable=True)
    compensation: Mapped[decimal.Decimal | None] = mapped_column(Numeric(10, 2), nullable=True)
    requirements: Mapped[str] = mapped_column(Text, nullable=False, default="", server_default="")
    message: Mapped[str] = mapped_column(Text, nullable=False, default="", server_default="")
    # pending | accepted | declined | expired
    status: Mapped[str] = mapped_column(String(20), nullable=False, default="pending", server_default="pending")
    expires_at: Mapped[dt.datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    created_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    updated_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now(), onupdate=func.now()
    )
