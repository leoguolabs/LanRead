from collections import deque
from contextlib import asynccontextmanager
from dataclasses import dataclass, field
from pathlib import Path
from time import monotonic

from fastapi import Depends, FastAPI, Request
from fastapi.exception_handlers import request_validation_exception_handler
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from starlette.types import ASGIApp, Receive, Scope, Send

from .config import Settings, get_settings
from .logging_utils import configure_logging, get_logger
from . import a7s_collector, discovery, seo_analytics
from .routers import ai, key, metrics, notion_oauth, pages, update_policy


@asynccontextmanager
async def lifespan(app):
    settings = get_settings()
    configure_logging(settings)
    logger.info(
        "Startup complete (require_https=%s, metrics_file=%s, log_file=%s, a7s_client=%s, a7s_server=%s)",
        settings.require_https,
        settings.metrics_data_file,
        settings.log_file,
        bool((settings.a7s_site_key or "").strip()),
        bool((settings.a7s_secret_key or "").strip()),
    )
    async with a7s_collector.collector_lifespan():
        async with discovery.weekly_lifespan(app):
            yield


app = FastAPI(
    lifespan=lifespan,
    title="LanRead Server",
    version="0.1.0",
    description="Secure backend for LanRead API key delivery and future user services.",
)
logger = get_logger(__name__)


def _configured_cors(app: ASGIApp) -> ASGIApp:
    origins = get_settings().get_allowed_origins()
    if not origins:
        return app

    return CORSMiddleware(
        app,
        allow_origins=origins,
        allow_methods=["POST", "OPTIONS", "GET"],
        allow_headers=["*"],
        max_age=600,
    )


@dataclass
class RequestWindow:
    concurrent: int
    per_second: int
    starts: deque[float] = field(default_factory=deque)
    active: int = 0
    next_warning: float = 0


class DiscoverRequestLimit:
    """Keep independent capacity for page rendering, sitemap generation and search."""

    def __init__(self, app: ASGIApp):
        self.app = app
        self.pages = RequestWindow(concurrent=4, per_second=12)
        self.sitemaps = RequestWindow(concurrent=3, per_second=6)
        self.search = RequestWindow(concurrent=4, per_second=12)

    def _window(self, scope: Scope) -> RequestWindow | None:
        if scope["type"] != "http" or scope["method"] not in {"GET", "HEAD"}:
            return None
        path = scope["path"]
        if path == "/discover/":
            return self.pages
        if path in {
            "/discover/sitemap-guides.xml",
            "/discover/sitemap-guides-2.xml",
            "/discover/sitemap-books.xml",
            "/discover/sitemap-hubs.xml",
        }:
            return self.sitemaps
        if path == "/discover/api/v1/books":
            params = Request(scope).query_params
            if params.get("q", "").strip() or params.get("ready") == "true":
                return self.search
        return None

    async def __call__(self, scope: Scope, receive: Receive, send: Send):
        window = self._window(scope)
        if window is None:
            await self.app(scope, receive, send)
            return

        # Per worker, across all source IPs. Admission runs on the event
        # loop before any await, so excess requests never queue for threads.
        now = monotonic()
        while window.starts and window.starts[0] <= now - 1:
            window.starts.popleft()
        if window.active >= window.concurrent or len(window.starts) >= window.per_second:
            if now >= window.next_warning:
                logger.warning("Discover overload path=%s active=%d starts=%d",
                               scope["path"], window.active, len(window.starts))
                window.next_warning = now + 60
            response = JSONResponse(
                {"detail": "Discover is busy. Please retry shortly."},
                status_code=503,
                headers={"Retry-After": "5", "Cache-Control": "no-store"},
            )
            await response(scope, receive, send)
            return

        window.starts.append(now)
        window.active += 1
        try:
            await self.app(scope, receive, send)
        finally:
            window.active -= 1


app.add_middleware(DiscoverRequestLimit)
app.add_middleware(a7s_collector.A7sCrawlerMiddleware)
app.add_middleware(_configured_cors)


def _is_https(request: Request) -> bool:
    forwarded_proto = request.headers.get("x-forwarded-proto", "")
    return request.url.scheme == "https" or forwarded_proto == "https"


@app.exception_handler(RequestValidationError)
async def safe_validation_error(request: Request, exc: RequestValidationError):
    # FastAPI normally echoes invalid input, including the full Apple proof or a credential.
    if request.url.path.startswith(("/v2/ios/", "/v1/keys/", "/v1/oauth/", "/notion/")) or request.url.path == "/v1/metrics":
        return JSONResponse(status_code=422, content={"detail": "Invalid request"})
    return await request_validation_exception_handler(request, exc)


@app.middleware("http")
async def enforce_https(request: Request, call_next):
    settings = get_settings()
    if settings.require_https and not _is_https(request):
        logger.warning("Rejecting non-HTTPS request")
        return JSONResponse(status_code=400, content={"detail": "HTTPS is required for this endpoint"})

    response = await call_next(request)
    response.headers.setdefault(
        "Strict-Transport-Security",
        f"max-age={settings.hsts_max_age}; includeSubDomains",
    )
    response.headers.setdefault("Cache-Control", "no-store")
    if request.url.path.startswith(("/v1/", "/v2/", "/notion/", "/discover/api/")):
        response.headers["Referrer-Policy"] = "no-referrer"
    return response


@app.get("/health")
async def health(settings: Settings = Depends(get_settings)) -> dict:
    return {
        "status": "ok",
        "require_https": settings.require_https,
    }


app.include_router(key.router)
app.include_router(ai.router)
app.include_router(metrics.router)
app.include_router(seo_analytics.router)
app.mount("/discover", discovery.site, name="recommended-books")
app.include_router(pages.router)
app.mount("/assets", StaticFiles(directory=Path(__file__).parent / "static/landing/assets"), name="landing-assets")
app.include_router(notion_oauth.router)
app.include_router(update_policy.router)
