import hashlib
import hmac
import os
from pathlib import Path
import socket
import subprocess
import sys
import time
import uuid

import httpx


def test_configured_server_starts_and_serves_browser_and_app_clients(tmp_path):
    origin = "http://localhost:4032"
    env = {
        **os.environ,
        "ISLA_ALLOWED_ORIGINS": origin,
        "ISLA_REQUIRE_HTTPS": "false",
        "ISLA_API_KEY": "test-provider-key",
        "ISLA_API_ENDPOINT": "http://localhost:8080/v1",
        "ISLA_AI_MODEL": "test-model",
        "ISLA_CLIENT_ID": "test-client",
        "ISLA_CLIENT_SECRET": "test-client-secret",
        "ISLA_LOG_FILE": str(tmp_path / "server.log"),
    }
    with socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        listener.listen()
        port = listener.getsockname()[1]
        process = subprocess.Popen(
            [sys.executable, "-m", "uvicorn", "app.main:app", "--fd", str(listener.fileno())],
            cwd=Path(__file__).resolve().parents[1],
            pass_fds=(listener.fileno(),),
            env=env,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
        )
        try:
            with httpx.Client(base_url=f"http://127.0.0.1:{port}", trust_env=False, timeout=10) as client:
                health = client.get("/health", headers={"Origin": origin})
                assert health.json()["status"] == "ok"
                assert health.headers["access-control-allow-origin"] == origin
                preflight = client.options(
                    "/v1/keys/ai",
                    headers={
                        "Origin": origin,
                        "Access-Control-Request-Method": "POST",
                        "Access-Control-Request-Headers": "content-type",
                    },
                )
                assert preflight.status_code == 200
                assert preflight.headers["access-control-allow-origin"] == origin

                client_id = env["ISLA_CLIENT_ID"]
                nonce = str(uuid.uuid4())
                timestamp = int(time.time())
                signature = hmac.new(
                    env["ISLA_CLIENT_SECRET"].encode(),
                    f"{client_id}.{nonce}.{timestamp}".encode(),
                    hashlib.sha256,
                ).hexdigest()
                result = client.post("/v1/keys/ai", json={
                    "client_id": client_id, "nonce": nonce, "timestamp": timestamp, "signature": signature,
                })
                # Unsupported providers must fail closed, including for a valid
                # legacy signature. A local AI key is never a fallback credential.
                assert result.status_code == 503
                assert env["ISLA_API_KEY"] not in result.text
                for path, code in [
                    ("/discover/api/v1/books?q=private-query-1122&limit=1", 200),
                    ("/discover/api/v1/books?q=private-query-1122&offset=-1", 400),
                    ("/notion/callback?state=bad&code=private-code-1122", 302),
                ]:
                    response = client.get(path)
                    assert response.status_code == code
                    assert response.headers["cache-control"] == "no-store"
        finally:
            process.terminate()
            output, _ = process.communicate(timeout=10)
            assert b"private-query-1122" not in output
            assert b"private-code-1122" not in output
            assert "private-" not in (tmp_path / "server.log").read_text()
