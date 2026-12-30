import asyncio
import json
import re
import xml.etree.ElementTree as ET
from datetime import datetime, timezone

import pytest
from fastapi.testclient import TestClient

from app.config import get_settings
from app.main import DiscoverRequestLimit, app
from app.seo_analytics import SEOAnalyticsStore, SEOEvent, get_seo_analytics_store


@pytest.fixture(autouse=True)
def _configure_test_env(monkeypatch: pytest.MonkeyPatch, tmp_path):
    provider = tmp_path / "ai-provider.json"
    provider.write_text(json.dumps({
        "name": "Test provider", "endpoint": "https://example.com/v1", "api_key": "fixture",
        "model": "test", "protocol": "compatible", "policy_url": "https://example.com/privacy",
        "notices": {"en": "Test disclosure"},
    }))
    env = {
        "ISLA_AI_PROVIDER_FILE": str(provider),
        "ISLA_API_KEY": "sk-test",
        "ISLA_API_ENDPOINT": "https://example.com/v1",
        "ISLA_AI_MODEL": "gpt-test",
        "ISLA_CLIENT_ID": "ios-test-client",
        "ISLA_CLIENT_SECRET": "ios-test-secret",
        "ISLA_REQUIRE_HTTPS": "false",
        "ISLA_SITE_BASE_URL": "https://lanread.top",
        "ISLA_SEO_ANALYTICS_FILE": str(tmp_path / "seo_events.jsonl"),
        "ISLA_DASHBOARD_USERNAME": "admin",
        "ISLA_DASHBOARD_PASSWORD": "secret",
    }
    for key, value in env.items():
        monkeypatch.setenv(key, value)

    get_settings.cache_clear()
    yield
    get_settings.cache_clear()


def test_app_ads_txt_returns_admob_verification_snippet():
    with TestClient(app) as client:
        response = client.get("/app-ads.txt")

    assert response.status_code == 200
    assert response.headers["content-type"].startswith("text/plain")
    assert response.text.strip() == "google.com, pub-5587239366359667, DIRECT, f08c47fec0942fa0"


def test_robots_txt_and_head_support():
    with TestClient(app) as client:
        get_resp = client.get("/robots.txt")
        head_resp = client.head("/robots.txt")

    assert get_resp.status_code == 200
    assert head_resp.status_code == 200
    assert "Sitemap: https://lanread.top/sitemap.xml" in get_resp.text
    assert "Disallow: /v1/" in get_resp.text
    assert "Disallow: /metrics" in get_resp.text


def test_sitemap_xml_contains_all_localized_canonical_urls():
    with TestClient(app) as client:
        resp = client.get("/sitemap.xml")
        head = client.head("/sitemap.xml")

    assert resp.status_code == 200
    assert head.status_code == 200
    assert "application/xml" in resp.headers["content-type"]

    root = ET.fromstring(resp.text)
    ns = {"sm": "http://www.sitemaps.org/schemas/sitemap/0.9"}
    locs = {elem.text for elem in root.findall("sm:url/sm:loc", ns)}
    assert "https://lanread.top/" in locs
    assert "https://lanread.top/zh/" in locs
    assert "https://lanread.top/ja/" in locs
    assert "https://lanread.top/ko/" in locs
    assert "https://lanread.top/hi/" in locs
    assert "https://lanread.top/zh/privacy" in locs
    assert "https://lanread.top/features/ai-epub-summary" in locs
    assert "https://lanread.top/zh/compare/lanread-vs-readwise-reader" in locs
    assert "https://lanread.top/tools/" in locs
    assert "https://lanread.top/ja/tools/epub-word-count" in locs
    assert "https://lanread.top/hi/tools/epub-word-count" in locs
    assert len(locs) == 108
    assert sum(url.startswith("https://lanread.top/zh-hant/") for url in locs) == 18
    assert sum(url.startswith("https://lanread.top/hi/") for url in locs) == 18
    assert 'hreflang="hi"' in resp.text
    assert 'hreflang="x-default"' in resp.text


