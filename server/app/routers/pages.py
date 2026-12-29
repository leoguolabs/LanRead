import json
import re
from datetime import date
from functools import lru_cache
from html import escape
from pathlib import Path
from typing import Dict
from urllib.parse import urlparse

from fastapi import APIRouter, HTTPException, Request
from fastapi.responses import FileResponse, HTMLResponse, JSONResponse, PlainTextResponse, RedirectResponse, Response
from jinja2 import Environment, FileSystemLoader

from ..discovery import locales as discovery_locales, render_footer
from ..config import get_settings
from ..seo_analytics import record_page_hit
from ..seo_meta import (
    DOCUMENT_CANONICAL_PATHS,
    HOME_SEO,
    LANG_META,
    LANGUAGES,
    app_store_url,
    build_analytics_head_tags,
    build_document_json_ld,
    build_home_json_ld,
    build_seo_article_json_ld,
    canonical_url,
    hreflang_links,
    localized_path,
    normalize_lang,
)
from ..seo_pages_data import (
    COMPARE_PAGES,
    COMPARE_SLUGS,
    FEATURE_PAGES,
    FEATURE_SLUGS,
    SEO_NAV_LABELS,
    TOOL_PAGES,
    TOOL_SLUGS,
    TOOLS_HUB_META,
)

router = APIRouter(tags=["public"])

_STATIC_DIR = Path(__file__).resolve().parent.parent / "static"
_LANDING_DIR = _STATIC_DIR / "landing"
_LANDING_CONTENT_DIR = _LANDING_DIR / "content"
_LANDING_DESIGN_SYSTEM_PATH = _LANDING_DIR / "design-system.css"
_APP_ADS_TXT_PATH = _STATIC_DIR / "app-ads.txt"
_SERVER_STATIC_DIR = Path(__file__).resolve().parents[2] / "static"
_IPHONE_SCREENSHOT_DIR = _SERVER_STATIC_DIR / "screenshot" / "V1.0.5" / "AppStore" / "iPhone"
_DOWNLOAD_BADGE_FILES = {
    "download-app-store.svg": "download app store.svg",
    "download-mac-app-store.svg": "download mac app store.svg",
}
_ALLOWED_LANDING_CONTENT_IMAGE_EXTS = {".svg", ".png", ".jpg", ".jpeg", ".webp", ".gif", ".avif"}
_ALLOWED_IPHONE_SCREENSHOT_IMAGE_EXTS = {".png", ".jpg", ".jpeg", ".webp", ".avif"}
_ALLOWED_LANDING_COPY_LANGS = {code for code, *_ in LANGUAGES}
_NON_DEFAULT_LANGS = _ALLOWED_LANDING_COPY_LANGS - {"en"}
_PUBLIC_HTML_CACHE = "public, max-age=3600, stale-while-revalidate=86400"
_templates = Environment(loader=FileSystemLoader(_LANDING_DIR), autoescape=True)


def _infer_ai_provider_name(host: str) -> str:
    normalized = host.lower()
    if "azure" in normalized and "openai" in normalized:
        return "Microsoft Azure OpenAI"
    if "openai" in normalized:
        return "OpenAI"
    if "anthropic" in normalized:
        return "Anthropic"
    if "googleapis" in normalized or "gemini" in normalized or "generativelanguage" in normalized:
        return "Google AI"
    if "x.ai" in normalized or "xai" in normalized:
        return "xAI"
    if "deepseek" in normalized:
        return "DeepSeek"
    if "moonshot" in normalized or "kimi" in normalized:
        return "Moonshot AI"
    if "zhipu" in normalized:
        return "Zhipu AI"
    if "qianfan" in normalized or "wenxin" in normalized or "baidu" in normalized:
        return "Baidu AI"
    if "dashscope" in normalized or "aliyun" in normalized or "tongyi" in normalized:
        return "Alibaba Cloud (DashScope)"
    if "volcengine" in normalized or "doubao" in normalized:
        return "Volcengine (Doubao)"
    return "Custom AI Provider"


def _current_ai_provider_context() -> tuple[str, str]:
    try:
        endpoint = get_settings().api_endpoint.strip()
    except Exception:
        return "Configured AI Provider", "configured endpoint"

    if not endpoint:
        return "Configured AI Provider", "configured endpoint"

    host = urlparse(endpoint).hostname
    if not host:
        return "Configured AI Provider", "configured endpoint"

    return _infer_ai_provider_name(host), host


