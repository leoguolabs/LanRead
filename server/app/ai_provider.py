"""Read one complete, server-owned provider snapshot per request."""

from hashlib import sha256
import json
from pathlib import Path
import re
from typing import Literal
from urllib.parse import urlsplit

from fastapi import Depends, HTTPException
from pydantic import BaseModel, ConfigDict, Field, SecretStr, field_validator, model_validator

from .config import Settings, get_settings


class AIProvider(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True, hide_input_in_errors=True)

    name: str = Field(min_length=1, max_length=100)
    endpoint: str
    api_key: SecretStr = Field(min_length=1, repr=False)
    model: str = Field(min_length=1, max_length=256)
    protocol: Literal["openai", "compatible", "dashscope"]
    policy_url: str
    notices: dict[str, str]
    reasoning_effort: Literal["none", "minimal", "low", "medium", "high"] | None = None
    send_temperature: bool = True

    @field_validator("endpoint", "policy_url")
    @classmethod
    def validate_url(cls, value: str) -> str:
        parts = urlsplit(value)
        if (parts.scheme != "https" or parts.port not in (None, 443)
                or parts.username is not None or parts.password is not None
                or "?" in value or "#" in value or "\\" in value
                or not re.fullmatch(r"(?:[a-z0-9][a-z0-9-]*\.)+[a-z]{2,63}", parts.hostname or "")
                or any(c.isspace() or not c.isprintable() for c in value)):
            raise ValueError("Expected an HTTPS URL without credentials or parameters")
        return value

    @model_validator(mode="after")
    def check_provider(self):
        if self.protocol == "openai" and self.endpoint.rstrip("/") != "https://api.openai.com/v1":
            raise ValueError("Invalid OpenAI endpoint")
        if self.protocol == "dashscope" and self.host not in {
            "dashscope-us.aliyuncs.com", "dashscope-intl.aliyuncs.com", "dashscope.aliyuncs.com"
        }:
            raise ValueError("Invalid DashScope endpoint")
        if not self.notices.get("en") or not self.name.isprintable():
            raise ValueError("Provider disclosure required")
        if any(not notice or len(notice) > 1500 for notice in self.notices.values()):
            raise ValueError("Invalid disclosure")
        key = self.api_key.get_secret_value()
        if key.startswith("sk-proj-") and self.host != "api.openai.com":
            raise ValueError("OpenAI project keys require the OpenAI endpoint")
        if not key.isascii() or not key.isprintable() or any(c.isspace() for c in key):
            raise ValueError("Invalid credential")
        return self

    @property
    def host(self) -> str:
        return urlsplit(self.endpoint).hostname or ""

    @property
    def consent_id(self) -> str:
        # Key rotation and model changes do not change who receives the text.
        identity = [self.name, self.endpoint.rstrip("/"), self.policy_url, self.notices]
        return sha256(json.dumps(identity, sort_keys=True).encode()).hexdigest()


def current_provider(settings: Settings = Depends(get_settings)) -> AIProvider:
    try:
        if settings.ai_provider_file:
            return AIProvider.model_validate_json(Path(settings.ai_provider_file).read_bytes())
        # Existing .env installations can keep their OpenAI settings until migration.
        return AIProvider(
            name="OpenAI", protocol="openai", model=settings.ai_model, endpoint=settings.api_endpoint,
            api_key=SecretStr(settings.api_key), reasoning_effort="none",
            policy_url="https://developers.openai.com/api/docs/guides/your-data",
            notices={"en": "OpenAI may retain abuse monitoring logs for up to 30 days by default, "
                           "or longer for legal or safety reasons."},
        )
    except (OSError, ValueError):
        # Never serve a stale provider, expose configuration or log validation inputs.
        raise HTTPException(503, "AI provider unavailable") from None
