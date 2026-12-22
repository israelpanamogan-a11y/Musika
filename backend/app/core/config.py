"""Application settings loaded from environment / backend/.env."""
from functools import lru_cache

from pydantic import field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    environment: str = "dev"  # "dev" | "production"
    database_url: str = "postgresql+asyncpg://postgres:postgres@localhost:5432/musika_api"
    # Dev-only default. HS256 wants >= 32 bytes of key material (RFC 7518 §3.2).
    secret_key: str = "musika-dev-secret-2026-do-not-use-in-production"
    access_token_minutes: int = 30
    refresh_token_days: int = 14
    cors_origins: list[str] = ["*"]
    auth_rate_limit: int = 30
    auth_rate_window: int = 60
    # Phase 6 abuse guard for write endpoints (post gig, apply, invite, review).
    write_rate_limit: int = 30
    write_rate_window: int = 60
    sentry_dsn: str = ""
    port: int = 8000
    # Phase 6 email: "console" (default, logs the email) or "resend".
    email_provider: str = "console"
    email_from: str = "Musika <no-reply@musika.ph>"
    resend_api_key: str = ""
    # Public web URL, used to build links in emails (e.g. password reset).
    public_web_url: str = "http://127.0.0.1:3000"
    password_reset_minutes: int = 60
    # Profile photo uploads.
    # `upload_dir` is resolved relative to the backend package root, so it
    # works the same whether the API is started from backend/ or the repo root.
    upload_dir: str = "uploads"
    # Hard ceiling on an uploaded photo. The limit is enforced while the
    # bytes are read, not taken from the client's Content-Length header.
    photo_max_bytes: int = 2 * 1024 * 1024  # 2 MB

    # Bulk Talent Search payments. "dev" is a server-side local-only provider;
    # production must use a real provider such as "paymongo".
    payment_provider: str = "dev"
    paymongo_secret_key: str = ""
    paymongo_public_key: str = ""
    paymongo_webhook_secret: str = ""
    payment_webhook_secret: str = "musika-dev-payment-webhook-secret"
    payment_success_url: str = ""
    payment_cancel_url: str = ""

    @field_validator("database_url", mode="before")
    @classmethod
    def _force_async_driver(cls, value: str) -> str:
        """Normalise a libpq-style Postgres URL for asyncpg.

        Managed providers (Neon, Supabase, Railway…) hand out URLs with
        libpq parameters that asyncpg does not understand:
            ?sslmode=require      -> TypeError: unexpected keyword 'sslmode'
            ?channel_binding=require
        asyncpg wants `ssl=` instead, and ignores `channel_binding`.
        """
        url = str(value)
        if url.startswith("postgres://"):
            url = url.replace("postgres://", "postgresql+asyncpg://", 1)
        elif url.startswith("postgresql://"):
            url = url.replace("postgresql://", "postgresql+asyncpg://", 1)

        if "?" not in url:
            return url

        base, _, query = url.partition("?")
        params: list[str] = []
        for part in query.split("&"):
            if not part:
                continue
            key, _, val = part.partition("=")
            if key == "sslmode":
                # asyncpg accepts the same mode names via `ssl`.
                params.append(f"ssl={val}")
            elif key == "channel_binding":
                # Not an asyncpg option; the ssl= setting already enforces TLS.
                continue
            else:
                params.append(part)
        return f"{base}?{'&'.join(params)}" if params else base

    @property
    def is_production(self) -> bool:
        return self.environment.lower() in {"production", "prod"}

    def assert_production_sane(self) -> None:
        """Fail fast in production on dev-only defaults (Phase 6 secrets/CORS)."""
        if not self.is_production:
            return
        if self.secret_key in {"", "musika-dev-secret-2026-do-not-use-in-production",
                               "musika-dev-secret-2026", "change-me-in-production"}:
            raise RuntimeError("SECRET_KEY must be set to a random value in production.")
        if len(self.secret_key.encode("utf-8")) < 32:
            raise RuntimeError("SECRET_KEY must be at least 32 bytes (HS256 requires 256 bits).")
        if self.cors_origins == ["*"]:
            raise RuntimeError("CORS_ORIGINS must list your real web domain in production (e.g. [\"https://musika.ph\"])." )
        if self.payment_provider == "dev":
            raise RuntimeError("PAYMENT_PROVIDER must not be 'dev' in production.")
        if self.payment_provider == "paymongo" and not self.paymongo_secret_key:
            raise RuntimeError("PAYMONGO_SECRET_KEY is required when PAYMENT_PROVIDER=paymongo.")
        if not self.payment_webhook_secret or self.payment_webhook_secret == "musika-dev-payment-webhook-secret":
            raise RuntimeError("PAYMENT_WEBHOOK_SECRET must be a strong secret in production.")


@lru_cache
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