@lru_cache(maxsize=1)
def _extract_home_translations() -> Dict[str, Dict[str, object]]:
    """Parse the inline home copy once for server-rendered localization."""
    raw = (_LANDING_DIR / "index.html").read_text(encoding="utf-8")
    match = re.search(r"const\s+T\s*=\s*(\{.*?\n\});", raw, re.S)
    if not match:
        return {}
    js_obj = match.group(1)
    codes = "|".join(sorted(_NON_DEFAULT_LANGS))
    json_like = re.sub(rf"(?m)^({codes}):", r'"\1":', js_obj)
    try:
        parsed = json.loads(json_like)
        return parsed if isinstance(parsed, dict) else {}
    except json.JSONDecodeError:
        return {}


_DATA_I_TAG_RE = re.compile(
    r'(<(?P<tag>[a-zA-Z0-9]+)\b[^>]*\bdata-i="(?P<key>[^"]+)"[^>]*>)(?P<inner>.*?)(</(?P=tag)>)',
    re.S,
)


@lru_cache(maxsize=2)
def _home_copy(code: str) -> Dict[str, object]:
    return json.loads((_LANDING_CONTENT_DIR / f"home-{code}.json").read_text(encoding="utf-8"))


def _apply_ssr_home_translations(html: str, translations: Dict[str, object]) -> str:
    if not translations:
        return html

    def _replace(match: re.Match[str]) -> str:
        key = match.group("key")
        value = translations.get(key)
        if not isinstance(value, str):
            return match.group(0)
        return f"{match.group(1)}{value}{match.group(5)}"

    return _DATA_I_TAG_RE.sub(_replace, html)


def _language_switcher_items(page_key: str, active_lang: str) -> list[dict]:
    items = []
    for code, short, full, hreflang, _ in LANGUAGES:
        items.append(
            {
                "code": code,
                "short": short,
                "full": full,
                "hreflang": hreflang,
                "href": localized_path(page_key, code),
                "active": code == active_lang,
            }
        )
    return items


def _localized_doc_paths(lang: str) -> Dict[str, str]:
    return {name: localized_path(name, lang) for name in DOCUMENT_CANONICAL_PATHS}


def _footer_context(lang: str, app_href: str) -> dict:
    interface = LANG_META[lang]["hreflang"]
    copy = discovery_locales()[interface]
    return {
        "discover_href": f"/discover/?ui={interface}",
        "discover_label": copy["siteName"],
        "site_language_label": copy["siteLanguage"],
        "theme_label": copy["theme"],
        "shared_footer": render_footer(interface, download=app_href),
        "year": date.today().year,
    }


def _render_home(request: Request, lang: str) -> Response:
    code = normalize_lang(lang)
    settings = get_settings()
    base_url = settings.site_base_url.rstrip("/")
    app_href = app_store_url("home", code, settings.app_store_provider_token)
    meta = LANG_META[code]
    seo = HOME_SEO[code]
    home_copy = _home_copy(code) if code in {"hi", "zh-hant"} else _extract_home_translations().get(code, {})
    comparison = SEO_NAV_LABELS[code].get("versus", "vs")

    if request.method == "GET":
        record_page_hit(request, request.url.path, code, status_code=200)

    html = _templates.get_template("index.html").render(
        lang=code,
        html_lang=meta["hreflang"],
        og_locale=meta["og_locale"],
        seo=seo,
        seo_nav=SEO_NAV_LABELS[code],
        home_copy=home_copy,
        canonical=canonical_url(base_url, "home", code),
        hreflangs=hreflang_links(base_url, "home"),
        og_image=f"{base_url}/assets/og-card.png",
        json_ld=build_home_json_ld(base_url, code, app_href),
        analytics_tags=build_analytics_head_tags(settings, request.headers.get("host", "")),
        home_href=localized_path("home", code),
        tools_hub_href=localized_path("/tools/", code),
        feature_links=[
            {"href": localized_path(f"/features/{s}", code), "label": FEATURE_PAGES[s][code]["kicker"]}
            for s in FEATURE_SLUGS
        ],
        compare_links=[
            {"href": localized_path(f"/compare/{s}", code), "label": f"LanRead {comparison} {COMPARE_PAGES[s][code]['competitor']}"}
            for s in COMPARE_SLUGS
        ],
        tool_links=[
            {"href": localized_path(f"/tools/{s}", code), "label": TOOL_PAGES[s][code]["short_name"]}
            for s in TOOL_SLUGS
        ],
        localized_paths=_localized_doc_paths(code),
        language_switcher=_language_switcher_items("home", code),
        language_count=len(LANGUAGES),
        app_store_href=app_href,
        **_footer_context(code, app_href),
    )
    html = _apply_ssr_home_translations(html, home_copy)
    headers = {
        "Content-Language": meta["hreflang"],
        "Cache-Control": _PUBLIC_HTML_CACHE,
        "Vary": "Accept-Encoding",
    }
    if request.method == "HEAD":
        return Response(status_code=200, headers={**headers, "Content-Type": "text/html; charset=utf-8"})
    return HTMLResponse(html, headers=headers)


