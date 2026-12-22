import datetime as dt
import decimal
import uuid

from pydantic import BaseModel, Field


class AdminAttentionOut(BaseModel):
    pending_payments: int
    placement_disputes: int
    suspended_users: int
    stuck_gigs: int
    overdue_payments: int = 0
    oldest_pending_payer: str = ""
    oldest_pending_item: str = ""
    oldest_pending_hours: int = 0


class AdminGrowthOut(BaseModel):
    users: int
    musicians: int
    clients: int
    recruiters: int
    open_gigs: int
    monthly_bookings: int
    verified_revenue: decimal.Decimal
    pending_revenue: decimal.Decimal
    new_users_week: int = 0
    new_gigs_week: int = 0


class AdminActivityPointOut(BaseModel):
    date: dt.date
    signups: int
    bookings: int


class AdminActivityOut(BaseModel):
    id: uuid.UUID
    action: str
    admin_name: str
    summary: str
    target_type: str
    target_id: str
    created_at: dt.datetime


class AdminOverviewOut(BaseModel):
    attention: AdminAttentionOut
    growth: AdminGrowthOut
    recent_activity: list[AdminActivityOut] = []
    activity: list[AdminActivityPointOut] = []


class AdminPaymentOut(BaseModel):
    id: str
    source: str
    reference_id: uuid.UUID
    payer_name: str
    payer_email: str
    item: str
    amount: decimal.Decimal
    status: str
    payment_reference: str | None = None
    created_at: dt.datetime
    waiting_hours: int = 0


class AdminPaymentListOut(BaseModel):
    items: list[AdminPaymentOut] = []
    pending: int = 0
    verified: int = 0
    rejected: int = 0


class AdminVerifyPaymentRequest(BaseModel):
    provider_reference: str = Field(min_length=1, max_length=200)
    note: str = Field(default="", max_length=2000)


class AdminRejectPaymentRequest(BaseModel):
    reason: str = Field(min_length=3, max_length=500)


class AdminUserOut(BaseModel):
    id: uuid.UUID
    name: str
    email: str
    role: str
    location: str
    created_at: dt.datetime
    is_suspended: bool
    suspended_reason: str = ""
    suspended_at: dt.datetime | None = None


class AdminUserActivityOut(BaseModel):
    label: str
    meta: str
    created_at: dt.datetime


class AdminUserDetailOut(AdminUserOut):
    counts: dict[str, int] = {}
    recent_activity: list[AdminUserActivityOut] = []


class AdminSuspendUserRequest(BaseModel):
    reason: str = Field(min_length=3, max_length=500)


class AdminAuditOut(BaseModel):
    id: uuid.UUID
    admin_name: str
    admin_email: str
    action: str
    target_type: str
    target_id: str
    summary: str
    before: dict | None = None
    after: dict | None = None
    created_at: dt.datetime
