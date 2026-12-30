import hashlib
import hmac
import json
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
        "ISLA_API_ENDPOINT": "https://api.openai.com/v1",
        "ISLA_AI_MODEL": "gpt-6.1-terra",
        "ISLA_LEGACY_API_KEY": "legacy-provider-key",
        "ISLA_LEGACY_API_ENDPOINT": "https://dashscope-us.aliyuncs.com/compatible-mode/v1",
        "ISLA_LEGACY_AI_MODEL": "test-model",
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
    disclosure = client.get("/v2/ios/ai/provider").json()
    assert disclosure["name"] == "OpenAI" and disclosure["host"] == "api.openai.com"
    assert disclosure["model"] == "gpt-6.1-terra"
    assert "api_key" not in disclosure and len(disclosure["id"]) == 64
    response = client.get("/v1/ai/provider")
    assert response.json() == {"host": "dashscope-us.aliyuncs.com"}
    assert response.headers["cache-control"] == "no-store"


def test_fail_closed_for_invalid_proof_and_provider_failure(client, monkeypatch):
    for path in ("/v2/ios/ai/ticket", "/v2/ios/ai", "/v2/ios/metrics"):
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
        assert headers["Authorization"] == "Bearer legacy-provider-key"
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
    for required in ("2026-12-30", "1.1.0", "5,000", "api.openai.com", "DashScope", "support@isla-reader.top",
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
    for path in ("/v2/ios/ai/ticket", "/v2/ios/ai", "/v2/ios/metrics", "/v1/metrics", "/v1/oauth/finalize", "/v1/keys/ai"):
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


def test_openai_relay_is_scoped_and_never_exposes_the_key(client, monkeypatch):
    from app.routers import ai

    monkeypatch.setattr(ios_access, "_verify_app", lambda proof: proof == "fixture" * 10)
    proof = {"signed_app_transaction": "fixture" * 10}
    response = client.post("/v2/ios/ai/ticket", json=proof)
    assert response.status_code == 200
    assert "not-a-distributable-secret" not in response.text
    assert response.json()["provider_id"] == client.get("/v2/ios/ai/provider").json()["id"]
    assert response.json()["model"] == "gpt-6.1-terra"
    token = response.json()["ticket"]
    assert token.startswith("lr-") and 0 < response.json()["expires_in"] < 300
    headers = {"Authorization": f"Bearer {token}"}
    path = "/v2/ios/ai/chat/completions"
    body = dict(model="gpt-6.1-terra", messages=[dict(role="user", content="test")],
                temperature=0.3, max_completion_tokens=480)
    assert client.post(path, json=body).status_code == 401
    metrics = client.post("/v2/ios/metrics", json=proof).json()["ticket"]
    assert client.post(path, json=body, headers={"Authorization": f"Bearer {metrics}"}).status_code == 401
    for extra in (dict(model="another"), dict(store=True), dict(max_completion_tokens=9000),
                  dict(messages=[dict(role="user", content=[{"image_url": "private-url"}])])):
        invalid = client.post(path, json=body | extra, headers=headers)
        assert invalid.status_code == 422 and "private-url" not in invalid.text

    async def complete(self, url, *, headers, json):
        assert url == "https://api.openai.com/v1/chat/completions"
        assert headers == {"Authorization": "Bearer not-a-distributable-secret"}
        assert json == body | {"store": False, "reasoning_effort": "none"}
        return httpx.Response(200, request=httpx.Request("POST", url), json={
            "choices": [{"message": {"content": "OK"}}], "usage": {"total_tokens": 15},
            "id": "private-id",
        })

    monkeypatch.setattr(httpx.AsyncClient, "post", complete)
    result = client.post(path, json=body, headers=headers)
    assert result.json()["choices"][0]["message"]["content"] == "OK"
    assert result.headers["cache-control"] == "no-store"
    assert "private-id" not in result.text and token not in result.text

    async def fail(self, url, **kwargs):
        return httpx.Response(400, request=httpx.Request("POST", url), text="private-error")

    monkeypatch.setattr(httpx.AsyncClient, "post", fail)
    failed = client.post(path, json=body, headers=headers)
    assert failed.status_code == 502 and "private-error" not in failed.text
    ai._tickets.pop(token)
    assert client.post(path, json=body, headers=headers).status_code == 401


def test_legacy_and_openai_credentials_are_never_interchangeable(client, monkeypatch):
    settings = get_settings()
    monkeypatch.setattr(settings, "legacy_api_key", "")
    assert client.get("/v1/ai/provider").status_code == 503
    assert client.post("/v1/keys/ai", json=legacy_request()).status_code == 503
    monkeypatch.setattr(settings, "api_endpoint", "https://api.openai.com.example.org/v1")
    assert client.get("/v2/ios/ai/provider").status_code == 503


def test_live_provider_switch_binds_tickets_but_model_changes_do_not(client, monkeypatch, tmp_path):
    monkeypatch.setattr(ios_access, "_verify_app", lambda proof: True)
    path = tmp_path / "ai-provider.json"
    monkeypatch.setattr(get_settings(), "ai_provider_file", str(path))
    config = dict(name="OpenAI", endpoint="https://api.openai.com/v1", api_key="first-key",
                  protocol="openai", model="first", policy_url="https://openai.com/privacy",
                  notices={"en": "First provider notice"})
    path.write_text(json.dumps(config))
    proof = {"signed_app_transaction": "fixture" * 10}
    ticket_path = "/v2/ios/ai/ticket"
    route = "/v2/ios/ai/chat/completions"
    ticket = client.post(ticket_path, json=proof).json()
    headers = {"Authorization": "Bearer " + ticket["ticket"]}
    body = dict(messages=[dict(role="user", content="test")], temperature=0.3, max_completion_tokens=480)
    calls = []

    async def complete(self, url, *, headers, json):
        calls.append((url, headers, json))
        return httpx.Response(200, request=httpx.Request("POST", url),
                              json={"choices": [{"message": {"content": "OK"}}]})

    monkeypatch.setattr(httpx.AsyncClient, "post", complete)
    config.update(model="second", api_key="rotated")
    path.write_text(json.dumps(config))
    assert client.post(route, headers=headers, json=body).status_code == 200
    assert calls[0][2]["model"] == "second" and calls[0][1] == {"Authorization": "Bearer rotated"}
    assert client.get("/v2/ios/ai/provider").json()["id"] == ticket["provider_id"]

    config.update(name="Next AI", endpoint="https://api.example.org/v1", api_key="second-key",
                  model="third", protocol="compatible", policy_url="https://example.org/policy",
                  notices={"en": "New policy", "zh-Hans": "新说明 <内容>"})
    path.write_text(json.dumps(config))
    assert client.post(route, headers=headers, json=body).status_code == 409
    assert len(calls) == 1
    disclosure = client.get("/v2/ios/ai/provider")
    assert disclosure.json()["name"] == "Next AI" and "second-key" not in disclosure.text
    page = client.get("/zh/privacy").text
    assert "Next AI" in page and "新说明 &lt;内容&gt;" in page and "api.openai.com" not in page
    assert 'href="https://example.org/policy"' in page
    renewed = client.post(ticket_path, json=proof).json()
    assert renewed["provider_id"] == disclosure.json()["id"] != ticket["provider_id"]
    headers = {"Authorization": "Bearer " + renewed["ticket"]}
    assert client.post(route, headers=headers, json=body).status_code == 200
    assert calls[-1] == ("https://api.example.org/v1/chat/completions", {"Authorization": "Bearer second-key"},
                         {"model": "third", "temperature": 0.3, "max_tokens": 480, "messages": body["messages"]})

    config.update(name="Another operator")
    path.write_text(json.dumps(config))
    assert client.post(route, headers=headers, json=body).status_code == 409
    config.update(protocol="dashscope", endpoint="https://dashscope-us.aliyuncs.com/compatible-mode/v1",
                  model="qwen3.5-flash")
    path.write_text(json.dumps(config))
    token = client.post(ticket_path, json=proof).json()["ticket"]
    assert client.post(route, headers={"Authorization": "Bearer " + token}, json=body).status_code == 200
    assert calls[-1][2]["enable_thinking"] is False and "store" not in calls[-1][2]
    for invalid in ("{", json.dumps(config | {"endpoint": "http://api.example.org"})):
        path.write_text(invalid)
        result = client.post(route, headers=headers, json=body)
        assert result.status_code == 503 and "second-key" not in result.text
        assert client.get("/v2/ios/ai/provider").status_code == 503
    path.unlink()
    assert client.get("/v2/ios/ai/provider").status_code == 503
    assert len(calls) == 3


def test_provider_config_replacement_preserves_secret_and_rejects_incomplete_files(tmp_path):
    from app.configure_ai import replace_provider

    target = tmp_path / "ai-provider.json"
    target.write_text(json.dumps(dict(
        name="Example", endpoint="https://api.example.org/v1", model="first", api_key="fixture-secret",
        protocol="compatible", policy_url="https://example.org/privacy", notices={"en": "Notice"},
    )))
    target.chmod(0o640)
    original = target.stat().st_ino
    updated = replace_provider(target, None, "second")
    assert target.stat().st_ino != original and target.stat().st_mode & 0o777 == 0o640
    assert updated.model == "second" and updated.api_key.get_secret_value() == "fixture-secret"
    before = target.read_bytes()
    invalid = tmp_path / "candidate.json"
    invalid.write_text('{"name":"unconfigured"}')
    with pytest.raises(ValueError):
        replace_provider(target, invalid, None)
    assert target.read_bytes() == before
