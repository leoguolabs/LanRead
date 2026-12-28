from __future__ import annotations

import asyncio
import ipaddress
import json
import re
import time
from collections import deque
from contextlib import asynccontextmanager
from typing import Any, Callable, Dict, List, Optional
from urllib.parse import urlparse

import httpx
from starlette.types import ASGIApp, Message, Receive, Scope, Send

from .config import Settings, get_settings
from .logging_utils import get_logger

logger = get_logger("a7s_collector")

# Mirrors A7s official server-side collection filters (https://a7s.ai/docs/server-side)
# plus major regional AI crawlers. Keeps robots.txt, llms.txt, sitemaps and feeds.
AUTOMATED_UA_RE = re.compile(
    r"bot|crawl|spider|slurp|scrap|fetch|preview|headless|python|curl|wget|"
    r"http-?client|okhttp|axios|undici|go-http|java/|"
    r"ChatGPT|OpenAI|Claude|Anthropic|Perplexity|GoogleOther|Google-Extended|"
    r"Bytespider|meta-external|Mistral|cohere|DeepSeek|Kimi|Applebot|DuckAssist",
    re.IGNORECASE,
)
SIGNATURE_AGENT_RE = re.compile(r'"https?://[^"]+"', re.IGNORECASE)
CONTROL_CHARS_RE = re.compile(r"[\x00-\x1f\x7f]")
ASSET_PATH_RE = re.compile(
    r"\.(?:js|mjs|css|map|png|jpe?g|gif|webp|avif|svg|ico|woff2?|ttf|mp4|webm|webmanifest|json)$",
    re.IGNORECASE,
)
SKIP_PATH_RE = re.compile(
    r"^/(?:"
    r"v[0-9]+(?:/|$)|admin(?:/|$)|metrics(?:/|$)|health(?:/|$)|notion(?:/|$)|"
    r"(?:[a-z]{2}/)?privacy(?:/|$)|"
    r"discover/api(?:/|$)|discover/data(?:/|$)|discover/covers(?:/|$)|"
    r"api(?:/|$)|\.env(?:\.|$)|\.git(?:/|$)|"
    r"wp-login\.php|wp-admin(?:/|$)|xmlrpc\.php|phpmyadmin(?:/|$)"
    r")",
    re.IGNORECASE,
)

MAX_BATCH_EVENTS = 500
MAX_BATCH_BYTES = 200_000  # Stay comfortably below A7s 256 KB limit
MAX_QUEUE_EVENTS = 2_000


def sanitize_signature_agent(raw: Optional[str]) -> str:
    if not raw:
        return ""
    cleaned = CONTROL_CHARS_RE.sub(" ", raw).strip()
    return cleaned[:256]


def sanitize_referer_origin(raw: Optional[str]) -> str:
    if not raw:
        return ""
    try:
        parsed = urlparse(raw.strip())
    except ValueError:
        return ""
    if parsed.scheme in {"http", "https"} and parsed.netloc:
        return f"{parsed.scheme}://{parsed.netloc}"
    return ""


def extract_trusted_single_ip(headers: Dict[str, str], trusted_header: Optional[str]) -> str:
    """Return a single valid client IP from a proxy-overwritten header, never X-Forwarded-For."""
    candidates: List[str] = []
    if trusted_header and trusted_header.strip():
        val = headers.get(trusted_header.strip().lower(), "")
        if val:
            candidates.append(val)
    else:
        for fallback in ("cf-connecting-ip", "x-real-ip"):
            val = headers.get(fallback, "")
            if val:
                candidates.append(val)
                break

    for raw in candidates:
        candidate = raw.strip()
        if not candidate or "," in candidate or any(ch.isspace() for ch in candidate):
            continue
        try:
            ipaddress.ip_address(candidate)
        except ValueError:
            continue
        return candidate
    return ""


def build_a7s_server_event(
    *,
    method: str,
    path: str,
    headers: Dict[str, str],
    status_code: int,
    settings: Settings,
    timestamp: Optional[int] = None,
) -> Optional[Dict[str, Any]]:
    secret = (settings.a7s_secret_key or "").strip()
    if not secret:
        return None
    if method not in {"GET", "HEAD"}:
        return None
    if not path or not path.startswith("/"):
        return None
    if ASSET_PATH_RE.search(path) or SKIP_PATH_RE.search(path):
        return None

    ua = (headers.get("user-agent") or "").strip()
    sa = sanitize_signature_agent(headers.get("signature-agent"))
    if not (AUTOMATED_UA_RE.search(ua) or SIGNATURE_AGENT_RE.search(sa)):
        return None

    client_ip = extract_trusted_single_ip(headers, settings.a7s_trusted_ip_header)
    if not client_ip:
        return None

    origin = settings.a7s_origin(headers.get("host", ""))
    if not origin:
        return None
    event: Dict[str, Any] = {
        "t": int(timestamp if timestamp is not None else time.time()),
        "u": f"{origin}{path}",
        "ua": ua[:512],
        "ip": client_ip,
        "r": sanitize_referer_origin(headers.get("referer")),
        "st": int(status_code),
    }
    if sa:
        event["sa"] = sa
    return event


