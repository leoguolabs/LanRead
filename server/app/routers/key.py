from datetime import datetime, timezone
from time import time
from urllib.parse import urlsplit

from fastapi import APIRouter, Depends, HTTPException, Request, status
import httpx
from pydantic import BaseModel, Field

from ..config import Settings, get_settings
from ..ios_access import METRICS_TTL, issuance_limit, issue_metrics_ticket, require_verified_install
from ..security import verify_signed_request

router = APIRouter(tags=["keys"])
TOKEN_HOSTS = {"dashscope-us.aliyuncs.com", "dashscope-intl.aliyuncs.com", "dashscope.aliyuncs.com"}


class KeyRequest(BaseModel):
    client_id: str = Field(max_length=256)
    nonce: str = Field(min_length=1, max_length=128)
    timestamp: int = Field(ge=0, le=253402300799)
    signature: str = Field(max_length=256)


class KeyResponse(BaseModel):
    api_key: str
    api_endpoint: str
    model: str
    expires_in: int
    issued_at: datetime
    nonce: str


@router.get("/v1/ai/provider")
async def provider(settings: Settings = Depends(get_settings)) -> dict[str, str]:
    """Disclosure requires no authorization, model call or credential issuance."""
    endpoint = urlsplit(settings.legacy_api_endpoint)
    if (not settings.legacy_api_key or not settings.legacy_ai_model
            or endpoint.scheme != "https" or endpoint.hostname not in TOKEN_HOSTS):
        raise HTTPException(503, "AI provider unavailable")
    return {"host": endpoint.hostname}


async def _temporary_key(settings: Settings, nonce: str) -> KeyResponse:
    endpoint = urlsplit(settings.legacy_api_endpoint)
    if (not settings.legacy_api_key or not settings.legacy_ai_model
            or endpoint.scheme != "https" or endpoint.hostname not in TOKEN_HOSTS
            or endpoint.username or endpoint.password or endpoint.port not in (None, 443)
            or endpoint.query or endpoint.fragment):
        raise HTTPException(503, "AI provider does not support temporary access")

    lifetime = min(max(settings.request_ttl_seconds, 60), 300)
    try:
        async with httpx.AsyncClient(timeout=10, follow_redirects=False) as client:
            response = await client.post(
                f"https://{endpoint.hostname}/api/v1/tokens",
                params={"expire_in_seconds": lifetime},
                headers={"Authorization": f"Bearer {settings.legacy_api_key}"},
            )
        response.raise_for_status()
        body = response.json()
        token = body["token"]
        remaining = int(body["expires_at"]) - int(time())
        if (not isinstance(token, str) or not token.startswith("st-") or token == settings.legacy_api_key
                or not 20 < remaining <= lifetime + 10):
            raise ValueError("Invalid temporary credential")
    except (httpx.HTTPError, ValueError, TypeError, KeyError, OverflowError):
        # No provider body, request headers, or fallback to the permanent key.
        raise HTTPException(503, "Temporary AI access is unavailable") from None
    return KeyResponse(
        api_key=token,
        api_endpoint=settings.legacy_api_endpoint.rstrip("/"),
        model=settings.legacy_ai_model,
        expires_in=min(lifetime, remaining) - 15,
        issued_at=datetime.now(timezone.utc),
        nonce=nonce,
    )


@router.post("/v1/keys/ai", response_model=KeyResponse, status_code=status.HTTP_200_OK)
async def issue_ai_key(
    payload: KeyRequest, request: Request, settings: Settings = Depends(get_settings)
) -> KeyResponse:
    """Preserve the old app's response schema while replacing long-lived credentials."""
    issuance_limit.check(request)
    verify_signed_request(
        client_id=payload.client_id,
        nonce=payload.nonce,
        timestamp=payload.timestamp,
        signature=payload.signature,
        settings=settings,
    )
    return await _temporary_key(settings, payload.nonce)


@router.post("/v2/ios/ai", response_model=KeyResponse, dependencies=[Depends(require_verified_install)])
async def ios_ai_key(settings: Settings = Depends(get_settings)) -> KeyResponse:
    return await _temporary_key(settings, "")


@router.post("/v2/ios/metrics", dependencies=[Depends(require_verified_install)])
async def ios_metrics_ticket() -> dict:
    return {"ticket": issue_metrics_ticket(), "expires_in": METRICS_TTL}