@pytest.mark.parametrize(
    ("path", "expected_lang", "expected_snippet", "expected_canonical"),
    [
        ("/", "en", "AI EPUB Reader for iPhone &amp; iPad", "https://lanread.top/"),
        ("/zh/", "zh-Hans", "读得更深", "https://lanread.top/zh/"),
        ("/zh-hant/", "zh-Hant", "讀得更深", "https://lanread.top/zh-hant/"),
        ("/?lang=zh-TW", "zh-Hant", "讀得更深", "https://lanread.top/zh-hant/"),
        ("/?lang=zh_HK", "zh-Hant", "讀得更深", "https://lanread.top/zh-hant/"),
        ("/?lang=zh-Hans-TW", "zh-Hans", "读得更深", "https://lanread.top/zh/"),
        ("/ja/", "ja", "深く読む", "https://lanread.top/ja/"),
        ("/ko/", "ko", "더 깊이 읽고", "https://lanread.top/ko/"),
        ("/hi/", "hi", "गहराई से पढ़ें", "https://lanread.top/hi/"),
        ("/?lang=hi-IN", "hi", "गहराई से पढ़ें", "https://lanread.top/hi/"),
    ],
)
def test_ssr_multilingual_homepages_include_seo_tags_and_schema(
    path, expected_lang, expected_snippet, expected_canonical
):
    with TestClient(app) as client:
        response = client.get(path)
        head = client.head(path)

    assert response.status_code == 200
    assert head.status_code == 200
    assert response.headers["Content-Language"] == expected_lang
    assert response.headers["Cache-Control"].startswith("public,")
    assert f'<link rel="canonical" href="{expected_canonical}" />' in response.text
    assert 'hreflang="x-default"' in response.text
    assert 'property="og:image" content="https://lanread.top/assets/og-card.png"' in response.text
    assert '"@type": "SoftwareApplication"' in response.text
    assert '"@type": "FAQPage"' in response.text
    assert "ct=seo_home_" in response.text
    assert expected_snippet in response.text


@pytest.mark.parametrize(("home", "interface"), [
    ("/", "en"), ("/zh/", "zh-Hans"), ("/zh-hant/", "zh-Hant"), ("/ja/", "ja"), ("/ko/", "ko"), ("/hi/", "hi"),
])
def test_official_site_and_booklists_link_to_each_other_in_the_current_language(home, interface):
    with TestClient(app) as client:
        discover = f"/discover/?ui={interface}"
        for path in (home, home + "tools/", home + "privacy"):
            footer = client.get(path).text.split('<footer class="site-footer">', 1)[1].split("</footer>", 1)[0]
            assert f'href="{discover}"' in footer

        response = client.get(discover)
        assert f'class="btn ghost booklists-cta" href="{discover}"' in client.get(home).text
        assert response.status_code == 200
        assert response.headers["Content-Language"] == interface
        assert f'href="{home}" data-lanread-path="/"' in response.text
        assert f'href="{home}tools/" data-lanread-path="/tools/"' in response.text
        assert f'href="?ui={interface}&amp;view=about"' in response.text
        assert client.get("/discover/site-footer.css?v=3").headers["content-type"].startswith("text/css")


@pytest.mark.parametrize(("home", "interface", "expect_note"), [
    ("/", "en", False),
    ("/zh/", "zh-Hans", True),
    ("/ja/", "ja", False),
    ("/ko/", "ko", False),
    ("/hi/", "hi", False),
])
def test_china_app_store_availability_note_only_renders_in_chinese(home, interface, expect_note):
    note = "iOS / iPadOS 版暂未在中国大陆 App Store 上架"
    with TestClient(app) as client:
        for path in (home, home + "tools/", f"/discover/?ui={interface}"):
            html = client.get(path).text
            footer = html.split('<footer class="site-footer">', 1)[1].split("</footer>", 1)[0]
            if expect_note:
                assert f'<p class="site-footer__note" data-copy="footerRegionNote">{note}</p>' in footer
            else:
                assert note not in html
                assert '<p class="site-footer__note" data-copy="footerRegionNote"></p>' in footer
        home_html = client.get(home).text
        if expect_note:
            assert '<p class="cta-region-note rv">暂未在中国大陆 App Store 上架</p>' in home_html
        else:
            assert 'class="cta-region-note' not in home_html
            assert "暂未在中国大陆 App Store 上架" not in home_html


