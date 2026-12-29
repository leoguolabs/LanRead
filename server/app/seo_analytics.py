from __future__ import annotations

import json
import os
import threading
from collections import Counter, deque
from dataclasses import dataclass, field
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Dict, List, Optional
from urllib.parse import urlparse

from fastapi import APIRouter, Depends, HTTPException, Query, Request, status
from fastapi.responses import HTMLResponse
from pydantic import BaseModel, Field

from .admin_locale import render_admin
from .config import Settings, get_settings
from .logging_utils import get_logger
from .routers.metrics import require_dashboard_user

logger = get_logger("seo_analytics")

_BOT_SIGNATURES = (
    ("googlebot", "Googlebot"),
    ("google-extended", "Google-Extended"),
    ("googleother", "GoogleOther"),
    ("bingbot", "Bingbot"),
    ("applebot", "Applebot"),
    ("duckduckbot", "DuckDuckBot"),
    ("duckassistbot", "DuckAssistBot"),
    ("baiduspider", "Baiduspider"),
    ("yandexbot", "YandexBot"),
    ("oai-searchbot", "OAI-SearchBot"),
    ("chatgpt-user", "ChatGPT-User"),
    ("gptbot", "GPTBot"),
    ("claude-searchbot", "Claude-SearchBot"),
    ("claude-user", "Claude-User"),
    ("claudebot", "ClaudeBot"),
    ("anthropic-ai", "Anthropic-AI"),
    ("perplexity-user", "Perplexity-User"),
    ("perplexitybot", "PerplexityBot"),
    ("bytespider", "Bytespider"),
    ("meta-externalagent", "Meta-ExternalAgent"),
    ("mistralai-user", "MistralAI-User"),
    ("deepseek", "DeepSeekBot"),
    ("kimi", "KimiBot"),
    ("ahrefsbot", "AhrefsBot"),
    ("semrushbot", "SemrushBot"),
    ("slurp", "YahooSlurp"),
)

_AI_REFERRER_HOSTS = (
    "chatgpt.com",
    "chat.openai.com",
    "perplexity.ai",
    "claude.ai",
    "gemini.google.com",
    "copilot.microsoft.com",
    "kimi.moonshot.cn",
    "kimi.com",
    "you.com",
    "phind.com",
    "grok.com",
    "deepseek.com",
)


def detect_bot(user_agent: str) -> Optional[str]:
    lowered = (user_agent or "").lower()
    if not lowered:
        return None
    for signature, label in _BOT_SIGNATURES:
        if signature in lowered:
            return label
    if "bot" in lowered or "crawler" in lowered or "spider" in lowered:
        return "OtherBot"
    return None


def classify_source_channel(referrer: str, utm_source: Optional[str] = None) -> tuple[str, str]:
    """Classify traffic source without storing PII."""
    if utm_source:
        src = utm_source.strip().lower()
        if any(ai in src for ai in ("chatgpt", "openai", "perplexity", "claude", "gemini", "kimi", "deepseek")):
            return "ai_search", src
        if "google" in src:
            return "google_campaign", src
        if "reddit" in src or "twitter" in src or "x.com" in src or "zhihu" in src or "xiaohongshu" in src:
            return "social", src
        if "github" in src:
            return "github", src
        return "campaign", src

    if not referrer:
        return "direct", ""

    host = (urlparse(referrer).hostname or "").lower()
    if not host:
        return "direct", ""
    if any(host == ai_host or host.endswith(f".{ai_host}") for ai_host in _AI_REFERRER_HOSTS):
        return "ai_search", host
    if "google." in host:
        return "google_organic", host
    if "bing.com" in host:
        return "bing_organic", host
    if "duckduckgo.com" in host:
        return "duckduckgo_organic", host
    if "baidu.com" in host:
        return "baidu_organic", host
    if "yahoo." in host:
        return "yahoo_organic", host
    if "naver.com" in host:
        return "naver_organic", host
    if "github.com" in host:
        return "github", host
    if any(social in host for social in ("reddit.com", "t.co", "x.com", "twitter.com", "zhihu.com", "v2ex.com", "sspai.com", "producthunt.com")):
        return "social", host
    return "referral", host


