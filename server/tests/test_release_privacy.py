import hashlib
import hmac
import time
import uuid

import httpx
import pytest
from fastapi.testclient import TestClient

from app import ios_access
from app.config import get_settings
from app.main import app
from app.routers import metrics, notion_oauth


@pytest.fixture
def client(monkeypatch, tmp_path):
    settings = {
        "ISLA_API_KEY": "not-a-distributable-secret",
        "ISLA_API_ENDPOINT": "https://dashscope-us.aliyuncs.com/compatible-mode/v1",
        "ISLA_AI_MODEL": "test-model",
        "ISLA_CLIENT_ID": "old-ios",
        "ISLA_CLIENT_SECRET": "legacy-test",
        "ISLA_REQUIRE_HTTPS": "false",
        "ISLA_LOG_FILE": str(tmp_path / "test.log"),
        "ISLA_METRICS_DATA_FILE": str(tmp_path / "metrics.jsonl"),
        "ISLA_SEO_ANALYTICS_FILE": str(tmp_path / "seo_events.jsonl"),
    }
    for name, value in settings.items():
        monkeypatch.setenv(name, value)
    get_settings.cache_clear()
    ios_access.issuance_limit.requests.clear()
    with TestClient(app) as client:
        yield client
    get_settings.cache_clear()
    ios_access.issuance_limit.requests.clear()


def legacy_request():
    nonce = str(uuid.uuid4())
    timestamp = int(time.time())
    message = f"old-ios.{nonce}.{timestamp}".encode()
    signature = hmac.new(b"legacy-test", message, hashlib.sha256).hexdigest()
    return dict(client_id="old-ios", timestamp=timestamp, nonce=nonce, signature=signature)


def test_provider_disclosure_does_not_issue_a_credential(client):
    response = client.get("/v1/ai/provider")
    assert response.json() == {"host": "dashscope-us.aliyuncs.com"}
    assert response.headers["cache-control"] == "no-store"


def test_fail_closed_for_invalid_proof_and_provider_failure(client, monkeypatch):
    for path in ("/v2/ios/ai", "/v2/ios/metrics"):
        assert client.post(path, json={"signed_app_transaction": "invalid" * 10}).status_code == 401

    async def reject(*args, **kwargs):
        raise httpx.ReadTimeout("no access")

    monkeypatch.setattr(httpx.AsyncClient, "post", reject)
    response = client.post("/v1/keys/ai", json=legacy_request())
    assert response.status_code == 503
    assert "not-a-distributable-secret" not in response.text


def test_legacy_and_verified_installs_get_only_ephemeral_access(client, monkeypatch):
    async def issue(self, url, *, params, headers):
        assert url == "https://dashscope-us.aliyuncs.com/api/v1/tokens"
        assert params == {"expire_in_seconds": 300}
        assert headers["Authorization"] == "Bearer not-a-distributable-secret"
        return httpx.Response(
            200,
            request=httpx.Request("POST", url),
            json={"token": "st-ephemeral", "expires_at": int(time.time()) + 300},
        )

    monkeypatch.setattr(httpx.AsyncClient, "post", issue)
    monkeypatch.setattr(ios_access, "_verify_app", lambda proof: proof == "fixture" * 10)
    old = legacy_request()
    for path, data in [
        ("/v1/keys/ai", old),
        ("/v2/ios/ai", {"signed_app_transaction": "fixture" * 10}),
    ]:
        response = client.post(path, json=data)
        assert response.status_code == 200
        assert response.json()["api_key"] == "st-ephemeral"
        assert response.json()["model"] == "test-model"
        assert response.json()["nonce"] == data.get("nonce", "")
        assert 0 < response.json()["expires_in"] <= 285
        assert response.headers["cache-control"] == "no-store"
        assert "not-a-distributable-secret" not in response.text
    assert client.post("/v1/keys/ai", json=old).status_code == 401


def test_metrics_discard_raw_error_and_ad_id(client, monkeypatch, tmp_path):
    monkeypatch.setattr(ios_access, "_verify_app", lambda proof: True)
    response = client.post("/v2/ios/metrics", json={"signed_app_transaction": "fixture" * 10})
    assert response.status_code == 200
    ticket = response.json()["ticket"]
    event = dict(interface="reader.book_open", status_code=200, latency_ms=0, request_bytes=0,
                 source="reader", request_id="private-id", error_reason="private-text")
    assert client.post("/v1/metrics", json=event).status_code == 401
    assert client.post("/v1/metrics", json=event, headers={"x-metrics-key": ticket}).status_code == 202
    event.update(interface="private-search-text", source="private-content")
    assert client.post("/v1/metrics", json=event, headers={"x-metrics-key": ticket}).status_code == 202
    stored = (tmp_path / "metrics.jsonl").read_text()
    assert "reader.book_open" in stored
    assert all(s not in stored for s in ("private-", ticket, "fixture"))


