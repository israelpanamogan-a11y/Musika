"""Musika API entrypoint. Runs with: uvicorn app.main:app --host 0.0.0.0 --port 8000"""
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles

from app.core.config import settings
from app.core.errors import register_exception_handlers
from app.core.uploads import uploads_root
from app.routers import (
    admin,
    admin_recruitment,
    applications,
    auth,
    bulk_search,
    dashboard,
    gigs,
    health,
    invites,
    membership,
    monetization,
    musicians,
    photos,
    recruitment,
    reviews,
)


def _maybe_init_sentry() -> None:
    """Phase 6 monitoring: only when SENTRY_DSN is a real DSN."""
    dsn = (settings.sentry_dsn or "").strip()
    if not dsn:
        return
    try:
        import sentry_sdk  # type: ignore
        sentry_sdk.init(dsn=dsn, environment=settings.environment, traces_sample_rate=0.1)
    except Exception:
        # Never crash the API if Sentry is absent/misconfigured.
        return


def create_app() -> FastAPI:
    settings.assert_production_sane()
    _maybe_init_sentry()
    app = FastAPI(
        title="Musika API",
        version="0.1.0",
        description=(
            "Marketplace for Filipino musicians: find gigs, get recruited, get visible.\n\n"
            "Roles: **musician** (applies to gigs) / **client** (venues, organisers) / "
            "**recruiter** (labels, producers) / **admin** (monetization monitoring). "
            "Currency: PHP."
        ),
    )
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origins,
        allow_credentials=False,
        allow_methods=["*"],
        allow_headers=["*"],
    )
    app.include_router(auth.router, prefix="/api/v1")
    app.include_router(musicians.router, prefix="/api/v1")
    app.include_router(gigs.router, prefix="/api/v1")
    app.include_router(applications.router, prefix="/api/v1")
    app.include_router(invites.router, prefix="/api/v1")
    app.include_router(reviews.router, prefix="/api/v1")
    app.include_router(dashboard.router, prefix="/api/v1")
    app.include_router(photos.router, prefix="/api/v1")
    app.include_router(membership.router, prefix="/api/v1")
    app.include_router(monetization.router, prefix="/api/v1")
    app.include_router(bulk_search.router, prefix="/api/v1")
    app.include_router(recruitment.router, prefix="/api/v1")
    app.include_router(admin.router, prefix="/api/v1")
    app.include_router(admin_recruitment.router, prefix="/api/v1")
    app.include_router(health.router)
    # Profile photos are public (they appear on the musician directory), so
    # they are served as static files rather than through an authenticated
    # endpoint. The folder holds only images the server itself validated.
    uploads_root().mkdir(parents=True, exist_ok=True)
    app.mount("/uploads", StaticFiles(directory=str(uploads_root())), name="uploads")
    register_exception_handlers(app)
    return app


app = create_app()