@dataclass
class SEOEvent:
    timestamp: str
    event_type: str  # pageview | bot_crawl | cta_click
    path: str
    lang: str = "en"
    source_channel: str = "direct"
    referrer_host: str = ""
    bot_name: Optional[str] = None
    cta_target: Optional[str] = None
    cta_label: Optional[str] = None
    status_code: int = 200
    utm_source: Optional[str] = None
    utm_medium: Optional[str] = None
    utm_campaign: Optional[str] = None

    def to_dict(self) -> dict:
        return {
            "timestamp": self.timestamp,
            "event_type": self.event_type,
            "path": self.path,
            "lang": self.lang,
            "source_channel": self.source_channel,
            "referrer_host": self.referrer_host,
            "bot_name": self.bot_name,
            "cta_target": self.cta_target,
            "cta_label": self.cta_label,
            "status_code": self.status_code,
            "utm_source": self.utm_source,
            "utm_medium": self.utm_medium,
            "utm_campaign": self.utm_campaign,
        }


class SEOAnalyticsStore:
    def __init__(self, file_path: Path, max_events: int = 20_000):
        self.file_path = file_path
        self.max_events = max_events
        self._lock = threading.Lock()
        self._events: deque[dict] = deque(maxlen=max_events)
        self._load()

    def _load(self) -> None:
        if not self.max_events or not self.file_path.exists():
            return
        try:
            # Read backwards until the in-memory window is full. Keep partial
            # lines as bytes because a block boundary can split a UTF-8 character.
            with self.file_path.open("rb") as handle:
                position = handle.seek(0, os.SEEK_END)
                remainder = b""
                while position > 0:
                    size = min(position, 128 * 1024)
                    position -= size
                    handle.seek(position)
                    lines = (handle.read(size) + remainder).split(b"\n")
                    if position:
                        remainder = lines.pop(0)
                    for line in reversed(lines):
                        if not line.strip():
                            continue
                        try:
                            event = json.loads(line)
                        except (json.JSONDecodeError, UnicodeDecodeError):
                            continue
                        if not isinstance(event, dict):
                            continue
                        self._events.appendleft(event)
                        if len(self._events) == self.max_events:
                            return
        except OSError as exc:
            logger.warning("Failed to load SEO analytics file %s: %s", self.file_path, exc)

    def record(self, event: SEOEvent) -> None:
        data = event.to_dict()
        with self._lock:
            self._events.append(data)
            try:
                self.file_path.parent.mkdir(parents=True, exist_ok=True)
                with self.file_path.open("a", encoding="utf-8") as handle:
                    handle.write(json.dumps(data, ensure_ascii=False) + "\n")
            except OSError as exc:
                logger.warning("Failed to write SEO analytics event: %s", exc)

    def summarize(self, days: int = 30) -> dict:
        cutoff = datetime.now(timezone.utc) - timedelta(days=days)
        with self._lock:
            snapshot = list(self._events)

        pageviews = 0
        bot_crawls = 0
        cta_clicks = 0
        appstore_clicks = 0
        google_organic_visits = 0
        search_organic_visits = 0
        ai_search_visits = 0

        by_channel: Counter[str] = Counter()
        by_lang: Counter[str] = Counter()
        by_path: Counter[str] = Counter()
        by_section: Counter[str] = Counter()
        by_bot: Counter[str] = Counter()
        by_cta: Counter[str] = Counter()
        by_day: Dict[str, Dict[str, int]] = {}

        for item in snapshot:
            raw_ts = item.get("timestamp")
            try:
                ts = datetime.fromisoformat(raw_ts)
                if ts.tzinfo is None:
                    ts = ts.replace(tzinfo=timezone.utc)
            except Exception:
                continue
            if ts < cutoff:
                continue

            day_key = ts.strftime("%Y-%m-%d")
            day_bucket = by_day.setdefault(day_key, {"pageviews": 0, "google_organic": 0, "bot_crawls": 0, "appstore_clicks": 0})
            ev_type = item.get("event_type", "pageview")
            path = item.get("path", "/")
            lang = item.get("lang", "en")
            channel = item.get("source_channel", "direct")
            section = "discover" if path.startswith("/discover") else "main"

            if ev_type == "bot_crawl":
                bot_crawls += 1
                day_bucket["bot_crawls"] += 1
                by_bot[item.get("bot_name") or "UnknownBot"] += 1
            elif ev_type == "cta_click":
                cta_clicks += 1
                target = item.get("cta_target") or "unknown"
                by_cta[target] += 1
                if target == "appstore":
                    appstore_clicks += 1
                    day_bucket["appstore_clicks"] += 1
            else:
                pageviews += 1
                day_bucket["pageviews"] += 1
                by_channel[channel] += 1
                by_lang[lang] += 1
                by_path[path] += 1
                by_section[section] += 1
                if channel == "google_organic":
                    google_organic_visits += 1
                    day_bucket["google_organic"] += 1
                if channel.endswith("_organic"):
                    search_organic_visits += 1
                if channel == "ai_search":
                    ai_search_visits += 1

        appstore_ctr = round((appstore_clicks / pageviews) * 100, 2) if pageviews > 0 else 0.0
        return {
            "window_days": days,
            "generated_at": datetime.now(timezone.utc).isoformat(),
            "totals": {
                "pageviews": pageviews,
                "google_organic_visits": google_organic_visits,
                "search_organic_visits": search_organic_visits,
                "ai_search_visits": ai_search_visits,
                "bot_crawls": bot_crawls,
                "cta_clicks": cta_clicks,
                "appstore_clicks": appstore_clicks,
                "appstore_ctr_percent": appstore_ctr,
            },
            "by_channel": dict(by_channel.most_common(12)),
            "by_section": dict(by_section.most_common(6)),
            "by_lang": dict(by_lang.most_common(10)),
            "top_pages": dict(by_path.most_common(20)),
            "by_bot": dict(by_bot.most_common(12)),
            "by_cta": dict(by_cta.most_common(12)),
            "daily": dict(sorted(by_day.items())),
        }