@pytest.mark.parametrize("lang", ["zh", "zh-hant", "ja", "ko", "hi"])
def test_non_trailing_slash_language_home_redirects_301(lang):
    with TestClient(app) as client:
        resp = client.get(f"/{lang}", follow_redirects=False)

    assert resp.status_code == 301
    assert resp.headers["location"] == f"/{lang}/"


@pytest.mark.parametrize(
    ("lang", "expected_header"),
    [("en", "en"), ("zh", "zh-Hans"), ("zh-hant", "zh-Hant"), ("ja", "ja"), ("ko", "ko"), ("hi", "hi")],
)
@pytest.mark.parametrize("path", ["/changelog.html", "/support.html", "/privacy", "/terms"])
def test_information_pages_render_localized_sections_and_seo_meta(path, lang, expected_header):
    localized_url = path if lang == "en" else f"/{lang}{path}"
    with TestClient(app) as client:
        response = client.get(localized_url)
        legacy = client.get(path, params={"lang": lang})

    assert response.status_code == 200
    assert legacy.status_code == 200
    assert response.headers["Content-Language"] == expected_header
    assert f'href="{localized_url}" aria-current="page"' in response.text
    assert f'<link rel="canonical" href="https://lanread.top{localized_url}" />' in response.text
    assert f'<link rel="canonical" href="https://lanread.top{localized_url}" />' in legacy.text
    assert "location.replace" not in response.text
    assert '"@type": "BreadcrumbList"' in response.text
    assert "<li>" in response.text
    if lang == "hi":
        assert re.search(r"<h1[^>]*>[^<]*[\u0900-\u097f]", response.text)
    if path == "/privacy":
        assert "example.com" in response.text
        assert "__AI_PROVIDER_" not in response.text


@pytest.mark.parametrize("alias", ["/terms-of-use", "/terms.html"])
def test_terms_aliases_redirect_301_to_canonical_localized_policy(alias):
    with TestClient(app) as client:
        redirect = client.get(alias, params={"lang": "zh"}, follow_redirects=False)
        followed = client.get(alias, params={"lang": "zh"})
        terms = client.get("/zh/terms")

    assert redirect.status_code == 301
    assert redirect.headers["location"] == "/zh/terms"
    assert followed.status_code == 200
    assert followed.text == terms.text


def test_seo_first_party_analytics_tracks_organic_bots_and_cta_clicks():
    with TestClient(app) as client:
        # 1. Google organic human visit
        r1 = client.get(
            "/zh/",
            headers={
                "User-Agent": "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X)",
                "Referer": "https://www.google.com/",
            },
        )
        assert r1.status_code == 200

        # 2. Googlebot crawl
        r2 = client.get(
            "/",
            headers={"User-Agent": "Mozilla/5.0 (compatible; Googlebot/2.1; +http://www.google.com/bot.html)"},
        )
        assert r2.status_code == 200

        # 3. App Store CTA click beacon
        r3 = client.post(
            "/v1/seo/event",
            json={
                "event_type": "cta_click",
                "path": "/zh/",
                "lang": "zh-Hans",
                "cta_target": "appstore",
                "cta_label": "home_hero",
                "referrer": "https://www.google.com/",
            },
        )
        assert r3.status_code == 202

        # 4. Login to dashboard and inspect summary + HTML view
        login = client.post("/admin/metrics/login", json={"username": "admin", "password": "secret"})
        assert login.status_code == 200

        summary = client.get("/v1/seo/summary", params={"days": 30})
        assert summary.status_code == 200
        data = summary.json()
        assert data["totals"]["pageviews"] == 1
        assert data["totals"]["google_organic_visits"] == 1
        assert data["totals"]["bot_crawls"] == 1
        assert data["totals"]["appstore_clicks"] == 1
        assert data["by_bot"]["Googlebot"] == 1
        assert data["by_lang"]["zh"] == 1

        dash = client.get("/metrics/seo")
        assert dash.status_code == 200
        assert "LanRead SEO Baseline" in dash.text
        assert dash.headers["X-Robots-Tag"] == "noindex, nofollow"


