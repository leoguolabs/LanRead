import asyncio
import json
from pathlib import Path

import httpx
import pytest
from fastapi.testclient import TestClient

from app.a7s_collector import (
    A7sBatchCollector,
    A7sCrawlerMiddleware,
    build_a7s_server_event,
    extract_trusted_single_ip,
)
from app.config import get_settings
from app.main import app


@pytest.fixture(autouse=True)
def _base_env(monkeypatch: pytest.MonkeyPatch, tmp_path: Path):
    # Keep the Discover request window local to this test.
    monkeypatch.setattr(app, "middleware_stack", None)
    env = {
        "ISLA_API_KEY": "sk-test",
        "ISLA_API_ENDPOINT": "https://example.com/v1",
        "ISLA_AI_MODEL": "gpt-test",
        "ISLA_CLIENT_ID": "ios-test-client",
        "ISLA_CLIENT_SECRET": "ios-test-secret",
        "ISLA_REQUIRE_HTTPS": "false",
        "ISLA_SITE_BASE_URL": "https://isla-reader.top",
        "ISLA_SEO_ANALYTICS_FILE": str(tmp_path / "seo_events.jsonl"),
        "ISLA_DASHBOARD_USERNAME": "admin",
        "ISLA_DASHBOARD_PASSWORD": "secret",
    }
    for k, v in env.items():
        monkeypatch.setenv(k, v)
    for opt in (
        "ISLA_A7S_SITE_DOMAIN",
        "ISLA_A7S_SITE_KEY",
        "A7S_SITE_KEY",
        "ISLA_A7S_SECRET_KEY",
        "A7S_SECRET_KEY",
        "ISLA_A7S_COOKIELESS",
        "ISLA_A7S_URL_PRIVACY",
        "ISLA_A7S_DATA_API",
        "ISLA_A7S_TRUSTED_IP_HEADER",
        "A7S_TRUSTED_IP_HEADER",
    ):
        monkeypatch.delenv(opt, raising=False)
    get_settings.cache_clear()
    yield
    get_settings.cache_clear()


def test_a7s_head_tags_disabled_by_default():
    with TestClient(app) as client:
        for path in ("/", "/zh/", "/discover/?ui=en"):
            resp = client.get(path)
            assert resp.status_code == 200
            assert "window.a7s=" not in resp.text
            assert "a7s-privacy.js" not in resp.text


def test_a7s_head_tags_injected_once_across_site_and_discover_without_leaking_secret(
    monkeypatch: pytest.MonkeyPatch,
):
    monkeypatch.setenv("ISLA_A7S_SITE_KEY", "s_lanread_pub_123")
    monkeypatch.setenv("ISLA_A7S_SECRET_KEY", "a7s_sk_super_secret_do_not_leak")
    monkeypatch.setenv("ISLA_A7S_COOKIELESS", "true")
    monkeypatch.setenv("ISLA_A7S_URL_PRIVACY", "strict")
    monkeypatch.setenv("ISLA_A7S_DATA_API", "https://isla-reader.top/a7s-proxy/event")
    get_settings.cache_clear()

    with TestClient(app) as client:
        for path in (
            "/",
            "/zh/",
            "/features/ai-epub-summary",
            "/compare/lanread-vs-readwise-reader",
            "/tools/",
            "/tools/epub-word-count",
            "/discover/?ui=en",
            "/discover/?ui=en&book=OL3267304W",
        ):
            resp = client.get(path)
            assert resp.status_code == 200, path
            assert resp.text.count("window.a7s=window.a7s||function()") == 1, path
            assert resp.text.count('data-site="s_lanread_pub_123"') == 1, path
            assert 'data-url-privacy="strict"' in resp.text
            assert "data-cookieless" in resp.text
            assert "data-outbound-links" in resp.text
            assert "data-scroll-depth" in resp.text
            assert 'data-api="https://isla-reader.top/a7s-proxy/event"' in resp.text
            assert 'referrerpolicy="no-referrer"' in resp.text
            assert 'src="https://a7s.ai/js/a7s-privacy.js"' in resp.text
            assert "a7s_sk_super_secret_do_not_leak" not in resp.text

        for prefix in ("", "/zh", "/zh-hant", "/ja", "/ko", "/hi"):
            privacy = client.get(f"{prefix}/privacy")
            assert privacy.status_code == 200
            assert "a7s.ai/" not in privacy.text and "seo-beacon.js" not in privacy.text
            assert privacy.headers["referrer-policy"] == "no-referrer"
            assert privacy.headers["cache-control"] == "no-store"