@router.api_route("/", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def marketing_home(request: Request, lang: str = "en") -> Response:
    return _render_home(request, lang)


@router.api_route("/zh-hant", methods=["GET", "HEAD"], include_in_schema=False)
@router.api_route("/zh", methods=["GET", "HEAD"], include_in_schema=False)
@router.api_route("/ja", methods=["GET", "HEAD"], include_in_schema=False)
@router.api_route("/ko", methods=["GET", "HEAD"], include_in_schema=False)
@router.api_route("/hi", methods=["GET", "HEAD"], include_in_schema=False)
async def marketing_home_lang_redirect(request: Request) -> RedirectResponse:
    return RedirectResponse(url=f"{request.url.path}/", status_code=301)


@router.api_route("/zh-hant/", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def marketing_home_zh_hant(request: Request) -> Response:
    return _render_home(request, "zh-hant")


@router.api_route("/zh/", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def marketing_home_zh(request: Request) -> Response:
    return _render_home(request, "zh")


@router.api_route("/ja/", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def marketing_home_ja(request: Request) -> Response:
    return _render_home(request, "ja")


@router.api_route("/ko/", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def marketing_home_ko(request: Request) -> Response:
    return _render_home(request, "ko")


@router.api_route("/hi/", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def marketing_home_hi(request: Request) -> Response:
    return _render_home(request, "hi")


@router.api_route("/robots.txt", methods=["GET", "HEAD"], include_in_schema=False)
async def robots_txt(request: Request) -> Response:
    base_url = get_settings().site_base_url.rstrip("/")
    body = (
        "User-agent: *\n"
        "Allow: /\n"
        "Disallow: /v1/\n"
        "Disallow: /metrics\n"
        "Disallow: /health\n"
        "Disallow: /discover/api/\n"
        "\n"
        f"Sitemap: {base_url}/sitemap-index.xml\n"
        f"Sitemap: {base_url}/sitemap.xml\n"
        f"Sitemap: {base_url}/discover/sitemap.xml\n"
    )
    headers = {"Cache-Control": "public, max-age=3600"}
    if request.method == "HEAD":
        return Response(status_code=200, headers={**headers, "Content-Type": "text/plain; charset=utf-8"})
    return PlainTextResponse(body, headers=headers)


@router.api_route("/llms.txt", methods=["GET", "HEAD"], include_in_schema=False)
async def llms_txt(request: Request) -> Response:
    base_url = get_settings().site_base_url.rstrip("/")
    feature_lines = "\n".join(
        f"- [{FEATURE_PAGES[slug]['en']['title']}]({base_url}/features/{slug}): {FEATURE_PAGES[slug]['en']['description']}"
        for slug in FEATURE_SLUGS
    )
    compare_lines = "\n".join(
        f"- [{COMPARE_PAGES[slug]['en']['title']}]({base_url}/compare/{slug}): {COMPARE_PAGES[slug]['en']['description']}"
        for slug in COMPARE_SLUGS
    )
    tool_lines = "\n".join(
        f"- [{TOOL_PAGES[slug]['en']['short_name']}]({base_url}/tools/{slug}): {TOOL_PAGES[slug]['en']['short_desc']}"
        for slug in TOOL_SLUGS
    )
    body = (
        "# LanRead\n\n"
        "> Local-first AI-powered EPUB reader for iPhone and iPad (iOS/iPadOS 16.0+) with AI book summaries, "
        "chapter skimming, inline translation/explanations, automatic Notion highlight sync, free browser-local EPUB tools, "
        "and a multilingual Hacker News book discovery & reading-guide catalog.\n\n"
        "## Languages\n\n"
        f"- [English Home]({base_url}/)\n"
        f"- [简体中文首页]({base_url}/zh/)\n"
        f"- [繁體中文首頁]({base_url}/zh-hant/)\n"
        f"- [日本語ホーム]({base_url}/ja/)\n"
        f"- [한국어 홈]({base_url}/ko/)\n"
        f"- [हिन्दी होम]({base_url}/hi/)\n\n"
        "## Book Discovery & Multilingual Reading Guides\n\n"
        f"- [LanRead Discover (English)]({base_url}/discover/?ui=en): 15,700+ books recommended in Hacker News discussions with 6-language full book and chapter reading guides.\n"
        f"- [澜阅书单 (简体中文)]({base_url}/discover/?ui=zh-Hans): 按推荐人数、口碑、话题与年份挑书，支持全书导读与逐章略读。\n"
        f"- [瀾閱書單（繁體中文）]({base_url}/discover/?ui=zh-Hant)\n"
        f"- [Guide Sitemap]({base_url}/discover/sitemap-guides.xml): English, Simplified Chinese and Traditional Chinese reading guides and chapters.\n"
        f"- [Guide Sitemap 2]({base_url}/discover/sitemap-guides-2.xml): Japanese, Korean and Hindi reading guides and chapters.\n"
        f"- [RSS Feed (English)]({base_url}/discover/feed.en.xml)\n"
        f"- [RSS Feed (繁體中文)]({base_url}/discover/feed.zh-Hant.xml)\n"
        f"- [RSS Feed (简体中文)]({base_url}/discover/feed.xml)\n\n"
        "## Core Features\n\n"
        f"{feature_lines}\n\n"
        "## Comparisons\n\n"
        f"{compare_lines}\n\n"
        "## Free Browser-Local EPUB Tools\n\n"
        f"- [Tools Hub]({base_url}/tools/): Client-side EPUB utilities with zero server upload.\n"
        f"{tool_lines}\n\n"
        "## Reference & Policies\n\n"
        f"- [Sitemap Index]({base_url}/sitemap-index.xml)\n"
        f"- [Support]({base_url}/support.html)\n"
        f"- [Privacy Policy]({base_url}/privacy)\n"
        f"- [Terms of Use]({base_url}/terms)\n"
        "- [App Store](https://apps.apple.com/us/app/lanread/id6759909721)\n"
        "- [GitHub (iOS)](https://github.com/leoguolabs/LanRead)\n"
        "- [GitHub (Android)](https://github.com/leoguolabs/LanRead-Android)\n"
    )
    headers = {"Cache-Control": "public, max-age=3600"}
    if request.method == "HEAD":
        return Response(status_code=200, headers={**headers, "Content-Type": "text/plain; charset=utf-8"})
    return PlainTextResponse(body, headers=headers)


@router.api_route("/sitemap-index.xml", methods=["GET", "HEAD"], include_in_schema=False)
async def sitemap_index_xml(request: Request) -> Response:
    base_url = get_settings().site_base_url.rstrip("/")
    children = (
        f"{base_url}/sitemap.xml",
        f"{base_url}/discover/sitemap-guides.xml",
        f"{base_url}/discover/sitemap-guides-2.xml",
        f"{base_url}/discover/sitemap-hubs.xml",
        f"{base_url}/discover/sitemap-books.xml",
    )
    entries = "\n".join(
        f"  <sitemap>\n    <loc>{escape(loc)}</loc>\n  </sitemap>"
        for loc in children
    )
    xml = (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<sitemapindex xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        f"{entries}\n"
        "</sitemapindex>\n"
    )
    headers = {"Cache-Control": "public, max-age=3600"}
    if request.method == "HEAD":
        return Response(status_code=200, headers={**headers, "Content-Type": "application/xml; charset=utf-8"})
    return Response(content=xml, media_type="application/xml; charset=utf-8", headers=headers)


@router.api_route("/sitemap.xml", methods=["GET", "HEAD"], include_in_schema=False)
async def sitemap_xml(request: Request) -> Response:
    base_url = get_settings().site_base_url.rstrip("/")
    page_specs = [
        ("home", "weekly", "1.0"),
        ("/tools/", "weekly", "0.9"),
        *[(f"/features/{slug}", "weekly", "0.85") for slug in FEATURE_SLUGS],
        *[(f"/compare/{slug}", "weekly", "0.85") for slug in COMPARE_SLUGS],
        *[(f"/tools/{slug}", "weekly", "0.9") for slug in TOOL_SLUGS],
        ("changelog", "weekly", "0.7"),
        ("support", "monthly", "0.7"),
        ("privacy", "monthly", "0.4"),
        ("terms", "monthly", "0.4"),
    ]
    url_blocks = []
    for page_key, changefreq, priority in page_specs:
        alternates = hreflang_links(base_url, page_key)
        alt_xml = "\n".join(
            f'    <xhtml:link rel="alternate" hreflang="{escape(h_lang)}" href="{escape(h_url)}" />'
            for h_lang, h_url in alternates
        )
        for code, *_ in LANGUAGES:
            loc = canonical_url(base_url, page_key, code)
            url_blocks.append(
                "  <url>\n"
                f"    <loc>{escape(loc)}</loc>\n"
                f"    <changefreq>{changefreq}</changefreq>\n"
                f"    <priority>{priority}</priority>\n"
                f"{alt_xml}\n"
                "  </url>"
            )

    xml = (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9"\n'
        '        xmlns:xhtml="http://www.w3.org/1999/xhtml">\n'
        + "\n".join(url_blocks)
        + "\n</urlset>\n"
    )
    headers = {"Cache-Control": "public, max-age=3600"}
    if request.method == "HEAD":
        return Response(status_code=200, headers={**headers, "Content-Type": "application/xml; charset=utf-8"})
    return Response(content=xml, media_type="application/xml; charset=utf-8", headers=headers)


@router.api_route("/app-ads.txt", methods=["GET", "HEAD"], include_in_schema=False)
async def app_ads_txt():
    if not _APP_ADS_TXT_PATH.exists():
        raise HTTPException(status_code=404, detail="app-ads.txt not found")

    return FileResponse(
        _APP_ADS_TXT_PATH,
        media_type="text/plain",
        headers={"Cache-Control": "public, max-age=900"},
    )


@router.get("/content/{lang}.json", include_in_schema=False)
async def marketing_copy(lang: str):
    """Serve localized landing copy used by the front-end language switcher."""
    normalized = normalize_lang(lang)
    if normalized not in _ALLOWED_LANDING_COPY_LANGS:
        normalized = "en"

    path = _LANDING_CONTENT_DIR / f"{normalized}.json"
    if not path.exists():
        raise HTTPException(status_code=404, detail="copy not found")

    return FileResponse(path, media_type="application/json", headers={"Cache-Control": "public, max-age=900"})


@router.get("/content/{filename}", include_in_schema=False)
async def marketing_content_asset(filename: str):
    """Serve static landing content assets (images only)."""
    if not filename or "/" in filename or "\\" in filename:
        raise HTTPException(status_code=404, detail="asset not found")

    ext = Path(filename).suffix.lower()
    if ext not in _ALLOWED_LANDING_CONTENT_IMAGE_EXTS:
        raise HTTPException(status_code=404, detail="asset not found")

    base = _LANDING_CONTENT_DIR.resolve()
    path = (_LANDING_CONTENT_DIR / filename).resolve()
    if base not in path.parents:
        raise HTTPException(status_code=404, detail="asset not found")
    if not path.exists() or not path.is_file():
        raise HTTPException(status_code=404, detail="asset not found")

    return FileResponse(path, headers={"Cache-Control": "public, max-age=3600"})


@router.get("/design-system.css", include_in_schema=False)
async def marketing_design_system_css():
    if not _LANDING_DESIGN_SYSTEM_PATH.exists():
        raise HTTPException(status_code=404, detail="asset not found")

    return FileResponse(
        _LANDING_DESIGN_SYSTEM_PATH,
        media_type="text/css",
        headers={"Cache-Control": "public, max-age=3600"},
    )


@router.get("/badges/{filename}", include_in_schema=False)
async def marketing_badge_asset(filename: str):
    """Serve curated download badge assets used by the landing page."""
    mapped_name = _DOWNLOAD_BADGE_FILES.get(filename)
    if not mapped_name:
        raise HTTPException(status_code=404, detail="asset not found")

    path = (_SERVER_STATIC_DIR / mapped_name).resolve()
    base = _SERVER_STATIC_DIR.resolve()
    if base not in path.parents:
        raise HTTPException(status_code=404, detail="asset not found")
    if not path.exists() or not path.is_file():
        raise HTTPException(status_code=404, detail="asset not found")

    return FileResponse(path, headers={"Cache-Control": "public, max-age=3600"})


@router.get("/showcase/iphone", include_in_schema=False)
async def iphone_showcase_manifest():
    if not _IPHONE_SCREENSHOT_DIR.exists() or not _IPHONE_SCREENSHOT_DIR.is_dir():
        return JSONResponse({"images": []}, headers={"Cache-Control": "public, max-age=900"})

    images = sorted(
        [
            path.name
            for path in _IPHONE_SCREENSHOT_DIR.iterdir()
            if path.is_file() and path.suffix.lower() in _ALLOWED_IPHONE_SCREENSHOT_IMAGE_EXTS
        ]
    )
    return JSONResponse({"images": images}, headers={"Cache-Control": "public, max-age=900"})


@router.get("/showcase/iphone/{filename}", include_in_schema=False)
async def iphone_showcase_asset(filename: str):
    if not filename or "/" in filename or "\\" in filename:
        raise HTTPException(status_code=404, detail="asset not found")

    ext = Path(filename).suffix.lower()
    if ext not in _ALLOWED_IPHONE_SCREENSHOT_IMAGE_EXTS:
        raise HTTPException(status_code=404, detail="asset not found")

    base = _IPHONE_SCREENSHOT_DIR.resolve()
    path = (_IPHONE_SCREENSHOT_DIR / filename).resolve()
    if base not in path.parents:
        raise HTTPException(status_code=404, detail="asset not found")
    if not path.exists() or not path.is_file():
        raise HTTPException(status_code=404, detail="asset not found")

    return FileResponse(path, headers={"Cache-Control": "public, max-age=86400"})


@lru_cache(maxsize=6)
def _document_copy(name: str) -> dict:
    return json.loads((_LANDING_DIR / "documents" / f"{name}.json").read_text(encoding="utf-8"))


def _document_response(request: Request, page: str, lang: str) -> Response:
    code = normalize_lang(lang)
    settings = get_settings()
    base_url = settings.site_base_url.rstrip("/")
    doc = _document_copy(page)[code]
    meta = LANG_META[code]
    app_href = app_store_url(page, code, settings.app_store_provider_token)

    if request.method == "GET" and page != "privacy":
        record_page_hit(request, request.url.path, code, status_code=200)

    html = _templates.get_template("document.html").render(
        page=page,
        lang=code,
        html_lang=meta["hreflang"],
        og_locale=meta["og_locale"],
        doc=doc,
        nav=_document_copy("navigation")[code],
        canonical=canonical_url(base_url, page, code),
        hreflangs=hreflang_links(base_url, page),
        og_image=f"{base_url}/assets/og-card.png",
        json_ld=build_document_json_ld(base_url, page, code, doc["title"], doc["description"]),
        analytics_tags="" if page == "privacy" else build_analytics_head_tags(settings, request.headers.get("host", "")),
        home_href=localized_path("home", code),
        localized_paths=_localized_doc_paths(code),
        language_switcher=_language_switcher_items(page, code),
        app_store_href=app_href,
        **_footer_context(code, app_href),
    )
    if page == "privacy":
        provider, host = _current_ai_provider_context()
        html = html.replace("__AI_PROVIDER_NAME__", escape(provider)).replace("__AI_PROVIDER_HOST__", escape(host))

    headers = {
        "Content-Language": meta["hreflang"],
        "Cache-Control": _PUBLIC_HTML_CACHE,
        "Vary": "Accept-Encoding",
    }
    if page == "privacy":
        headers.update({"Cache-Control": "no-store", "Referrer-Policy": "no-referrer"})
    if request.method == "HEAD":
        return Response(status_code=200, headers={**headers, "Content-Type": "text/html; charset=utf-8"})
    return HTMLResponse(html, headers=headers)


@router.api_route("/changelog.html", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def landing_changelog_html(request: Request, lang: str = "en"):
    return _document_response(request, "changelog", lang)


@router.api_route("/support.html", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def landing_support_html(request: Request, lang: str = "en"):
    return _document_response(request, "support", lang)


@router.api_route("/terms", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def landing_terms(request: Request, lang: str = "en"):
    return _document_response(request, "terms", lang)


@router.api_route("/terms.html", methods=["GET", "HEAD"], include_in_schema=False)
@router.api_route("/terms-of-use", methods=["GET", "HEAD"], include_in_schema=False)
async def landing_terms_alias(lang: str = "en"):
    return RedirectResponse(url=localized_path("terms", lang), status_code=301)


@router.api_route("/privacy", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def privacy_policy(request: Request, lang: str = "en"):
    return _document_response(request, "privacy", lang)


@router.api_route("/{lang}/changelog.html", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def localized_changelog_html(request: Request, lang: str):
    if lang not in _NON_DEFAULT_LANGS:
        raise HTTPException(status_code=404, detail="Not Found")
    return _document_response(request, "changelog", lang)


@router.api_route("/{lang}/support.html", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def localized_support_html(request: Request, lang: str):
    if lang not in _NON_DEFAULT_LANGS:
        raise HTTPException(status_code=404, detail="Not Found")
    return _document_response(request, "support", lang)


@router.api_route("/{lang}/privacy", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def localized_privacy_policy(request: Request, lang: str):
    if lang not in _NON_DEFAULT_LANGS:
        raise HTTPException(status_code=404, detail="Not Found")
    return _document_response(request, "privacy", lang)


@router.api_route("/{lang}/terms", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def localized_terms(request: Request, lang: str):
    if lang not in _NON_DEFAULT_LANGS:
        raise HTTPException(status_code=404, detail="Not Found")
    return _document_response(request, "terms", lang)


def _related_links_for_seo(lang: str, exclude_path: str) -> list[dict]:
    links: list[dict] = []
    comparison = SEO_NAV_LABELS[lang].get("versus", "vs")
    for slug in FEATURE_SLUGS:
        path = localized_path(f"/features/{slug}", lang)
        if path != exclude_path:
            links.append({"href": path, "label": FEATURE_PAGES[slug][lang]["kicker"]})
    for slug in COMPARE_SLUGS:
        path = localized_path(f"/compare/{slug}", lang)
        if path != exclude_path:
            links.append({"href": path, "label": f"LanRead {comparison} {COMPARE_PAGES[slug][lang]['competitor']}"})
    for slug in TOOL_SLUGS:
        path = localized_path(f"/tools/{slug}", lang)
        if path != exclude_path:
            links.append({"href": path, "label": TOOL_PAGES[slug][lang]["short_name"]})
    return links


def _render_seo_page(request: Request, section: str, slug: str, lang: str) -> Response:
    code = normalize_lang(lang)
    catalog = FEATURE_PAGES if section == "features" else COMPARE_PAGES
    if slug not in catalog:
        raise HTTPException(status_code=404, detail="Page not found")

    settings = get_settings()
    base_url = settings.site_base_url.rstrip("/")
    path_key = f"/{section}/{slug}"
    page_data = catalog[slug][code]
    meta = LANG_META[code]
    app_href = app_store_url(f"{section}_{slug}", code, settings.app_store_provider_token)

    if request.method == "GET":
        record_page_hit(request, request.url.path, code, status_code=200)

    html = _templates.get_template("seo_page.html").render(
        section=section,
        slug=slug,
        lang=code,
        html_lang=meta["hreflang"],
        og_locale=meta["og_locale"],
        page_data=page_data,
        nav=SEO_NAV_LABELS[code],
        canonical=canonical_url(base_url, path_key, code),
        hreflangs=hreflang_links(base_url, path_key),
        og_image=f"{base_url}/assets/og-card.png",
        json_ld=build_seo_article_json_ld(
            base_url,
            path_key,
            code,
            page_data["title"],
            page_data["description"],
            faqs=page_data.get("faqs"),
            is_web_tool=False,
        ),
        analytics_tags=build_analytics_head_tags(settings, request.headers.get("host", "")),
        home_href=localized_path("home", code),
        feature_hub_href=localized_path(f"/features/{FEATURE_SLUGS[0]}", code),
        compare_hub_href=localized_path(f"/compare/{COMPARE_SLUGS[0]}", code),
        tools_hub_href=localized_path("/tools/", code),
        localized_paths=_localized_doc_paths(code),
        language_switcher=_language_switcher_items(path_key, code),
        related_links=_related_links_for_seo(code, localized_path(path_key, code)),
        app_store_href=app_href,
        **_footer_context(code, app_href),
    )
    headers = {
        "Content-Language": meta["hreflang"],
        "Cache-Control": _PUBLIC_HTML_CACHE,
        "Vary": "Accept-Encoding",
    }
    if request.method == "HEAD":
        return Response(status_code=200, headers={**headers, "Content-Type": "text/html; charset=utf-8"})
    return HTMLResponse(html, headers=headers)


def _render_tools_hub(request: Request, lang: str) -> Response:
    code = normalize_lang(lang)
    settings = get_settings()
    base_url = settings.site_base_url.rstrip("/")
    path_key = "/tools/"
    hub = TOOLS_HUB_META[code]
    meta = LANG_META[code]
    app_href = app_store_url("tools_hub", code, settings.app_store_provider_token)

    if request.method == "GET":
        record_page_hit(request, request.url.path, code, status_code=200)

    tool_cards = [
        {
            "href": localized_path(f"/tools/{slug}", code),
            "tag": TOOL_PAGES[slug][code]["card_tag"],
            "name": TOOL_PAGES[slug][code]["short_name"],
            "desc": TOOL_PAGES[slug][code]["short_desc"],
        }
        for slug in TOOL_SLUGS
    ]

    html = _templates.get_template("tools_hub.html").render(
        lang=code,
        html_lang=meta["hreflang"],
        og_locale=meta["og_locale"],
        hub=hub,
        nav=SEO_NAV_LABELS[code],
        tool_cards=tool_cards,
        canonical=canonical_url(base_url, path_key, code),
        hreflangs=hreflang_links(base_url, path_key),
        og_image=f"{base_url}/assets/og-card.png",
        json_ld=build_seo_article_json_ld(
            base_url,
            path_key,
            code,
            hub["title"],
            hub["description"],
            is_web_tool=True,
        ),
        analytics_tags=build_analytics_head_tags(settings, request.headers.get("host", "")),
        home_href=localized_path("home", code),
        feature_hub_href=localized_path(f"/features/{FEATURE_SLUGS[0]}", code),
        compare_hub_href=localized_path(f"/compare/{COMPARE_SLUGS[0]}", code),
        tools_hub_href=localized_path("/tools/", code),
        localized_paths=_localized_doc_paths(code),
        language_switcher=_language_switcher_items(path_key, code),
        related_links=_related_links_for_seo(code, localized_path(path_key, code)),
        app_store_href=app_href,
        **_footer_context(code, app_href),
    )
    headers = {
        "Content-Language": meta["hreflang"],
        "Cache-Control": _PUBLIC_HTML_CACHE,
        "Vary": "Accept-Encoding",
    }
    if request.method == "HEAD":
        return Response(status_code=200, headers={**headers, "Content-Type": "text/html; charset=utf-8"})
    return HTMLResponse(html, headers=headers)


def _render_tool_page(request: Request, slug: str, lang: str) -> Response:
    code = normalize_lang(lang)
    if slug not in TOOL_PAGES:
        raise HTTPException(status_code=404, detail="Tool not found")

    settings = get_settings()
    base_url = settings.site_base_url.rstrip("/")
    path_key = f"/tools/{slug}"
    page_data = TOOL_PAGES[slug][code]
    hub = TOOLS_HUB_META[code]
    meta = LANG_META[code]
    app_href = app_store_url(f"tool_{slug}", code, settings.app_store_provider_token)

    if request.method == "GET":
        record_page_hit(request, request.url.path, code, status_code=200)

    tool_ui = _document_copy("tool-interface")
    html = _templates.get_template("tool_page.html").render(
        slug=slug,
        lang=code,
        html_lang=meta["hreflang"],
        og_locale=meta["og_locale"],
        page_data=page_data,
        ui=tool_ui.get(code, tool_ui["en"]),
        hub=hub,
        nav=SEO_NAV_LABELS[code],
        canonical=canonical_url(base_url, path_key, code),
        hreflangs=hreflang_links(base_url, path_key),
        og_image=f"{base_url}/assets/og-card.png",
        json_ld=build_seo_article_json_ld(
            base_url,
            path_key,
            code,
            page_data["title"],
            page_data["description"],
            faqs=page_data.get("faqs"),
            is_web_tool=True,
        ),
        analytics_tags=build_analytics_head_tags(settings, request.headers.get("host", "")),
        home_href=localized_path("home", code),
        feature_hub_href=localized_path(f"/features/{FEATURE_SLUGS[0]}", code),
        compare_hub_href=localized_path(f"/compare/{COMPARE_SLUGS[0]}", code),
        tools_hub_href=localized_path("/tools/", code),
        localized_paths=_localized_doc_paths(code),
        language_switcher=_language_switcher_items(path_key, code),
        related_links=_related_links_for_seo(code, localized_path(path_key, code)),
        app_store_href=app_href,
        **_footer_context(code, app_href),
    )
    headers = {
        "Content-Language": meta["hreflang"],
        "Cache-Control": _PUBLIC_HTML_CACHE,
        "Vary": "Accept-Encoding",
    }
    if request.method == "HEAD":
        return Response(status_code=200, headers={**headers, "Content-Type": "text/html; charset=utf-8"})
    return HTMLResponse(html, headers=headers)


# Phase 1: Core Feature & Comparison Routes (default English + /{lang}/)
@router.api_route("/features/{slug}", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def feature_page(request: Request, slug: str):
    return _render_seo_page(request, "features", slug, "en")


@router.api_route("/{lang}/features/{slug}", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def localized_feature_page(request: Request, lang: str, slug: str):
    if lang not in _NON_DEFAULT_LANGS:
        raise HTTPException(status_code=404, detail="Not Found")
    return _render_seo_page(request, "features", slug, lang)


@router.api_route("/compare/{slug}", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def compare_page(request: Request, slug: str):
    return _render_seo_page(request, "compare", slug, "en")


@router.api_route("/{lang}/compare/{slug}", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def localized_compare_page(request: Request, lang: str, slug: str):
    if lang not in _NON_DEFAULT_LANGS:
        raise HTTPException(status_code=404, detail="Not Found")
    return _render_seo_page(request, "compare", slug, lang)


# Phase 2: Free Browser-Local EPUB Tools Routes (default English + /{lang}/)
@router.api_route("/tools", methods=["GET", "HEAD"], include_in_schema=False)
async def tools_hub_redirect() -> RedirectResponse:
    return RedirectResponse(url="/tools/", status_code=301)


@router.api_route("/tools/", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def tools_hub(request: Request):
    return _render_tools_hub(request, "en")


@router.api_route("/{lang}/tools", methods=["GET", "HEAD"], include_in_schema=False)
async def localized_tools_hub_redirect(lang: str) -> RedirectResponse:
    if lang not in _NON_DEFAULT_LANGS:
        raise HTTPException(status_code=404, detail="Not Found")
    return RedirectResponse(url=f"/{lang}/tools/", status_code=301)


@router.api_route("/{lang}/tools/", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def localized_tools_hub(request: Request, lang: str):
    if lang not in _NON_DEFAULT_LANGS:
        raise HTTPException(status_code=404, detail="Not Found")
    return _render_tools_hub(request, lang)


@router.api_route("/tools/{slug}", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def tool_page(request: Request, slug: str):
    return _render_tool_page(request, slug, "en")


@router.api_route("/{lang}/tools/{slug}", methods=["GET", "HEAD"], response_class=HTMLResponse, include_in_schema=False)
async def localized_tool_page(request: Request, lang: str, slug: str):
    if lang not in _NON_DEFAULT_LANGS:
        raise HTTPException(status_code=404, detail="Not Found")
    return _render_tool_page(request, slug, lang)