def test_seo_dashboard_localizes_authenticated_report_without_changing_days_or_page_names():
    with TestClient(app) as client:
        path = "/metrics/seo?lang=zh-TW&days=7"
        assert client.get(path).status_code == 401
        login = client.post("/admin/metrics/login", json={"username": "admin", "password": "secret"})
        assert login.status_code == 200
        assert "尚無資料" in client.get(path).text

        store = get_seo_analytics_store(get_settings().seo_analytics_file)
        store.record(
            SEOEvent(
                timestamp=datetime.now(timezone.utc).isoformat(),
                event_type="pageview",
                path="/discover/author/林 & 李 <編者>",
                lang="zh-hant",
                source_channel="google_organic",
            )
        )
        report = client.get(path)
        english = client.get("/metrics/seo?days=7")

    assert report.status_code == 200
    assert report.headers["Content-Language"] == "zh-Hant"
    assert report.headers["Cache-Control"] == "no-store"
    assert report.headers["X-Robots-Tag"] == "noindex, nofollow"
    assert '<html lang="zh-Hant">' in report.text
    assert 'href="?lang=en&amp;days=7"' in report.text
    assert "瀾閱 SEO 統計（過去 7 天）" in report.text
    assert "<small>網頁瀏覽次數</small><strong>1</strong>" in report.text
    assert "<td>瀾閱書單</td>" in report.text
    assert "<td>Google 自然搜尋</td>" in report.text
    assert "<td>繁體中文</td>" in report.text
    assert "<td>/discover/author/林 &amp; 李 &lt;編者&gt;</td>" in report.text
    assert english.headers["Content-Language"] == "en"
    assert "LanRead SEO Baseline (7d)" in english.text
    assert 'href="?lang=zh-hant&amp;days=7"' in english.text
    assert "<td>google_organic</td>" in english.text


@pytest.mark.parametrize("lang", ["en", "zh", "zh-hant", "ja", "ko", "hi"])
@pytest.mark.parametrize(
    "slug",
    ["ai-epub-summary", "notion-sync", "inline-ai-translation", "local-first-privacy"],
)
def test_phase1_feature_pages_render_multilingual_ssr_and_schema(lang, slug):
    path = f"/features/{slug}" if lang == "en" else f"/{lang}/features/{slug}"
    with TestClient(app) as client:
        resp = client.get(path)
        head = client.head(path)

    assert resp.status_code == 200
    assert head.status_code == 200
    assert f'<link rel="canonical" href="https://lanread.top{path}" />' in resp.text
    assert 'hreflang="x-default"' in resp.text
    assert '"@type": "FAQPage"' in resp.text
    assert '"@type": "BreadcrumbList"' in resp.text
    assert f"ct=seo_features_{slug}_{lang}" in resp.text


@pytest.mark.parametrize("lang", ["en", "zh", "zh-hant", "ja", "ko", "hi"])
@pytest.mark.parametrize(
    "slug",
    [
        "lanread-vs-readwise-reader",
        "lanread-vs-apple-books",
        "lanread-vs-bookfusion",
        "lanread-vs-kindle",
    ],
)
def test_phase1_compare_pages_render_comparison_table_and_schema(lang, slug):
    path = f"/compare/{slug}" if lang == "en" else f"/{lang}/compare/{slug}"
    with TestClient(app) as client:
        resp = client.get(path)

    assert resp.status_code == 200
    assert '<table class="compare-table">' in resp.text
    assert f'<link rel="canonical" href="https://lanread.top{path}" />' in resp.text
    assert '"@type": "FAQPage"' in resp.text