_store_lock = threading.Lock()
_stores: Dict[str, SEOAnalyticsStore] = {}


def get_seo_analytics_store(file_path: str, max_events: int = 20_000) -> SEOAnalyticsStore:
    key = str(Path(file_path).resolve())
    with _store_lock:
        store = _stores.get(key)
        if store is None:
            store = SEOAnalyticsStore(Path(file_path), max_events=max_events)
            _stores[key] = store
        return store


def record_page_hit(request: Request, path: str, lang: str, status_code: int = 200) -> None:
    """Record a public HTML page hit or search crawler visit."""
    try:
        settings = get_settings()
        store = get_seo_analytics_store(settings.seo_analytics_file, settings.seo_analytics_max_events)
        ua = request.headers.get("user-agent", "")
        bot_name = detect_bot(ua)
        referrer = request.headers.get("referer", "")
        utm_source = request.query_params.get("utm_source")
        utm_medium = request.query_params.get("utm_medium")
        utm_campaign = request.query_params.get("utm_campaign")
        channel, ref_host = classify_source_channel(referrer, utm_source)
        event = SEOEvent(
            timestamp=datetime.now(timezone.utc).isoformat(),
            event_type="bot_crawl" if bot_name else "pageview",
            path=path,
            lang=lang,
            source_channel=channel,
            referrer_host=ref_host,
            bot_name=bot_name,
            status_code=status_code,
            utm_source=utm_source,
            utm_medium=utm_medium,
            utm_campaign=utm_campaign,
        )
        store.record(event)
    except Exception as exc:
        logger.debug("Skipping SEO page hit logging: %s", exc)


