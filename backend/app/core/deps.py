"""FastAPI dependencies: DB session, current user, basic per-IP rate limiting."""
import time
from collections import deque

from fastapi import Depends, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.errors import AppError
from app.core.security import decode_token
from app.db.session import get_session
from app.models.user import User

bearer_scheme = HTTPBearer(auto_error=False)

_RATE_BUCKETS: dict[str, deque[float]] = {}


def get_token(credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme)) -> str:
    if credentials is None or not credentials.credentials:
        raise AppError("not_authenticated", "Missing bearer token.", 401)
    return credentials.credentials


def get_token_optional(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
) -> str | None:
    """The bearer token, if there is one. Used by public pages that behave
    differently for a signed-in user."""
    if credentials is None or not credentials.credentials:
        return None
    return credentials.credentials


async def get_current_user(
    db: AsyncSession = Depends(get_session),
    token: str = Depends(get_token),
) -> User:
    user_id = decode_token(token, "access")
    user = await db.get(User, user_id)
    if user is None:
        raise AppError("not_authenticated", "Account not found.", 401)
    if user.is_suspended:
        raise AppError(
            "account_suspended",
            "This account is suspended. Contact the Musika admin team.",
            403,
        )
    return user


async def get_current_user_optional(
    db: AsyncSession = Depends(get_session),
    token: str | None = Depends(get_token_optional),
) -> User | None:
    """The signed-in user, or None. Never raises, so a public page stays public."""
    if not token:
        return None
    try:
        user_id = decode_token(token, "access")
    except AppError:
        return None
    user = await db.get(User, user_id)
    if user is None or user.is_suspended:
        return None
    return user


def require_roles(*roles: str):
    """Dependency factory: require an authenticated user with one of the given roles."""

    async def _checker(user: User = Depends(get_current_user)) -> User:
        if user.role not in roles:
            raise AppError("forbidden", "You do not have permission to do this.", 403)
        return user

    return _checker


def rate_limit(times: int | None = None, window_seconds: int | None = None):
    """Sliding-window limiter keyed by client IP + path (single process, MVP scope)."""
    limit = times if times is not None else settings.auth_rate_limit
    window = window_seconds if window_seconds is not None else settings.auth_rate_window

    async def limiter(request: Request) -> None:
        identity = request.client.host if request.client else "unknown"
        key = f"{identity}:{request.url.path}"
        now = time.monotonic()
        bucket = _RATE_BUCKETS.setdefault(key, deque())
        while bucket and now - bucket[0] > window:
            bucket.popleft()
        if len(bucket) >= limit:
            raise AppError("rate_limited", "Too many requests. Please try again later.", 429)
        bucket.append(now)

    return limiter


def write_rate_limit(times: int | None = None, window_seconds: int | None = None):
    """Abuse guard for write endpoints (post gig, apply, invite, review).

    Keyed by authenticated user when available, else client IP, so one noisy
    network can't lock out an entire venue behind a shared IP.
    """
    limit = times if times is not None else settings.write_rate_limit
    window = window_seconds if window_seconds is not None else settings.write_rate_window

    async def limiter(request: Request) -> None:
        identity = request.client.host if request.client else "unknown"
        auth = request.headers.get("Authorization")
        if auth:
            identity = f"auth:{auth[-16:]}"
        key = f"{identity}:{request.url.path}"
        now = time.monotonic()
        bucket = _RATE_BUCKETS.setdefault(key, deque())
        while bucket and now - bucket[0] > window:
            bucket.popleft()
        if len(bucket) >= limit:
            raise AppError("rate_limited", "You're going a bit fast. Please try again shortly.", 429)
        bucket.append(now)

    return limiter