@pytest.mark.parametrize("lang", ["en", "zh", "zh-hant", "ja", "ko", "hi"])
def test_phase2_tools_hub_and_individual_tools_render_locally(lang):
    hub_path = "/tools/" if lang == "en" else f"/{lang}/tools/"
    redirect_src = "/tools" if lang == "en" else f"/{lang}/tools"
    with TestClient(app) as client:
        redir = client.get(redirect_src, follow_redirects=False)
        hub = client.get(hub_path)

    assert redir.status_code == 301
    assert redir.headers["location"] == hub_path
    assert hub.status_code == 200
    assert '"@type": "WebApplication"' in hub.text

    for slug in ["epub-word-count", "epub-metadata-viewer", "epub-to-markdown", "quote-card-generator"]:
        tool_path = f"/tools/{slug}" if lang == "en" else f"/{lang}/tools/{slug}"
        with TestClient(app) as client:
            resp = client.get(tool_path)
            head = client.head(tool_path)
        assert resp.status_code == 200
        assert head.status_code == 200
        assert f'<link rel="canonical" href="https://lanread.top{tool_path}" />' in resp.text
        assert "/assets/epub-local.js" in resp.text
        assert '"@type": "WebApplication"' in resp.text
        assert '"@type": "FAQPage"' in resp.text
        if lang == "hi":
            assert resp.headers["Content-Language"] == "hi"
            assert "built-in method" not in resp.text


@pytest.mark.parametrize(
    ("path", "heading"),
    [("/admin/metrics", "उपयोग और सेवा की स्थिति"), ("/admin/update-policy", "ऐप अपडेट नीति")],
)
def test_admin_pages_offer_hindi_without_changing_authentication(path, heading):
    with TestClient(app) as client:
        hindi = client.get(path, params={"lang": "hi"})
        english = client.get(path)
        protected_api = client.get("/admin/metrics/me")

    assert hindi.headers["Content-Language"] == "hi"
    assert '<html lang="hi">' in hindi.text
    assert f"<h1>{heading}</h1>" in hindi.text
    assert english.headers["Content-Language"] == "en"
    assert protected_api.status_code == 401


def test_unified_sitemap_index_and_discover_tiered_sitemaps():
    with TestClient(app) as client:
        robots = client.get("/robots.txt")
        assert "Sitemap: https://lanread.top/sitemap-index.xml" in robots.text
        assert "Sitemap: https://lanread.top/discover/sitemap.xml" in robots.text
        assert "Disallow: /discover/api/" in robots.text

        sm_index = client.get("/sitemap-index.xml")
        assert sm_index.status_code == 200
        assert client.head("/sitemap-index.xml").status_code == 200
        ns = {"sm": "http://www.sitemaps.org/schemas/sitemap/0.9"}
        root = ET.fromstring(sm_index.text)
        children = {el.text for el in root.findall("sm:sitemap/sm:loc", ns)}
        assert children == {
            "https://lanread.top/sitemap.xml",
            "https://lanread.top/discover/sitemap-guides.xml",
            "https://lanread.top/discover/sitemap-guides-2.xml",
            "https://lanread.top/discover/sitemap-hubs.xml",
            "https://lanread.top/discover/sitemap-books.xml",
        }

        guides_sm = client.get("/discover/sitemap-guides.xml")
        assert guides_sm.status_code == 200
        guide_locs = [el.text for el in ET.fromstring(guides_sm.text).findall("sm:url/sm:loc", ns)]
        assert any("book=OL3267304W" in loc and "read=1" in loc for loc in guide_locs)
        assert any("ui=en" in loc and "book=OL3267304W" in loc for loc in guide_locs)

        assert any("ui=zh-Hant" in loc and "read=1" in loc for loc in guide_locs)
        other_sm = client.get("/discover/sitemap-guides-2.xml")
        other_locs = [el.text for el in ET.fromstring(other_sm.text).findall("sm:url/sm:loc", ns)]
        assert any("ui=hi" in loc and "read=1" in loc for loc in other_locs)
        assert max(len(guide_locs), len(other_locs)) <= 50_000
        assert set(guide_locs).isdisjoint(other_locs)

        hubs_sm = client.get("/discover/sitemap-hubs.xml")
        assert hubs_sm.status_code == 200
        hub_locs = [el.text for el in ET.fromstring(hubs_sm.text).findall("sm:url/sm:loc", ns)]
        assert any("topic=programming" in loc for loc in hub_locs)

        books_sm = client.get("/discover/sitemap-books.xml")
        assert books_sm.status_code == 200
        book_locs = [el.text for el in ET.fromstring(books_sm.text).findall("sm:url/sm:loc", ns)]
        assert 100 <= len(book_locs) <= 6000


