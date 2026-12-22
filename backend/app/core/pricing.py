"""Phase-aware booking-fee arithmetic.

Phase 3 is the only phase that introduces a booking fee in this prototype:
3% of the agreed gig budget, paid by the venue. It has no tier discount and no
minimum/maximum clamp; the rate comes from the monetization configuration.
"""
from decimal import Decimal, ROUND_HALF_UP

PHASE_3_BOOKING_FEE_PERCENT = Decimal("3.00")


def booking_fee(budget: Decimal, percent: Decimal = PHASE_3_BOOKING_FEE_PERCENT) -> Decimal:
    """The fee for a budget. `percent` is a percentage (3 means 3%)."""
    safe_budget = max(Decimal("0"), budget)
    if percent <= 0:
        return Decimal("0")
    return (safe_budget * percent / Decimal("100")).quantize(
        Decimal("1"), rounding=ROUND_HALF_UP
    )


def venue_total(budget: Decimal, percent: Decimal = PHASE_3_BOOKING_FEE_PERCENT) -> Decimal:
    """What the venue pays: the musician's fee plus the booking fee."""
    return max(Decimal("0"), budget) + booking_fee(budget, percent)


def musician_receives(budget: Decimal) -> Decimal:
    """The musician always receives the full agreed fee."""
    return max(Decimal("0"), budget)
