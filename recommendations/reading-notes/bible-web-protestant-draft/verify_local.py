"""Verify published guide bytes, local APIs, and representative reading pages."""
import hashlib
import json
from html import unescape
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[3]
sys.path[:0] = [str(ROOT / "recommendations" / "scripts"), str(ROOT / "server")]
import guide
from app.discovery import ROOT as SITE, site
from fastapi.testclient import TestClient

LANGUAGES = ("zh-Hans", "en", "ja", "ko", "hi")
WORK = "OL17732W"
index = json.loads((SITE / "data" / "guides.json").read_bytes())[WORK]
with TestClient(site) as client:
    response = client.get(f"/api/v1/books/{WORK}")
    response.raise_for_status()
    assert response.json()["book"]["guides"] == index
    for language in LANGUAGES:
        source = json.loads((ROOT / "recommendations" / "guides" / f"bible.{language}.json").read_bytes())
        guide.validate_for_publication(source)
        assert len(source["chapters"]) == 1189
        digest = index[language]
        result = client.get(f"/api/v1/guides/{digest}")
        result.raise_for_status()
        assert hashlib.sha256(result.content).hexdigest() == digest
        assert result.json() == source
        assert client.get(f"/data/guides/{digest}.json").content == result.content
        params = {"ui": language, "lang": language, "book": WORK}
        overview = client.get("/", params=params)
        assert overview.status_code == 200 and source["summary"] in unescape(overview.text)
        for chapter_number in (1, 595, 1189):
            page = client.get("/", params={**params, "read": chapter_number})
            assert page.status_code == 200
            assert source["chapters"][chapter_number - 1]["aiNarrative"] in unescape(page.text)
        print(f"{language}: overview, 3 reading pages, complete API payload and SHA-256 verified")