def test_discover_book_and_listing_pages_render_full_ssr_seo_signals_and_tiered_robots():
    with TestClient(app) as client:
        book_resp = client.get("/discover/?ui=en&book=OL3267304W")
        assert book_resp.status_code == 200
        assert book_resp.headers["Cache-Control"].startswith("public, max-age=3600")
        assert '<link rel="canonical" href="https://lanread.top/discover/?ui=en&amp;book=OL3267304W">' in book_resp.text
        assert '<link rel="alternate" hreflang="x-default" href="https://lanread.top/discover/?ui=en&amp;book=OL3267304W">' in book_resp.text
        assert '<link rel="alternate" hreflang="zh-Hans" href="https://lanread.top/discover/?ui=zh-Hans&amp;book=OL3267304W">' in book_resp.text
        assert '<meta name="robots" content="index, follow, max-image-preview:large">' in book_resp.text
        assert "Summary, Chapter Guide" in book_resp.text
        assert "Find books recommended by Hacker News readers." not in book_resp.text
        assert 'class="hn-excerpts"' in book_resp.text
        assert 'class="related-books"' in book_resp.text
        assert 'class="guide-keypoints"' in book_resp.text
        assert 'class="seo-app-cta"' in book_resp.text
        assert '"@type": "Book"' in book_resp.text
        assert '"@type": "FAQPage"' in book_resp.text
        assert '"@type": "BreadcrumbList"' in book_resp.text

        # Listing & topic pages must render SSR books instead of blank loading shell
        home_resp = client.get("/discover/?ui=en")
        assert home_resp.status_code == 200
        assert '<div class="listing-start"><p role="status" class="loading"' in home_resp.text
        assert 'class="listing-start"' not in book_resp.text
        assert 'class="ssr-guides"' in home_resp.text
        assert 'class="ssr-book-list"' in home_resp.text
        assert 'class="ssr-topics"' in home_resp.text
        assert '"@type": "CollectionPage"' in home_resp.text

        topic_resp = client.get("/discover/?ui=en&topic=programming")
        assert topic_resp.status_code == 200
        assert '<link rel="canonical" href="https://lanread.top/discover/?ui=en&amp;topic=programming">' in topic_resp.text
        assert 'class="ssr-book-list"' in topic_resp.text

        # Search and personal shelf pages must be noindex, follow
        search_resp = client.get("/discover/?ui=en&q=python")
        assert '<meta name="robots" content="noindex, follow">' in search_resp.text
        shelf_resp = client.get("/discover/?ui=en&view=shelf")
        assert '<meta name="robots" content="noindex, follow">' in shelf_resp.text


