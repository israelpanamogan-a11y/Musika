import datetime as dt
import decimal
import uuid

from pydantic import BaseModel, ConfigDict, Field


class MonetizationPhaseOut(BaseModel):
    phase: int
    key: str
    name: str
    timeline: str
    summary: str
    status: str  # active | available | planned | locked
    active: bool
    implemented: bool
    toggleable: bool = False
    activation_condition: str | None = None


class BookingFeeConfigOut(BaseModel):
    enabled: bool
    phase: int = 3
    percent: decimal.Decimal
    payer: str = "venue"
    applies_to: str = "successfully confirmed bookings"
    calculation: str = "agreed gig budget × configured percentage"


class PromotionItemOut(BaseModel):
    key: str
    name: str
    price: decimal.Decimal
    duration_days: int
    benefits: str


class PromotionsConfigOut(BaseModel):
    enabled: bool
    phase: int = 2
    active: bool
    items: list[PromotionItemOut] = []


class SubscriptionPlanOut(BaseModel):
    key: str
    name: str
    price: decimal.Decimal
    billing_period: str
    renewal_terms: str
    features: list[str] = []


class SubscriptionsConfigOut(BaseModel):
    enabled: bool
    phase: int = 4
    plans_defined: bool
    plans: list[SubscriptionPlanOut] = []


class PaymentsConfigOut(BaseModel):
    enabled: bool
    phase: int = 5
    payment_integration_ready: bool
    monthly_booking_target: int
    monthly_successful_bookings: int
    commission_structure: str


class MonetizationStatusOut(BaseModel):
    current_phase: int
    phases: list[MonetizationPhaseOut]
    booking_fee: BookingFeeConfigOut
    promotions: PromotionsConfigOut
    subscriptions: SubscriptionsConfigOut
    payments: PaymentsConfigOut


class MonetizationStatsOut(BaseModel):
    registered_musicians: int
    registered_venues: int
    active_venues: int
    monthly_successful_bookings: int
    promotion_revenue: decimal.Decimal
    booking_fee_revenue: decimal.Decimal
    subscription_revenue: decimal.Decimal
    commission_revenue: decimal.Decimal
    recruitment_fee_revenue: decimal.Decimal = decimal.Decimal("0")
    recruitment_fee_pending: decimal.Decimal = decimal.Decimal("0")
    monthly_booking_target: int
    payment_integration_ready: bool
    phase_5_ready: bool


class AdminMonetizationOut(BaseModel):
    status: MonetizationStatusOut
    stats: MonetizationStatsOut
    updated_at: dt.datetime | None = None
    updated_by: uuid.UUID | None = None


class MonetizationUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    booking_fee_percent: decimal.Decimal | None = Field(default=None, ge=0, le=100)
    booking_fees_enabled: bool | None = None
    monthly_booking_target: int | None = Field(default=None, ge=1, le=100000)
    boost_7d_price: decimal.Decimal | None = Field(default=None, ge=0)
    boost_30d_price: decimal.Decimal | None = Field(default=None, ge=0)
    spotlight_price: decimal.Decimal | None = Field(default=None, ge=0)
