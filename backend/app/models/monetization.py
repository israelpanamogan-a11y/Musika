import datetime as dt
import decimal
import uuid

from sqlalchemy import Boolean, DateTime, ForeignKey, Integer, Numeric, func, text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class MonetizationConfig(Base):
    """Singleton platform-wide monetization settings.

    The rollout is phased. Phase 1 (growth) is always active; later phases have
    their own enable flag and remain off until an administrator activates them.
    The prototype never processes real money.
    """

    __tablename__ = "monetization_config"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, default=1, server_default=text("1"))

    # Phase 3: venue-only booking fee. 3% is the proposed rate.
    booking_fee_percent: Mapped[decimal.Decimal] = mapped_column(
        Numeric(5, 2), nullable=False, default=decimal.Decimal("3.00"), server_default=text("3.00")
    )
    booking_fees_enabled: Mapped[bool] = mapped_column(
        Boolean, nullable=False, default=False, server_default=text("false")
    )

    # Phase 2: optional promotions (prepared, not activated by default).
    promotions_enabled: Mapped[bool] = mapped_column(
        Boolean, nullable=False, default=False, server_default=text("false")
    )
    boost_7d_price: Mapped[decimal.Decimal] = mapped_column(
        Numeric(10, 2), nullable=False, default=decimal.Decimal("199"), server_default=text("199")
    )
    boost_30d_price: Mapped[decimal.Decimal] = mapped_column(
        Numeric(10, 2), nullable=False, default=decimal.Decimal("499"), server_default=text("499")
    )
    spotlight_price: Mapped[decimal.Decimal] = mapped_column(
        Numeric(10, 2), nullable=False, default=decimal.Decimal("299"), server_default=text("299")
    )

    # Phase 4: subscriptions (defined but not activated by default).
    subscriptions_enabled: Mapped[bool] = mapped_column(
        Boolean, nullable=False, default=False, server_default=text("false")
    )
    plans_defined: Mapped[bool] = mapped_column(
        Boolean, nullable=False, default=False, server_default=text("false")
    )

    # Phase 5: integrated payments and commissions.
    payments_enabled: Mapped[bool] = mapped_column(
        Boolean, nullable=False, default=False, server_default=text("false")
    )
    payment_integration_ready: Mapped[bool] = mapped_column(
        Boolean, nullable=False, default=False, server_default=text("false")
    )
    monthly_booking_target: Mapped[int] = mapped_column(
        Integer, nullable=False, default=50, server_default=text("50")
    )

    updated_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now(), onupdate=func.now()
    )
    updated_by: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="SET NULL", name="fk_monetization_config_updated_by_users"),
        nullable=True,
    )
