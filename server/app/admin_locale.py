import json
from functools import lru_cache
from pathlib import Path

from fastapi.responses import HTMLResponse
from jinja2 import Environment

from .seo_meta import normalize_lang

_environment = Environment(autoescape=True)
_copy_path = Path(__file__).parent / "static/landing/documents/admin-hi.json"


@lru_cache(maxsize=2)
def _template(source: str):
    return _environment.from_string(source)


@lru_cache(maxsize=1)
def _hindi_copy() -> dict[str, str]:
    return json.loads(_copy_path.read_text(encoding="utf-8"))


def render_admin(source: str, requested_language: str) -> HTMLResponse:
    language = "hi" if normalize_lang(requested_language) == "hi" else "en"
    copy = _hindi_copy() if language == "hi" else {}
    html = _template(source).render(lang=language, copy=copy, t=lambda label: copy.get(label, label))
    return HTMLResponse(html, headers={"Content-Language": language})
