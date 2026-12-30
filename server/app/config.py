import json
from functools import lru_cache
from typing import Any, List, Optional

from pydantic import AliasChoices, Field, field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


def _parse_origins(value: Any) -> List[str]:
    """Parse allowed_origins from various formats: JSON array, comma-separated, or single value."""
    if value is None:
        return []
    if isinstance(value, list):
        return value
    if isinstance(value, str):
        stripped = value.strip()
        if stripped == "":
            return []
        # Try JSON array first
        try:
            parsed = json.loads(stripped)
            if isinstance(parsed, list):
                return parsed
        except json.JSONDecodeError:
            pass
        # Fall back to comma-separated or single value
        if "," in stripped:
            return [part.strip() for part in stripped.split(",") if part.strip()]
        return [stripped]
    return []


class Settings(BaseSettings):
    ai_provider_file: str = ""
    api_key: str = Field(default="", repr=False)
    legacy_api_key: str = Field(default="", repr=False)
    legacy_api_endpoint: str = ""
    legacy_ai_model: str = ""
    api_endpoint: str = ""
    ai_model: str = ""
    client_id: str
    client_secret: str
    metrics_ingest_token: Optional[str] = None
    metrics_data_file: str = "data/metrics.jsonl"
    update_policy_file: str = "data/update_policy.json"
    metrics_max_events: int = 5000
    log_file: str = "logs/server.log"
    log_level: str = "INFO"
    log_max_bytes: int = 1_000_000
    log_backup_count: int = 5
    dashboard_username: str = "admin"
    dashboard_password: str = "lanread"
    dashboard_session_secret: Optional[str] = None
    dashboard_session_ttl_seconds: int = 86_400  # 24h
    # Use str type to prevent pydantic-settings from attempting JSON parsing before validator
    allowed_origins: str = ""
    require_https: bool = True
    request_ttl_seconds: int = 300
    hsts_max_age: int = 63_072_000  # 2 years
    notion_client_id: Optional[str] = Field(
        default=None,
        validation_alias=AliasChoices("ISLA_NOTION_CLIENT_ID", "NOTION_CLIENT_ID"),
    )
    notion_client_secret: Optional[str] = Field(
        default=None,
        validation_alias=AliasChoices("ISLA_NOTION_CLIENT_SECRET", "NOTION_CLIENT_SECRET"),
    )
    notion_token_url: str = Field(
        default="https://api.notion.com/v1/oauth/token",
        validation_alias=AliasChoices("ISLA_NOTION_TOKEN_URL", "NOTION_TOKEN_URL"),
    )
    notion_redirect_uri: Optional[str] = Field(
        default=None,
        validation_alias=AliasChoices("ISLA_NOTION_REDIRECT_URI", "NOTION_REDIRECT_URI"),
    )
    # SEO, site canonicalization, and privacy-friendly web analytics
    site_base_url: str = "https://lanread.top"
    google_site_verification: Optional[str] = None
    plausible_domain: Optional[str] = None
    plausible_script_url: str = "https://plausible.io/js/script.outbound-links.js"
    umami_website_id: Optional[str] = None
    umami_script_url: Optional[str] = None
    ga4_measurement_id: Optional[str] = None
    # A7s Analytics (client script + server-side AI crawler telemetry)
    a7s_site_domain: Optional[str] = None
    a7s_site_key: Optional[str] = Field(
        default=None,
        validation_alias=AliasChoices("ISLA_A7S_SITE_KEY", "A7S_SITE_KEY"),
    )
    a7s_script_url: str = "https://a7s.ai/js/a7s-privacy.js"
    a7s_url_privacy: str = "standard"
    a7s_cookieless: bool = False
    a7s_outbound_links: bool = True
    a7s_scroll_depth: bool = True
    a7s_data_api: Optional[str] = None
    a7s_secret_key: Optional[str] = Field(
        default=None,
        validation_alias=AliasChoices("ISLA_A7S_SECRET_KEY", "A7S_SECRET_KEY"),
    )
    a7s_collect_url: str = "https://a7s.ai/api/collect"
    a7s_trusted_ip_header: Optional[str] = Field(
        default=None,
        validation_alias=AliasChoices("ISLA_A7S_TRUSTED_IP_HEADER", "A7S_TRUSTED_IP_HEADER"),
    )
    app_store_provider_token: Optional[str] = None
    seo_analytics_file: str = "data/seo_events.jsonl"
    seo_analytics_max_events: int = 20_000

    model_config = SettingsConfigDict(
        env_file=".env",
        env_prefix="ISLA_",
        case_sensitive=False,
        extra="ignore",  # tolerate unknown env vars to avoid startup failures
    )

    @field_validator("allowed_origins", mode="before")
    @classmethod
    def parse_allowed_origins(cls, value) -> str:
        # This validator just passes through; actual parsing happens in get_allowed_origins()
        if value is None:
            return ""
        return str(value)

    @field_validator("log_level", mode="before")
    @classmethod
    def normalize_log_level(cls, value) -> str:
        if value is None:
            return "INFO"
        return str(value).upper()

    def a7s_origin(self, host: str) -> Optional[str]:
        domain = (self.a7s_site_domain or "").strip().lower()
        if not domain:
            return self.site_base_url.rstrip("/")
        hostname = host.partition(":")[0].lower()
        if hostname in (domain, f"www.{domain}"):
            return f"https://{hostname}"
        return None

    def get_allowed_origins(self) -> List[str]:
        """Get parsed allowed origins list."""
        return _parse_origins(self.allowed_origins)

    def resolved_metrics_token(self) -> str:
        """Use dedicated metrics token when provided; fall back to client_secret."""
        return self.metrics_ingest_token or self.client_secret

    def resolved_dashboard_secret(self) -> str:
        return self.dashboard_session_secret or self.client_secret


@lru_cache
def get_settings() -> Settings:
    return Settings()