def test_discover_pages_are_tracked_in_first_party_seo_analytics():
    with TestClient(app) as client:
        r_human = client.get(
            "/discover/?ui=en&book=OL3267304W",
            headers={
                "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0)",
                "Referer": "https://www.google.com/",
            },
        )
        assert r_human.status_code == 200

        r_bot = client.get(
            "/discover/?ui=zh-Hans&topic=programming",
            headers={"User-Agent": "Mozilla/5.0 (compatible; Googlebot/2.1; +http://www.google.com/bot.html)"},
        )
        assert r_bot.status_code == 200

        login = client.post("/admin/metrics/login", json={"username": "admin", "password": "secret"})
        assert login.status_code == 200

        summary = client.get("/v1/seo/summary", params={"days": 30})
        assert summary.status_code == 200
        data = summary.json()
        assert data["totals"]["google_organic_visits"] >= 1
        assert data["totals"]["bot_crawls"] >= 1
        assert data["by_section"]["discover"] >= 1
        assert "/discover/book/OL3267304W" in data["top_pages"]
        assert data["by_bot"]["Googlebot"] >= 1


def test_discover_overload_spares_home_and_native_api(monkeypatch):
    # Give the simulated clock its own rate window, isolated from other tests.
    monkeypatch.setattr(app, "middleware_stack", None)
    now = 100.0
    monkeypatch.setattr("app.main.monotonic", lambda: now)
    with TestClient(app) as client:
        for _ in range(12):
            assert client.get("/discover/?ui=en").status_code == 200
        busy = client.get("/discover/?ui=ja")
        assert busy.status_code == 503
        assert busy.headers["retry-after"] == "5"
        assert busy.headers["cache-control"] == "no-store"
        assert client.get("/").status_code == 200
        assert client.get("/discover/api/v1/books?limit=1").status_code == 200
        now += 1
        assert client.get("/discover/?ui=en").status_code == 200


def test_search_and_sitemaps_have_separate_limits(monkeypatch):
    monkeypatch.setattr(app, "middleware_stack", None)
    monkeypatch.setattr("app.main.monotonic", lambda: 100.0)
    with TestClient(app) as client:
        for _ in range(6):
            assert client.head("/discover/sitemap-books.xml").status_code == 200
        assert client.get("/discover/sitemap-guides.xml").status_code == 503
        for _ in range(12):
            assert client.get("/discover/api/v1/books?q=python&limit=1").status_code == 200
        assert client.get("/discover/api/v1/books?ready=true").status_code == 503
        assert client.get("/discover/api/v1/books?limit=1").status_code == 200
        assert client.get("/discover/").status_code == 200
        assert client.get("/health").status_code == 200


def test_cancelled_render_releases_capacity():
    async def exercise():
        started = asyncio.Event()
        finish = asyncio.Event()
        statuses = []

        async def render(scope, receive, send):
            started.set()
            await finish.wait()
            await send({"type": "http.response.start", "status": 200})

        async def send(message):
            if message["type"] == "http.response.start":
                statuses.append(message["status"])

        limited = DiscoverRequestLimit(render)
        scope = {"type": "http", "method": "GET", "path": "/discover/"}
        tasks = []
        for _ in range(4):
            started.clear()
            tasks.append(asyncio.create_task(limited(scope, None, send)))
            await asyncio.wait_for(started.wait(), timeout=2)
        await limited(scope, None, send)
        assert statuses == [503]
        tasks[0].cancel()
        with pytest.raises(asyncio.CancelledError):
            await tasks[0]
        finish.set()
        await limited(scope, None, send)
        await asyncio.gather(*tasks[1:])
        assert statuses == [503, 200, 200, 200, 200]

    asyncio.run(exercise())


def test_analytics_loads_latest_valid_events_across_binary_blocks(tmp_path):
    log = tmp_path / "events.jsonl"
    first = {"path": "书" * 50000}
    last = {"path": "/latest"}
    log.write_bytes(
        b'{"path":"/old"}\n' + json.dumps(first, ensure_ascii=False).encode()
        + b'\n\xff\n[]\n\n' + json.dumps(last).encode() + b'\n{"partial"'
    )
    store = SEOAnalyticsStore(log, max_events=2)
    assert list(store._events) == [first, last]
