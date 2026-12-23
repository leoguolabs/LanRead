"""Short-lived, purpose-specific iOS service access. Never persist Apple proofs."""

import asyncio
from collections import deque
from functools import lru_cache
from pathlib import Path
import secrets
from time import monotonic

from appstoreserverlibrary.models.Environment import Environment
from appstoreserverlibrary.signed_data_verifier import SignedDataVerifier, VerificationException
from fastapi import HTTPException, Request
from pydantic import BaseModel, Field
from starlette.concurrency import run_in_threadpool


BUNDLE_ID = "top.islareader.lanread"
APP_STORE_ID = 6759909721
METRICS_TTL = 900


class AppProof(BaseModel):
    signed_app_transaction: str = Field(min_length=32, max_length=32_768)


@lru_cache(maxsize=2)
def _verifier(environment: Environment) -> SignedDataVerifier:
    roots = Path(__file__).with_name("apple_roots")
    certificates = [path.read_bytes() for path in sorted(roots.glob("*.cer"))]
    if not certificates:
        raise RuntimeError("Apple trust anchors are missing")
    return SignedDataVerifier(certificates, False, environment, BUNDLE_ID, APP_STORE_ID)


def _verify_app(signed: str) -> bool:
    # App Review and TestFlight use Apple's sandbox. Xcode/local receipts never
    # qualify. Apple's library checks the signature, bundle and environment.
    for environment in (Environment.PRODUCTION, Environment.SANDBOX):
        try:
            _verifier(environment).verify_and_decode_app_transaction(signed)
        except (VerificationException, ValueError, TypeError):
            continue
        # The library also validates the numeric app ID for production.
        # Sandbox receipts do not guarantee a production numeric ID.
        return True
    return False


class IssuanceLimit:
    """Bound token issuance per worker. Keep only a minute of in-memory counters."""

    def __init__(self) -> None:
        self.requests: deque[tuple[float, int]] = deque()

    def check(self, request: Request) -> None:
        now = monotonic()
        while self.requests and self.requests[0][0] <= now - 60:
            self.requests.popleft()
        # Process-randomized Python hash. Never write addresses to a store or log.
        source = hash(request.client.host if request.client else "")
        if len(self.requests) >= 240 or sum(key == source for _, key in self.requests) >= 24:
            raise HTTPException(429, "Try again later", headers={"Retry-After": "60"})
        self.requests.append((now, source))
        if len(self.requests) == 1:
            asyncio.get_running_loop().call_later(60, self._expire)

    def _expire(self) -> None:
        now = monotonic()
        while self.requests and self.requests[0][0] <= now - 60:
            self.requests.popleft()
        if self.requests:
            delay = max(0.1, self.requests[0][0] + 60 - now)
            asyncio.get_running_loop().call_later(delay, self._expire)


issuance_limit = IssuanceLimit()


async def require_verified_install(request: Request, proof: AppProof) -> None:
    issuance_limit.check(request)
    if not await run_in_threadpool(_verify_app, proof.signed_app_transaction):
        raise HTTPException(401, "App Store verification required")


# An opaque write-only ticket avoids sending an AppTransaction with each event.
# The server retains no mapping to the transaction, device or account.
_metrics_tickets: dict[str, float] = {}


def issue_metrics_ticket() -> str:
    ticket = secrets.token_urlsafe(32)
    _metrics_tickets[ticket] = monotonic() + METRICS_TTL
    asyncio.get_running_loop().call_later(METRICS_TTL, _metrics_tickets.pop, ticket, None)
    return ticket


def is_metrics_ticket(value: str) -> bool:
    return monotonic() < _metrics_tickets.get(value, 0)