class A7sBatchCollector:
    """Bounded async batcher for A7s server-side AI crawler collection."""

    def __init__(
        self,
        *,
        flush_interval: float = 5.0,
        flush_threshold: int = 100,
        max_queue: int = MAX_QUEUE_EVENTS,
        timeout: float = 5.0,
        transport: Optional[httpx.AsyncBaseTransport] = None,
        settings_provider: Callable[[], Settings] = get_settings,
    ) -> None:
        self.flush_interval = flush_interval
        self.flush_threshold = flush_threshold
        self.timeout = timeout
        self._transport = transport
        self._settings_provider = settings_provider
        self._queue: deque[Dict[str, Any]] = deque(maxlen=max_queue)
        self._flush_event = asyncio.Event()
        self._worker_task: Optional[asyncio.Task[None]] = None
        self._client: Optional[httpx.AsyncClient] = None
        self._last_error_log_at: float = 0.0

    def enqueue(self, event: Dict[str, Any]) -> None:
        self._queue.append(event)
        if len(self._queue) >= self.flush_threshold:
            self._flush_event.set()

    def _drain_batch(self) -> List[Dict[str, Any]]:
        batch: List[Dict[str, Any]] = []
        total_bytes = 16  # {"events":[]}
        while self._queue and len(batch) < MAX_BATCH_EVENTS:
            nxt = self._queue[0]
            encoded_len = len(json.dumps(nxt, ensure_ascii=False, separators=(",", ":")).encode("utf-8")) + 1
            if batch and total_bytes + encoded_len > MAX_BATCH_BYTES:
                break
            self._queue.popleft()
            batch.append(nxt)
            total_bytes += encoded_len
        return batch

    async def flush_once(self) -> int:
        settings = self._settings_provider()
        secret = (settings.a7s_secret_key or "").strip()
        if not secret:
            self._queue.clear()
            return 0

        sent = 0
        while self._queue:
            batch = self._drain_batch()
            if not batch:
                break
            ok = await self._post_batch(
                collect_url=(settings.a7s_collect_url or "https://a7s.ai/api/collect").strip(),
                secret_key=secret,
                events=batch,
            )
            if ok:
                sent += len(batch)
            else:
                break
        return sent

    async def _post_batch(self, *, collect_url: str, secret_key: str, events: List[Dict[str, Any]]) -> bool:
        own_client = self._client is None
        client = self._client or httpx.AsyncClient(timeout=self.timeout, transport=self._transport)
        try:
            response = await client.post(
                collect_url,
                headers={
                    "Authorization": f"Bearer {secret_key}",
                    "Content-Type": "application/json",
                },
                json={"events": events},
            )
            if response.status_code in {200, 202}:
                return True
            self._log_throttled_warning(
                "A7s server-side collect rejected batch status=%s count=%d",
                response.status_code,
                len(events),
            )
            return False
        except Exception as exc:
            self._log_throttled_warning("A7s server-side collect failed: %s", exc)
            return False
        finally:
            if own_client:
                await client.aclose()

    def _log_throttled_warning(self, message: str, *args: Any) -> None:
        now = time.monotonic()
        if now - self._last_error_log_at >= 60.0:
            self._last_error_log_at = now
            logger.warning(message, *args)

    async def _run_loop(self) -> None:
        while True:
            try:
                await asyncio.wait_for(self._flush_event.wait(), timeout=self.flush_interval)
            except asyncio.TimeoutError:
                pass
            except asyncio.CancelledError:
                break
            self._flush_event.clear()
            if self._queue:
                await self.flush_once()

    async def start(self) -> None:
        if self._client is None:
            self._client = httpx.AsyncClient(timeout=self.timeout, transport=self._transport)
        if self._worker_task is None or self._worker_task.done():
            # Each application lifespan can run on a new event loop.
            self._flush_event = asyncio.Event()
            self._worker_task = asyncio.create_task(self._run_loop())

    async def stop(self) -> None:
        if self._worker_task is not None and not self._worker_task.done():
            self._worker_task.cancel()
            try:
                await self._worker_task
            except asyncio.CancelledError:
                pass
        self._worker_task = None
        if self._queue:
            await self.flush_once()
        if self._client is not None:
            await self._client.aclose()
            self._client = None


collector = A7sBatchCollector()


@asynccontextmanager
async def collector_lifespan():
    await collector.start()
    try:
        yield
    finally:
        await collector.stop()


class A7sCrawlerMiddleware:
    """Lightweight ASGI middleware reporting automated/AI crawler GET/HEAD traffic to A7s."""

    def __init__(
        self,
        app: ASGIApp,
        batch_collector: A7sBatchCollector = collector,
        settings_provider: Callable[[], Settings] = get_settings,
    ) -> None:
        self.app = app
        self.batch_collector = batch_collector
        self.settings_provider = settings_provider

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if scope["type"] != "http":
            await self.app(scope, receive, send)
            return

        method = scope.get("method", "")
        if method not in {"GET", "HEAD"}:
            await self.app(scope, receive, send)
            return

        status_code = 0

        async def send_wrapper(message: Message) -> None:
            nonlocal status_code
            if message["type"] == "http.response.start":
                status_code = int(message.get("status", 0))
            await send(message)

        try:
            await self.app(scope, receive, send_wrapper)
        finally:
            try:
                settings = self.settings_provider()
                if settings.a7s_secret_key:
                    headers = {
                        k.decode("latin-1").lower(): v.decode("latin-1")
                        for k, v in scope.get("headers", ())
                    }
                    event = build_a7s_server_event(
                        method=method,
                        path=scope.get("path", ""),
                        headers=headers,
                        status_code=status_code,
                        settings=settings,
                    )
                    if event is not None:
                        self.batch_collector.enqueue(event)
            except Exception as exc:
                logger.debug("Skipping A7s server-side event capture: %s", exc)