def test_extract_trusted_single_ip_rejects_spoofed_or_multi_value_headers():
    assert extract_trusted_single_ip({"x-forwarded-for": "1.2.3.4"}, None) == ""
    assert extract_trusted_single_ip({"x-real-ip": "1.2.3.4, 5.6.7.8"}, None) == ""
    assert extract_trusted_single_ip({"x-real-ip": "not-an-ip"}, None) == ""
    assert extract_trusted_single_ip({"cf-connecting-ip": "20.171.207.1"}, None) == "20.171.207.1"
    assert (
        extract_trusted_single_ip(
            {"x-trusted-client-ip": "2001:db8::1", "x-real-ip": "1.1.1.1"},
            "X-Trusted-Client-IP",
        )
        == "2001:db8::1"
    )
    # When explicit trusted header is configured, never fall back to other headers
    assert (
        extract_trusted_single_ip(
            {"x-real-ip": "1.1.1.1"},
            "X-Trusted-Client-IP",
        )
        == ""
    )


def test_build_a7s_server_event_filtering_and_sanitization(monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setenv("ISLA_A7S_SECRET_KEY", "a7s_sk_test")
    monkeypatch.setenv("ISLA_A7S_TRUSTED_IP_HEADER", "X-Trusted-Client-IP")
    get_settings.cache_clear()
    settings = get_settings()

    # 1. AI crawler on /discover/ is captured with clean origin+path and origin-only referer
    ev = build_a7s_server_event(
        method="GET",
        path="/discover/",
        headers={
            "user-agent": "Mozilla/5.0 (compatible; GPTBot/1.2; +https://openai.com/gptbot)",
            "x-trusted-client-ip": "20.171.207.1",
            "referer": "https://chatgpt.com/c/private-thread-id?foo=bar",
        },
        status_code=200,
        settings=settings,
        timestamp=1797840000,
    )
    assert ev == {
        "t": 1797840000,
        "u": "https://isla-reader.top/discover/",
        "ua": "Mozilla/5.0 (compatible; GPTBot/1.2; +https://openai.com/gptbot)",
        "ip": "20.171.207.1",
        "r": "https://chatgpt.com",
        "st": 200,
    }

    # 2. robots.txt, sitemap-index.xml, llms.txt are NOT skipped
    for keep_path in ("/robots.txt", "/sitemap-index.xml", "/llms.txt", "/discover/feed.en.xml"):
        kept = build_a7s_server_event(
            method="HEAD",
            path=keep_path,
            headers={
                "user-agent": "ClaudeBot/1.0",
                "x-trusted-client-ip": "20.171.207.2",
            },
            status_code=200,
            settings=settings,
        )
        assert kept is not None and kept["u"] == f"https://isla-reader.top{keep_path}"

    # 3. Signature-Agent passes even with a normal browser UA
    sa_ev = build_a7s_server_event(
        method="GET",
        path="/zh/",
        headers={
            "user-agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0) AppleWebKit/605.1.15",
            "signature-agent": 'sig1="https://agent.example.com"\n',
            "x-trusted-client-ip": "20.171.207.3",
        },
        status_code=200,
        settings=settings,
    )
    assert sa_ev is not None
    assert sa_ev["sa"] == 'sig1="https://agent.example.com"'

    # 4. Normal human browser without Signature-Agent is skipped
    assert (
        build_a7s_server_event(
            method="GET",
            path="/",
            headers={
                "user-agent": "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) Safari/604.1",
                "x-trusted-client-ip": "20.171.207.4",
            },
            status_code=200,
            settings=settings,
        )
        is None
    )

    # 5. Assets, internal APIs, scanner probes, and non-GET/HEAD methods are skipped
    for skip_path in (
        "/assets/seo-beacon.js",
        "/discover/shelf.css",
        "/discover/icon.png",
        "/privacy", "/zh/privacy", "/v2/ios/ai", "/v2/ios/metrics", "/notion/callback",
        "/discover/data/catalog.json",
        "/v1/keys/ai",
        "/admin/metrics",
        "/health",
        "/discover/api/v1/books",
        "/.env",
        "/wp-login.php",
    ):
        assert (
            build_a7s_server_event(
                method="GET",
                path=skip_path,
                headers={"user-agent": "GPTBot/1.2", "x-trusted-client-ip": "20.171.207.5"},
                status_code=200,
                settings=settings,
            )
            is None
        ), skip_path

    assert (
        build_a7s_server_event(
            method="POST",
            path="/",
            headers={"user-agent": "GPTBot/1.2", "x-trusted-client-ip": "20.171.207.5"},
            status_code=200,
            settings=settings,
        )
        is None
    )


def test_a7s_batch_collector_and_middleware_posts_expected_payload(monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setenv("ISLA_A7S_SECRET_KEY", "a7s_sk_batch_secret")
    monkeypatch.setenv("ISLA_A7S_TRUSTED_IP_HEADER", "X-Trusted-Client-IP")
    get_settings.cache_clear()

    received = []

    def handler(request: httpx.Request) -> httpx.Response:
        received.append(
            {
                "url": str(request.url),
                "auth": request.headers.get("authorization"),
                "body": json.loads(request.content.decode("utf-8")),
            }
        )
        return httpx.Response(202, json={"accepted": 1, "dropped": 0})

    async def exercise():
        batch = A7sBatchCollector(
            flush_interval=60.0,
            flush_threshold=100,
            transport=httpx.MockTransport(handler),
        )

        async def downstream(scope, receive, send):
            await send({"type": "http.response.start", "status": 200, "headers": []})
            await send({"type": "http.response.body", "body": b"ok"})

        mw = A7sCrawlerMiddleware(downstream, batch_collector=batch)
        scope = {
            "type": "http",
            "method": "GET",
            "path": "/llms.txt",
            "headers": [
                (b"user-agent", b"PerplexityBot/1.0"),
                (b"x-trusted-client-ip", b"198.51.100.42"),
            ],
        }

        async def noop_receive():
            return {"type": "http.request", "body": b""}

        async def noop_send(msg):
            return None

        await mw(scope, noop_receive, noop_send)
        sent = await batch.flush_once()
        assert sent == 1

    asyncio.run(exercise())
    assert len(received) == 1
    assert received[0]["url"] == "https://a7s.ai/api/collect"
    assert received[0]["auth"] == "Bearer a7s_sk_batch_secret"
    events = received[0]["body"]["events"]
    assert len(events) == 1
    assert events[0]["u"] == "https://isla-reader.top/llms.txt"
    assert events[0]["ua"] == "PerplexityBot/1.0"
    assert events[0]["ip"] == "198.51.100.42"
    assert events[0]["st"] == 200


def test_llms_txt_and_upgraded_first_party_ai_analytics(monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setenv("ISLA_A7S_SITE_KEY", "s_pub_check")
    monkeypatch.setenv("ISLA_A7S_SECRET_KEY", "a7s_sk_check")
    get_settings.cache_clear()

    with TestClient(app) as client:
        llms_get = client.get("/llms.txt")
        llms_head = client.head("/llms.txt")
        assert llms_get.status_code == 200
        assert llms_head.status_code == 200
        assert llms_get.headers["content-type"].startswith("text/plain")
        assert "# LanRead" in llms_get.text
        assert "https://isla-reader.top/discover/?ui=en" in llms_get.text
        assert "https://isla-reader.top/sitemap-index.xml" in llms_get.text
        assert "https://isla-reader.top/tools/" in llms_get.text

        # AI search referral visit (ChatGPT)
        r_ai_ref = client.get(
            "/discover/?ui=en&book=OL3267304W",
            headers={
                "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0)",
                "Referer": "https://chatgpt.com/",
            },
        )
        assert r_ai_ref.status_code == 200

        # New AI crawler visit (ChatGPT-User)
        r_ai_bot = client.get(
            "/zh/",
            headers={"User-Agent": "Mozilla/5.0 AppleWebKit/537.36 (compatible; ChatGPT-User/1.0)"},
        )
        assert r_ai_bot.status_code == 200

        login = client.post("/admin/metrics/login", json={"username": "admin", "password": "secret"})
        assert login.status_code == 200
        summary = client.get("/v1/seo/summary", params={"days": 30}).json()
        assert summary["totals"]["ai_search_visits"] == 1
        assert summary["by_channel"]["ai_search"] == 1
        assert summary["by_bot"]["ChatGPT-User"] == 1
        assert summary["configuration"]["a7s_configured"] is True
        assert summary["configuration"]["a7s_server_side_configured"] is True


def test_client_scripts_wire_a7s_events_and_cache_versions_match():
    static_root = Path(__file__).resolve().parents[1] / "app" / "static"
    beacon = (static_root / "landing/assets/seo-beacon.js").read_text(encoding="utf-8")
    epub_local = (static_root / "landing/assets/epub-local.js").read_text(encoding="utf-8")
    shelf_js = (static_root / "discover/shelf.js").read_text(encoding="utf-8")
    discover_html = (static_root / "discover/index.html").read_text(encoding="utf-8")
    discover_sw = (static_root / "discover/sw.js").read_text(encoding="utf-8")

    assert 'window.a7s("appstore_click"' in beacon
    assert 'window.a7s("cta_click"' in beacon
    assert 'window.a7s("tool_complete"' in epub_local
    assert 'window.a7s("appstore_click"' in shelf_js
    assert "window.a7s(target, props)" in shelf_js
    shelf_script = "./shelf.js?v=33"
    assert f'src="{shelf_script}"' in discover_html
    assert f'"{shelf_script}"' in discover_sw


def test_a7s_isolates_domains_on_shared_server(monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setenv("ISLA_A7S_SITE_DOMAIN", "lanread.top")
    monkeypatch.setenv("ISLA_A7S_SITE_KEY", "s_test")
    monkeypatch.setenv("ISLA_A7S_SECRET_KEY", "a7s_sk_test")
    monkeypatch.setenv("ISLA_A7S_TRUSTED_IP_HEADER", "X-Trusted-Client-IP")
    get_settings.cache_clear()
    with TestClient(app) as client:
        for host in ("lanread.top", "www.lanread.top", "isla-reader.top", "lanread.top.example"):
            enabled = host in ("lanread.top", "www.lanread.top")
            for path in ("/", "/discover/?ui=en"):
                response = client.get(path, headers={"host": host})
                assert response.status_code == 200
                assert response.text.count("a7s-privacy.js") == int(enabled)
            event = build_a7s_server_event(
                method="GET",
                path="/llms.txt",
                headers={"host": host, "user-agent": "GPTBot/1.2", "x-trusted-client-ip": "192.0.2.2"},
                status_code=200,
                settings=get_settings(),
            )
            if enabled:
                assert event and event["u"] == f"https://{host}/llms.txt"
            else:
                assert event is None