def test_metrics_write_failure_returns_sanitized_error(client, monkeypatch, caplog):
    def unavailable(event):
        raise OSError("simulated-private-write-detail")

    monkeypatch.setattr(metrics._store(get_settings()), "add", unavailable)
    event = dict(interface="reader.book_open", status_code=200, latency_ms=0, request_bytes=0, source="reader")
    monkeypatch.setattr(ios_access, "_verify_app", lambda proof: True)
    ticket = client.post("/v2/ios/metrics", json={"signed_app_transaction": "fixture" * 10}).json()["ticket"]
    response = client.post("/v1/metrics", json=event, headers={"x-metrics-key": ticket})
    assert response.status_code == 500
    assert "simulated-private-write-detail" not in response.text + caplog.text


def test_notion_callback_omits_provider_message_and_workspace(client, monkeypatch):
    monkeypatch.setattr(get_settings(), "notion_client_id", "test")
    monkeypatch.setattr(get_settings(), "notion_client_secret", "test")

    async def reject(**kwargs):
        return httpx.Response(403, json={"error_description": "secret-response"})

    monkeypatch.setattr(notion_oauth, "_exchange_code_with_notion", reject)
    response = client.get("/notion/callback?code=private-code&state=state12345678", follow_redirects=False)
    assert response.status_code == 302
    assert "secret-response" not in response.headers["location"]
    assert response.headers["referrer-policy"] == "no-referrer"


@pytest.mark.parametrize("prefix", ["", "/zh", "/zh-hant", "/ja", "/ko", "/hi"])
def test_current_privacy_document(client, prefix):
    response = client.get(prefix + "/privacy")
    assert response.status_code == 200
    for required in ("2026-12-28", "1.1.0", "5,000", "dashscope-us.aliyuncs.com", "support@isla-reader.top",
                     "policies.google.com/technologies/retention", "data-retention-policy/", "notion.com/help/privacy"):
        assert required in response.text
    assert "ATT" in response.text and "IDFA" in response.text
    assert "__AI_PROVIDER" not in response.text
    assert "seo-beacon" not in response.text and "a7s.ai/" not in response.text
    assert response.headers["cache-control"] == "no-store"


@pytest.mark.parametrize("language", ["en", "zh", "zh-hant", "ja", "ko", "hi"])
def test_site_privacy_summaries_cover_network_use_beyond_ai_and_notion(client, language):
    prefix = "" if language == "en" else f"/{language}"
    home = client.get(prefix + "/")
    feature = client.get(prefix + "/features/local-first-privacy")
    localized = client.get(f"/content/{language}.json")
    assert home.status_code == feature.status_code == localized.status_code == 200
    panel = home.text.split('<section id="privacy"', 1)[1].split("</section>", 1)[0]
    assert f'href="{prefix}/privacy"' in panel
    for summary in (panel, feature.text, " ".join(localized.json()["privacy"]["lines"])):
        assert all(term in summary for term in ("1.1.0", "Notion", "AI"))
    assert "Network only when you ask" not in feature.text
    assert "network is used only" not in panel


def test_invalid_sensitive_input_is_not_reflected(client):
    for path in ("/v2/ios/ai", "/v2/ios/metrics", "/v1/metrics", "/v1/oauth/finalize", "/v1/keys/ai"):
        response = client.post(path, json={"signed_app_transaction": "private-probe"})
        assert response.status_code == 422
        assert "private-probe" not in response.text
        assert response.headers["referrer-policy"] == "no-referrer"


def test_issuance_limit_does_not_keep_raw_identifiers():
    import asyncio

    asyncio.run(_check_issuance_limit())


async def _check_issuance_limit():
    from starlette.requests import Request

    request = Request({"type": "http", "client": ("192.0.2.9", 8000)})
    limit = ios_access.IssuanceLimit()
    for _ in range(24):
        limit.check(request)
    assert "192.0.2.9" not in str(limit.requests)
    with pytest.raises(ios_access.HTTPException) as blocked:
        limit.check(request)
    assert blocked.value.status_code == 429