class SEOClientEventPayload(BaseModel):
    event_type: str = Field(default="cta_click", max_length=32)
    path: str = Field(default="/", max_length=256)
    lang: str = Field(default="en", max_length=16)
    cta_target: Optional[str] = Field(default=None, max_length=64)
    cta_label: Optional[str] = Field(default=None, max_length=128)
    referrer: Optional[str] = Field(default=None, max_length=512)


router = APIRouter(tags=["seo"])


@router.post("/v1/seo/event", status_code=status.HTTP_202_ACCEPTED, include_in_schema=False)
async def ingest_seo_client_event(
    payload: SEOClientEventPayload,
    request: Request,
    settings: Settings = Depends(get_settings),
) -> dict:
    if payload.event_type not in {"cta_click", "tool_complete"}:
        raise HTTPException(status_code=400, detail="Unsupported event type")

    referrer = payload.referrer or request.headers.get("referer", "")
    channel, ref_host = classify_source_channel(referrer)
    store = get_seo_analytics_store(settings.seo_analytics_file, settings.seo_analytics_max_events)
    store.record(
        SEOEvent(
            timestamp=datetime.now(timezone.utc).isoformat(),
            event_type="cta_click",
            path=payload.path,
            lang=payload.lang,
            source_channel=channel,
            referrer_host=ref_host,
            cta_target=payload.cta_target,
            cta_label=payload.cta_label,
        )
    )
    return {"status": "accepted"}


@router.get("/v1/seo/summary", summary="Get first-party SEO baseline summary")
async def get_seo_summary(
    days: int = Query(default=30, ge=1, le=365),
    _user: str = Depends(require_dashboard_user),
    settings: Settings = Depends(get_settings),
) -> dict:
    store = get_seo_analytics_store(settings.seo_analytics_file, settings.seo_analytics_max_events)
    summary = store.summarize(days=days)
    summary["configuration"] = {
        "site_base_url": settings.site_base_url.rstrip("/"),
        "google_site_verification_configured": bool(settings.google_site_verification),
        "a7s_configured": bool((settings.a7s_site_key or "").strip()),
        "a7s_server_side_configured": bool((settings.a7s_secret_key or "").strip()),
        "plausible_configured": bool(settings.plausible_domain),
        "umami_configured": bool(settings.umami_website_id and settings.umami_script_url),
        "ga4_configured": bool(settings.ga4_measurement_id),
        "app_store_provider_token_configured": bool(settings.app_store_provider_token),
    }
    return summary


