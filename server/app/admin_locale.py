import json
from functools import lru_cache
from pathlib import Path

from fastapi.responses import HTMLResponse
from jinja2 import Environment

from .seo_meta import LANG_META, normalize_lang

_environment = Environment(autoescape=True)
_copy_dir = Path(__file__).parent / "static/landing/documents"


@lru_cache(maxsize=3)
def _template(source: str):
    return _environment.from_string(source)


@lru_cache(maxsize=2)
def _admin_copy(code: str) -> dict[str, str]:
    return json.loads((_copy_dir / f"admin-{code}.json").read_text(encoding="utf-8"))


def render_admin(
    source: str,
    requested_language: str,
    *,
    translations: tuple[str, ...] = ("hi", "zh-hant"),
    **context,
) -> HTMLResponse:
    code = normalize_lang(requested_language)
    language = LANG_META[code]["hreflang"] if code in translations else "en"
    copy = _admin_copy(code) if language != "en" else {}
    html = _template(source).render(lang=language, copy=copy, t=lambda label: copy.get(label, label), **context)
    return HTMLResponse(html, headers={"Content-Language": language})
