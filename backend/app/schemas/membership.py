import datetime as dt
import decimal

from pydantic import BaseModel, Field


class VenueMembershipOut(BaseModel):
    #: "none", "active" or "expired".
    status: str

    #: "free" or "founding_pass" (an expired pass is a free account again).
    plan: str = "free"
    active: bool
    started_at: dt.datetime | None = None
    expires_at: dt.datetime | None = None
    days_left: int = 0
    renewal_count: int = 0
    price: decimal.Decimal = decimal.Decimal("299")
    duration_days: int = 30

    #: Free-account posting allowance. Null limit means unlimited.
    postings_used: int = 0
    monthly_posting_limit: int | None = None
    postings_remaining: int | None = None
    unlimited_postings: bool = False
    free_postings_reset_at: dt.datetime | None = None

    #: Current Phase 3 booking-fee status (0% while Phase 3 is off).
    booking_fee_enabled: bool = False
    booking_fee_rate: decimal.Decimal = decimal.Decimal("0")

    #: The prototype never charges; the state is simulated.
    simulated: bool = True


class MembershipPlanOut(BaseModel):
    code: str
    role: str
    name: str
    description: str
    price: decimal.Decimal
    duration_days: int
    active: bool = True


class MembershipPaymentOut(BaseModel):
    id: str
    plan_code: str
    plan_name: str
    amount: decimal.Decimal
    payment_reference: str
    status: str
    created_at: dt.datetime
    verified_at: dt.datetime | None = None


class MembershipRequest(BaseModel):
    plan_code: str = Field(min_length=1, max_length=40)
    payment_reference: str = Field(min_length=1, max_length=160)


class MembershipItemOut(BaseModel):
    plan: MembershipPlanOut
    status: str = "none"
    started_at: dt.datetime | None = None
    expires_at: dt.datetime | None = None
    pending_payment: MembershipPaymentOut | None = None


class MembershipOverviewOut(BaseModel):
    items: list[MembershipItemOut] = []