SEO_DASHBOARD_HTML = """<!DOCTYPE html>
<html lang="{{ lang }}">
<head>
<meta charset="UTF-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<meta name="robots" content="noindex, nofollow" />
<title>{{ t("LanRead SEO Baseline Dashboard") }}</title>
<style>
  body { font-family: -apple-system, BlinkMacSystemFont, sans-serif; background:#0d0f14; color:#ece8df; margin:0; padding:clamp(12px,4vw,32px); }
  .wrap { max-width:1080px; margin:0 auto; }
  h1 { margin:0 0 8px; font-size:28px; }
  .sub { color:#8d909c; margin-bottom:24px; }
  .grid { display:grid; grid-template-columns:repeat(auto-fit,minmax(180px,1fr)); gap:14px; margin-bottom:28px; }
  .card { background:#14171f; border:1px solid rgba(255,255,255,.08); border-radius:14px; padding:18px; }
  .card small { color:#8d909c; display:block; margin-bottom:6px; text-transform:uppercase; font-size:11px; letter-spacing:.08em; }
  .card strong { font-size:28px; color:#ffb547; }
  .tables { display:grid; grid-template-columns:repeat(auto-fit,minmax(min(100%,280px),1fr)); gap:18px; }
  table { width:100%; border-collapse:collapse; background:#14171f; border-radius:14px; overflow:hidden; border:1px solid rgba(255,255,255,.08); }
  th, td { padding:10px 14px; text-align:left; border-bottom:1px solid rgba(255,255,255,.06); font-size:14px; overflow-wrap:anywhere; }
  th { color:#8d909c; font-weight:600; font-size:12px; text-transform:uppercase; }
  nav { display:flex; flex-wrap:wrap; gap:16px; margin-bottom:18px; }
  nav a { color:#b5bbcb; }
  nav a[aria-current="true"] { color:#ffb547; }
</style>
</head>
<body>
<div class="wrap">
  <nav aria-label="{{ t('Language') }}">
    <a href="?lang=en&amp;days={{ data.window_days }}" lang="en"{% if lang == "en" %} aria-current="true"{% endif %}>English</a>
    <a href="?lang=zh-hant&amp;days={{ data.window_days }}" lang="zh-Hant"{% if lang == "zh-Hant" %} aria-current="true"{% endif %}>繁體中文</a>
  </nav>
  <h1>{{ t("LanRead SEO Baseline ({days}d)").format(days=data.window_days) }}</h1>
  <p class="sub">{{ t("First-party privacy-friendly telemetry · Zero PII · Generated") }} {{ data.generated_at }}</p>
  <div class="grid">
    <div class="card"><small>{{ t("Pageviews") }}</small><strong>{{ data.totals.pageviews }}</strong></div>
    <div class="card"><small>{{ t("Google Organic") }}</small><strong>{{ data.totals.google_organic_visits }}</strong></div>
    <div class="card"><small>{{ t("AI Search") }}</small><strong>{{ data.totals.ai_search_visits }}</strong></div>
    <div class="card"><small>{{ t("Bot Crawls") }}</small><strong>{{ data.totals.bot_crawls }}</strong></div>
    <div class="card"><small>{{ t("App Store Clicks") }}</small><strong>{{ data.totals.appstore_clicks }}</strong></div>
    <div class="card"><small>{{ t("App Store CTR") }}</small><strong>{{ data.totals.appstore_ctr_percent }}%</strong></div>
  </div>
  <div class="tables">
    {% for key, title, metric in [
      ("by_section", "Section", "Visits"),
      ("by_channel", "Channel", "Visits"),
      ("by_lang", "Language", "Visits"),
      ("top_pages", "Top Pages", "Visits"),
      ("by_bot", "Search Crawlers", "Hits"),
    ] %}
    <table>
      <thead><tr><th>{{ t(title) }}</th><th>{{ t(metric) }}</th></tr></thead>
      <tbody>
        {% for label, count in data[key].items() %}
        <tr>
          <td>{{ t(label) if key in ("by_section", "by_channel", "by_lang") else label }}</td>
          <td><strong>{{ count }}</strong></td>
        </tr>
        {% else %}
        <tr><td colspan="2" style="color:#8d909c">{{ t("No data yet") }}</td></tr>
        {% endfor %}
      </tbody>
    </table>
    {% endfor %}
  </div>
</div>
</body>
</html>"""


@router.get("/metrics/seo", response_class=HTMLResponse, include_in_schema=False)
async def seo_dashboard(
    days: int = Query(default=30, ge=1, le=365),
    lang: str = "en",
    _user: str = Depends(require_dashboard_user),
    settings: Settings = Depends(get_settings),
) -> HTMLResponse:
    store = get_seo_analytics_store(settings.seo_analytics_file, settings.seo_analytics_max_events)
    response = render_admin(
        SEO_DASHBOARD_HTML,
        lang,
        translations=("zh-hant",),
        data=store.summarize(days=days),
    )
    response.headers["Cache-Control"] = "no-store"
    response.headers["X-Robots-Tag"] = "noindex, nofollow"
    return response
