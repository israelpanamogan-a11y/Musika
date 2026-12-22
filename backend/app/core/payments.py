"""Payment boundary for Bulk Talent Search.

The frontend never activates a package. A purchase becomes paid only when a
server-side provider callback (or the dev-only confirm endpoint) verifies it.
Production must use a real provider such as PayMongo.
"""
import datetime as dt
import hashlib
import hmac
import json
import uuid

import httpx
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.errors import AppError
from app.models import BulkSearchPurchase, BulkSearchSession, PaymentTransaction


def dev_payments_available() -> bool:
    return settings.payment_provider == "dev" and not settings.is_production


def _success_url(purchase_id: uuid.UUID) -> str:
    if settings.payment_success_url:
        return settings.payment_success_url.replace("{purchase_id}", str(purchase_id))
    return f"{settings.public_web_url}/bulk-search?purchase={purchase_id}"


def _cancel_url(purchase_id: uuid.UUID) -> str:
    if settings.payment_cancel_url:
        return settings.payment_cancel_url.replace("{purchase_id}", str(purchase_id))
    return f"{settings.public_web_url}/bulk-search?purchase={purchase_id}&cancelled=1"


async def create_checkout(purchase: BulkSearchPurchase) -> tuple[str | None, str | None, str]:
    """Return (checkout_url, provider_reference, user_message)."""
    provider = settings.payment_provider
    if provider == "dev":
        if settings.is_production:
            raise AppError(
                "payment_not_configured",
                "Production payments are not configured.",
                503,
            )
        return (
            None,
            f"dev-{purchase.id}",
            "Local development payment. Confirm server-side with the dev endpoint.",
        )

    if provider == "paymongo":
        if not settings.paymongo_secret_key:
            raise AppError(
                "payment_not_configured",
                "PayMongo is selected but PAYMONGO_SECRET_KEY is not configured.",
                503,
            )
        payload = {
            "data": {
                "attributes": {
                    "line_items": [
                        {
                            "currency": "PHP",
                            "amount": int((purchase.amount * 100).to_integral_value()),
                            "name": purchase.package_name,
                            "quantity": 1,
                        }
                    ],
                    "payment_method_types": ["card", "gcash", "paymaya"],
                    "success_url": _success_url(purchase.id),
                    "cancel_url": _cancel_url(purchase.id),
                    "reference_number": str(purchase.id),
                    "description": "Musika Bulk Talent Search",
                }
            }
        }
        try:
            async with httpx.AsyncClient(timeout=25) as client:
                res = await client.post(
                    "https://api.paymongo.com/v1/checkout_sessions",
                    auth=(settings.paymongo_secret_key, ""),
                    json=payload,
                )
            res.raise_for_status()
            data = res.json()["data"]
            return (
                data["attributes"]["checkout_url"],
                data["id"],
                "Complete payment on the secure PayMongo checkout page.",
            )
        except httpx.HTTPError as exc:
            raise AppError(
                "payment_provider_error",
                "Could not start the PayMongo checkout. Please try again.",
                502,
            ) from exc

    raise AppError("payment_not_configured", "Unsupported payment provider.", 503)


async def activate_purchase(
    db: AsyncSession,
    purchase: BulkSearchPurchase,
    provider_reference: str | None,
    payload: dict | None = None,
) -> BulkSearchSession:
    """Idempotently mark a purchase paid and create its one search session."""
    existing = (
        await db.execute(
            select(BulkSearchSession).where(BulkSearchSession.purchase_id == purchase.id)
        )
    ).scalar_one_or_none()
    if purchase.status == "paid" and existing is not None:
        return existing

    now = dt.datetime.now(dt.timezone.utc)
    purchase.status = "paid"
    purchase.paid_at = now
    if provider_reference:
        purchase.provider_reference = provider_reference

    transaction = (
        await db.execute(
            select(PaymentTransaction).where(
                PaymentTransaction.purchase_id == purchase.id,
                PaymentTransaction.status == "succeeded",
            )
        )
    ).scalar_one_or_none()
    if transaction is None:
        db.add(
            PaymentTransaction(
                purchase_id=purchase.id,
                provider=purchase.provider,
                provider_reference=provider_reference,
                amount=purchase.amount,
                currency="PHP",
                status="succeeded",
                payload=payload,
                verified_at=now,
            )
        )

    if existing is None:
        existing = BulkSearchSession(
            purchase_id=purchase.id,
            recruiter_id=purchase.recruiter_id,
            package_key=purchase.package_key,
            package_name=purchase.package_name,
            shortlist_limit=purchase.shortlist_limit,
            title=f"{purchase.package_name} · {now:%d %b %Y}",
            status="active",
        )
        db.add(existing)

    await db.commit()
    await db.refresh(existing)
    return existing


def verify_paymongo_signature(raw_body: bytes, header: str | None) -> bool:
    secret = settings.paymongo_webhook_secret or settings.payment_webhook_secret
    if not secret or not header:
        return False
    parts = {}
    for piece in header.split(","):
        key, _, value = piece.partition("=")
        parts[key.strip()] = value.strip()
    timestamp = parts.get("t")
    if not timestamp:
        return False
    signed = f"{timestamp}.{raw_body.decode('utf-8')}".encode()
    expected = hmac.new(secret.encode(), signed, hashlib.sha256).hexdigest()
    return any(
        hmac.compare_digest(expected, parts.get(key, ""))
        for key in ("li", "te")
        if parts.get(key)
    )


def parse_paymongo_purchase_id(payload: dict) -> tuple[uuid.UUID | None, str | None]:
    try:
        data = payload.get("data", {})
        attrs = data.get("attributes", {})
        reference = attrs.get("reference_number") or attrs.get("metadata", {}).get(
            "purchase_id"
        )
        if not reference:
            return None, None
        return uuid.UUID(str(reference)), attrs.get("id") or data.get("id")
    except (ValueError, TypeError, AttributeError):
        return None, None


def webhook_json(raw_body: bytes) -> dict:
    try:
        return json.loads(raw_body.decode("utf-8"))
    except (ValueError, TypeError):
        return {}
