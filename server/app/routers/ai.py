"""LanRead's text-only relay. Apple proofs stay on the LanRead server."""

import asyncio
import secrets
from time import monotonic
from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Request
import httpx
from pydantic import BaseModel, ConfigDict, Field, ValidationError

from ..ai_provider import AIProvider, current_provider
from ..ios_access import IssuanceLimit, require_verified_install

router = APIRouter(prefix="/v2/ios/ai", tags=["AI"])
TICKET_TTL = 300
MAX_BODY_BYTES = 512 * 1024
_tickets: dict[str, tuple[float, str]] = {}
_request_limit = IssuanceLimit()
_capacity = asyncio.Semaphore(12)


@router.get("/provider")
async def provider(active: AIProvider = Depends(current_provider)) -> dict:
    return {
        "name": active.name, "host": active.host, "id": active.consent_id,
        "notices": active.notices, "model": active.model,
    }


@router.post("/ticket", dependencies=[Depends(require_verified_install)])
async def issue_ticket(active: AIProvider = Depends(current_provider)) -> dict:
    token = "lr-" + secrets.token_urlsafe(32)
    _tickets[token] = (monotonic() + TICKET_TTL, active.consent_id)
    asyncio.get_running_loop().call_later(TICKET_TTL, _tickets.pop, token, None)
    return {
        "ticket": token,
        "provider_id": active.consent_id,
        "model": active.model,
        "expires_in": TICKET_TTL - 15,
    }


class Message(BaseModel):
    model_config = ConfigDict(extra="forbid")
    role: Literal["system", "user"]
    content: str = Field(min_length=1, max_length=100_000)


class Completion(BaseModel):
    model_config = ConfigDict(extra="forbid", strict=True, allow_inf_nan=False)
    model: str | None = None
    messages: list[Message] = Field(min_length=1, max_length=2)
    temperature: float = Field(ge=0, le=2)
    max_completion_tokens: int = Field(ge=1, le=2400)

    def upstream_body(self, active: AIProvider) -> dict:
        body = {"model": active.model, "messages": [message.model_dump() for message in self.messages]}
        if active.send_temperature:
            body["temperature"] = self.temperature
        if active.protocol == "openai":
            body["max_completion_tokens"] = self.max_completion_tokens
            body["store"] = False
        else:
            body["max_tokens"] = self.max_completion_tokens
        if active.protocol == "dashscope":
            body["enable_thinking"] = False
        if active.reasoning_effort is not None:
            body["reasoning_effort"] = active.reasoning_effort
        return body


@router.post("/chat/completions")
async def complete(request: Request, active: AIProvider = Depends(current_provider)) -> dict:
    auth = request.headers.get("authorization", "")
    ticket = _tickets.get(auth[7:]) if auth.startswith("Bearer ") else None
    if not ticket or ticket[0] <= monotonic():
        raise HTTPException(401, "AI ticket required")
    if ticket[1] != active.consent_id:
        raise HTTPException(409, "AI provider changed")
    _request_limit.check(request)
    if _capacity.locked():
        raise HTTPException(429, "AI busy", headers={"Retry-After": "5"})

    async with _capacity:
        body = bytearray()
        async for chunk in request.stream():
            if len(body) + len(chunk) > MAX_BODY_BYTES:
                raise HTTPException(413, "Request too large")
            body.extend(chunk)
        try:
            payload = Completion.model_validate_json(body)
        except ValidationError:
            raise HTTPException(422, "Invalid AI request") from None
        if payload.model is not None and payload.model != active.model:
            raise HTTPException(422, "Invalid AI model")

        try:
            async with httpx.AsyncClient(timeout=50, follow_redirects=False) as client:
                response = await client.post(
                    active.endpoint.rstrip("/") + "/chat/completions",
                    headers={"Authorization": f"Bearer {active.api_key.get_secret_value()}"},
                    json=payload.upstream_body(active),
                )
            if response.status_code == 429:
                raise HTTPException(429, "AI busy")
            response.raise_for_status()
            result = response.json()
            content = result["choices"][0]["message"]["content"]
            usage = result.get("usage")
            tokens = usage.get("total_tokens") if isinstance(usage, dict) else None
            if not isinstance(content, str) or not content.strip():
                raise ValueError
        except (httpx.HTTPError, ValueError, KeyError, IndexError, TypeError):
            raise HTTPException(502, "AI request failed") from None
        return {
            "choices": [{"message": {"role": "assistant", "content": content}}],
            "usage": {"total_tokens": tokens} if isinstance(tokens, int) else {},
        }
