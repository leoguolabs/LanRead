"""Check the catalog contract, edition order, and atomic publication consumed by both clients."""
from concurrent.futures import ThreadPoolExecutor
from copy import deepcopy
import hashlib
from html import escape
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from subprocess import run
import sys
from threading import Barrier, Thread
from types import SimpleNamespace
from xml.etree import ElementTree
from zipfile import ZipFile

from fastapi.testclient import TestClient
import pytest

from app.discovery import ROOT, site
from app import discovery
from app.discovery_api import catalog, search_index

TOOLS = ROOT.parents[3] / "recommendations/scripts"
sys.path.insert(0, str(TOOLS))
import guide  # noqa: E402
from build_book_context import valid_isbn  # noqa: E402
from build_book_map import build_map  # noqa: E402


@pytest.mark.parametrize("load", [catalog, search_index])
def test_concurrent_catalog_readers_share_one_copy_per_revision(load):
    ready = Barrier(8)

    def read_catalog(_):
        ready.wait(timeout=5)
        return load(1)

    with ThreadPoolExecutor(max_workers=8) as pool:
        copies = list(pool.map(read_catalog, range(8)))
    assert all(books is copies[0] for books in copies)
    assert load(2) is not copies[0]


def test_sitemap_refreshes_on_publication_and_skips_head(tmp_path, monkeypatch):
    data = tmp_path / "data"
    data.mkdir()
    manifest = data / "guides.json"
    manifest.write_text("{}")
    monkeypatch.setattr(discovery, "ROOT", tmp_path)
    builds = []

    def build(origin):
        builds.append(origin)
        return f"<urls>{len(builds)}</urls>"

    monkeypatch.setattr(discovery, "_guide_xml", build)
    now = 300.0
    monkeypatch.setattr(discovery, "monotonic", lambda: now)
    with TestClient(site) as client:
        assert client.head("/sitemap-guides.xml").status_code == 200
        assert not builds
        for _ in range(2):
            assert client.get("/sitemap-guides.xml").text == "<urls>1</urls>"
        # Explicit mtime avoids depending on filesystem timestamp resolution.
        os.utime(manifest, (1000, 1000))
        assert client.get("/sitemap-guides.xml").text == "<urls>2</urls>"
        now += 300
        assert client.get("/sitemap-guides.xml").text == "<urls>3</urls>"


def test_discover_head_checks_book_status_without_rendering(monkeypatch):
    def unexpected_render(*args):
        pytest.fail("HEAD should not render the book or listing")

    monkeypatch.setattr(discovery, "book_page", unexpected_render)
    monkeypatch.setattr(discovery, "listing_page", unexpected_render)
    with TestClient(site) as client:
        assert client.head("/").status_code == 200
        assert client.head("/?book=OL3267304W").status_code == 200
        missing = client.head("/?book=unknown")
        assert missing.status_code == 404
        assert missing.headers["cache-control"] == "no-store"


def test_public_catalog_and_native_api_use_the_same_work_and_guides():
    with TestClient(site) as client:
        snapshot = client.get("/data/books.json")
        books = snapshot.json()
        manifest = client.get("/data/guides.json").json()
        meta = client.get("/data/catalog.json").json()
        assert meta["booksSHA256"] == hashlib.sha256(snapshot.content).hexdigest()
        assert len(set(b["id"] for b in books)) == meta["count"] == len(books)
        assert books == sorted(books, key=lambda b: (-b["recommendations"], -b["readers"], b["id"]))
        for work, languages in manifest.items():
            for language, digest in languages.items():
                res = client.get(f"/data/guides/{digest}.json")
                native = client.get(f"/api/v1/guides/{digest}")
                assert native.content == res.content and native.headers["Cache-Control"] == "no-store"
                assert hashlib.sha256(native.content).hexdigest() == digest
                published = guide.validate(res.json())
                assert (published["workID"], published["language"]) == (work, language)
                chapter = min(2, len(published["chapters"]))
                html = client.get("/", params={"book": work, "lang": language, "read": chapter})
                unit = published["chapters"][chapter - 1]
                assert escape(unit["chapterTitle"]) in html.text
                for term, meaning in unit.get("keywordExplanations", {}).items():
                    assert f"<dt>{escape(term)}</dt><dd>{escape(meaning)}</dd>" in html.text
        for filename in ["feed.xml", "sitemap.xml", "sw.js", "manifest.webmanifest"]:
            assert client.get("/" + filename).status_code == 200
        assert client.get("/?book=missing").status_code == 404


def test_free_guides_keep_their_terms_in_downloads_and_on_direct_chapter_links():
    policy = guide.free_guide_policy()
    assert len(policy["works"]) == 29
    assert set(policy["messages"]) == {"zh-Hans", "zh-Hant", "en", "ja", "ko", "hi"}
    with TestClient(site) as client:
        manifest = client.get("/data/guides.json").json()
        for work, source in policy["works"].items():
            assert set(manifest[work]) == set(policy["messages"])
            for language, copy in policy["messages"].items():
                digest = manifest[work][language]
                download = client.get(f"/api/v1/guides/{digest}").json()
                guide.validate_for_publication(download)
                summary = download["summary"]
                for field in ("credit", "title", "sourceURL", "license", "licenseURL"):
                    assert source[field] in summary
                assert copy["access"] in summary and copy["changes"] in summary
                assert (copy["shareAlike"] in summary) == ("-SA " in source["license"])
                page = client.get("/", params={"book": work, "lang": language, "read": 1})
                assert page.status_code == 200
                assert escape(copy["access"]) in page.text
                assert f'href="{source["sourceURL"]}"' in page.text
                assert f'rel="license" href="{source["licenseURL"]}"' in page.text
                with pytest.raises(ValueError, match="attribution"):
                    guide.validate_for_publication(dict(download, summary=summary.rsplit("\n\n", 1)[0]))


def test_native_browsing_pages_searches_and_returns_metadata_without_guide_text():
    with TestClient(site) as client:
        books = client.get("/data/books.json").json()
        manifest = client.get("/data/guides.json").json()
        page = client.get("/api/v1/books", params={"limit": 2})
        assert page.headers["Cache-Control"] == "no-store"
        listing = page.json()
        assert listing["total"] == len(books) and listing["nextOffset"] == 2
        assert [b["id"] for b in listing["books"]] == [b["id"] for b in books[:2]]
        assert [b["id"] for b in listing["featured"]] == [b["id"] for b in books if b["id"] in manifest][:3]
        last = client.get("/api/v1/books", params={"offset": len(books) - 1}).json()
        assert len(last["books"]) == 1 and last["nextOffset"] is None and not last["featured"]
        assert client.get("/api/v1/books?offset=9999999").json()["books"] == []
        work = "OL3267304W"
        for term in ["ＳＩＣＰ", "Structure Abelson", "计算机程序的构造和解释"]:
            result = client.get("/api/v1/books", params={"q": term, "ready": "true"}).json()
            assert work in [b["id"] for b in result["books"]]
            assert all(b["guides"] == manifest[b["id"]] for b in result["books"])
        assert client.get("/api/v1/books?q=absent-xxxxyyyy").json()["total"] == 0
        for query in ["limit=0", "offset=-2", "limit=101", "limit=abc", "ready=maybe"]:
            assert client.get("/api/v1/books?" + query).status_code == 400
        detail = client.get("/api/v1/books/" + work).json()
        assert detail["book"]["hasSiteCover"] and client.get(f"/covers/{work}.webp").content[:4] == b"RIFF"
        assert detail["book"]["guides"] == manifest[work]
        assert detail["context"]["bibliography"]["isbn"] == "9780262510875"
        assert detail["excerpts"] and detail["sameDiscussion"] and detail["suggestions"]
        assert not ({"summary", "chapters", "keyPoints"} & detail.keys())
        assert "chapters" not in detail["book"]
        without_guide = next(b for b in books if b["id"] not in manifest)
        assert not client.get("/api/v1/books/" + without_guide["id"]).json()["book"]["guides"]
        assert client.get("/api/v1/books/unknown").status_code == 404
        assert client.get("/api/v1/guides/unknown").status_code == 404


def test_multiple_publications_preserve_other_languages_and_reject_partial_guides(tmp_path):
    (tmp_path / "data").mkdir()
    (tmp_path / "data/books.json").write_text('[{"id":"OL88800W"}]')
    docs = [json.loads(p.read_bytes()) for p in (TOOLS.parent / "guides").glob("the-machine-stops.*.json")]
    with ThreadPoolExecutor(2) as pool:
        list(pool.map(lambda g: guide.publish(g, tmp_path), docs))
    index = tmp_path / "data/guides.json"
    before = index.read_bytes()
    assert set(json.loads(before)["OL88800W"]) == {"en", "zh-Hans", "zh-Hant", "ja", "ko", "hi"}
    for invalid in [dict(docs[0], chapters=[]), dict(docs[0], workID="OL1W"), dict(docs[0], originalText="unpublished")]:
        with pytest.raises(ValueError):
            guide.publish(invalid, tmp_path)
        assert index.read_bytes() == before


@pytest.mark.parametrize(("field", "value"), [
    ("keywords", []),
    ("keywords", ["only one"]),
    ("keywordExplanations", {}),
    ("keywordExplanations", {"other": "Unrelated term"}),
    ("inspectionQuestions", []),
    ("inspectionQuestions", ["same", " SAME "]),
    ("keySentences", []),
    ("keySentences", ["first", "second", " "]),
    ("keySentences", ["first", "second", " FIRST "]),
    ("aiNarrative", "Only one paragraph."),
])
def test_new_publication_rejects_incomplete_chapters_but_legacy_data_remains_readable(tmp_path, field, value):
    (tmp_path / "data").mkdir()
    (tmp_path / "data/books.json").write_text('[{"id":"OL88800W"}]')
    source = TOOLS.parent / "guides/the-machine-stops.en.json"
    legacy = deepcopy(json.loads(source.read_bytes()))
    legacy["chapters"][0].pop("keywordExplanations", None)
    legacy["chapters"][0][field] = value
    # Blank text was never valid, even for a previously saved guide.
    if field != "keywordExplanations" and (not isinstance(value, list) or all(item.strip() for item in value)):
        assert guide.validate(legacy) is legacy
    with pytest.raises(ValueError):
        guide.publish(legacy, tmp_path)
    assert not (tmp_path / "data/guides.json").exists()


@pytest.mark.parametrize(("language", "brand"), [
    ("zh-Hans", "澜阅书单"),
    ("zh-Hant", "瀾閱書單"),
    ("en", "LanRead Booklists"),
    ("ja", "LanRead 読書リスト"),
    ("ko", "LanRead 추천 도서"),
    ("hi", "LanRead पुस्तक सूची"),
])
def test_interface_language_reaches_html_feeds_and_reading_without_changing_an_explicit_edition(language, brand):
    suffix = "" if language == "zh-Hans" else "." + language
    with TestClient(site) as client:
        guide_page = client.get("/", params={"ui": language, "book": "OL3267304W", "read": 3})
        assert guide_page.headers["Content-Language"] == language
        assert f'<html lang="{language}">' in guide_page.text
        assert brand in guide_page.text
        assert f'class="brand" href="?ui={language}"' in guide_page.text
        assert f'href="?ui={language}&amp;book=OL3267304W&amp;read=3" aria-current="true" data-site-language' in guide_page.text
        official_prefix = {"zh-Hans": "/zh", "zh-Hant": "/zh-hant", "en": ""}.get(language, f"/{language}")
        assert f'href="https://lanread.top{official_prefix}/" data-lanread-path="/"' in guide_page.text
        assert f'href="./manifest{suffix}.webmanifest"' in guide_page.text
        release = client.get("/data/guides.json").json()["OL3267304W"]
        guide = client.get(f"/data/guides/{release[language]}.json").json()
        chapter_title = escape(guide["chapters"][2]["chapterTitle"])
        assert f'<h2 lang="{language}">{chapter_title}</h2>' in guide_page.text

        same_chapter = client.get("/", params={"ui": language, "book": "OL3267304W", "lang": "en", "read": 3})
        english_guide = client.get(f"/data/guides/{release['en']}.json").json()
        assert english_guide["language"] == "en"
        english_title = escape(english_guide["chapters"][2]["chapterTitle"])
        assert f'<h2 lang="en">{english_title}</h2>' in same_chapter.text
        assert same_chapter.headers["Content-Language"] == language
        # The reader can keep English text under any UI. Search links must refer
        # to the matching edition, including reciprocal links to the other texts.
        chapter_query = "?ui={0}&amp;book=OL3267304W&amp;lang={0}&amp;read=3"
        for edition in release:
            alternate = f'hreflang="{edition}" href="https://lanread.top/discover/{chapter_query.format(edition)}"'
            assert alternate in guide_page.text
            assert alternate in same_chapter.text
        assert f'rel="canonical" href="https://lanread.top/discover/{chapter_query.format("en")}"' in same_chapter.text
        assert f'rel="canonical" href="https://lanread.top/discover/{chapter_query.format(language)}"' in guide_page.text
        manifest = client.get(f"/manifest{suffix}.webmanifest").json()
        assert (manifest["lang"], manifest["name"], manifest["start_url"]) == (language, brand, f"./?ui={language}")
        channel = ElementTree.fromstring(client.get(f"/feed{suffix}.xml").content).find("channel")
        assert channel.findtext("language") == language
        assert brand in channel.findtext("title")


def test_map_includes_every_work_and_only_real_discussion_links():
    data = ROOT / "data"
    books = json.loads((data / "books.json").read_bytes())
    related = json.loads((data / "co-index.json").read_bytes())
    layout = json.loads((data / "map.json").read_bytes())
    assert layout == build_map(books, related)
    nodes = layout["nodes"]
    ids = {book["id"] for book in books}
    assert len(nodes) == len(ids) == len({(x, y) for _, x, y, _ in nodes})
    assert {node[0] for node in nodes} == ids
    assert {node[3] for node in nodes} == {1, 2, 4, 8}
    assert all(0 < x < 1000 and 0 < y < 1000 for _, x, y, _ in nodes)
    expected = {frozenset((a, b)) for a in related for b in related[a] if a in ids and b in ids and a != b}
    actual = {frozenset((nodes[a][0], nodes[b][0])) for a, b in layout["edges"]}
    assert actual == expected
    assert len(actual) == len(layout["edges"])


def test_book_metadata_and_discussion_shards_cover_the_catalog():
    data = ROOT / "data"
    expected = {b["id"] for b in json.loads((data / "books.json").read_bytes())}
    all_records, with_examples = set(), set()
    for n in range(100):
        filename = f"{n:02d}.json"
        books = json.loads((data / "records" / filename).read_bytes())
        ids = {b["id"] for b in books}
        assert not all_records.intersection(ids)
        assert all(int(key[2:-1]) % 100 == n for key in ids)
        all_records.update(ids)
        context = json.loads((data / "context" / filename).read_bytes())
        assert set(context) == ids
        for entry in context.values():
            bibliography = entry["bibliography"]
            if "isbn" in bibliography:
                assert valid_isbn(bibliography["isbn"])
            assert all(len(row) == 5 and all(isinstance(val, int) and val >= 0 for val in row) for row in entry["years"])
            assert set(entry["related"]) <= expected
            assert all(row[0] > 0 and row[3] in {"r", "n", "c"} for row in entry["citations"])
        examples = json.loads((data / "discussions" / filename).read_bytes())
        assert set(examples) <= ids
        assert all(0 < len(rows) <= 4 for rows in examples.values())
        with_examples.update(examples)
    assert all_records == expected
    source = json.loads((data / "discussions/source.json").read_bytes())
    assert len(with_examples) == source["worksWithExamples"]


def test_book_profile_keeps_first_publication_separate_from_the_catalog_edition():
    with TestClient(site) as client:
        html = client.get("/", params={"book": "OL3267304W", "ui": "en"}).text
        assert "./covers/OL3267304W.webp" in html
        assert "<dt>First published</dt><dd>1985</dd>" in html
        assert "The MIT Press · 1996 · 688 pages" in html
        assert "9780262510875" in html
        assert "About the book" in html


@pytest.mark.parametrize("material", [
    "epub", "json", "toc", "title", "unknown", "missing_explanations", "wrong_term",
    "repeated_term", "repeated_explanation", "self_definition",
])
def test_generate_through_local_model_then_read_published_chapters(tmp_path, material):
    source = tmp_path / "edition.epub"
    with ZipFile(source, "w") as z:
        z.writestr("META-INF/container.xml", '<container><rootfiles><rootfile full-path="OPS/book.opf"/></rootfiles></container>')
        z.writestr("OPS/book.opf", '<package><manifest><item id="toc" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/><item id="s" href="s.xhtml" media-type="application/xhtml+xml"/></manifest><spine><itemref idref="s"/></spine></package>')
        z.writestr("OPS/nav.xhtml", '<html><body><nav role="doc-toc"><ol><li><a href="s.xhtml#a">Morning</a></li><li><a href="s.xhtml#b">Evening</a></li></ol></nav></body></html>')
        z.writestr("OPS/s.xhtml", '<html><body><section id="a"><p>Sunrise</p></section><section id="b"><p>Sunset</p></section></body></html>')

    if material in {"json", "toc", "title"}:
        source = tmp_path / "edition.json"
        entries = [
            {"title": "Morning", "text": "Sunrise"},
            {"title": "Evening", "text": "Sunset"},
        ]
        if material == "toc":
            entries = [{"title": entry["title"], "text": ""} for entry in entries]
        elif material == "title":
            entries = []
        source.write_text(json.dumps({"chapters": entries}))
    overview = tmp_path / "overview.json"
    overview.write_text(json.dumps({
        "summary": "A quick guide.", "keyPoints": ["First light, then night."],
        "sourceURL": "https://example.org/guide", "attribution": "Test author",
    }))
    meanings = {
        "dawn": "The day begins when the first light appears.",
        "horizon": "The sun first appears along this line.",
        "dusk": "The last light fades before night falls.",
    }
    calls = []

    class Model(BaseHTTPRequestHandler):
        def do_POST(self):
            assert self.path == "/v1/chat/completions"
            req = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
            prompt = req["messages"][1]["content"]
            calls.append(prompt)
            reply = {
                "aiNarrative": "The sun appears.\n\nBirds wake up.\n\nThe day ends.",
                "keySentences": ["First light.", "The sun rises.", "The sun sets."],
                "keywords": list(meanings), "keywordExplanations": meanings.copy(),
                "inspectionQuestions": ["Who wakes up?", "Where is the sun?"],
                "estimatedMinutes": 3,
            }
            if material == "unknown":
                reply = {"unavailable": True}
            elif material == "missing_explanations":
                reply.pop("keywordExplanations")
            elif material == "wrong_term":
                explanations = reply["keywordExplanations"]
                explanations["noon"] = explanations.pop("dusk")
            elif material == "repeated_term":
                reply["keywords"].append("dawn")
            elif material == "repeated_explanation":
                reply["keywordExplanations"]["dusk"] = meanings["dawn"].upper()
            elif material == "self_definition":
                reply["keywordExplanations"]["dawn"] = " DAWN "
            body = json.dumps({"choices": [{"message": {"content": json.dumps(reply)}}]}).encode()
            self.send_response(200)
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *args):
            pass

    server = ThreadingHTTPServer(("127.0.0.1", 0), Model)
    thread = Thread(target=server.serve_forever, daemon=True)
    thread.start()
    draft = tmp_path / "draft.json"
    args = SimpleNamespace(endpoint=f"http://127.0.0.1:{server.server_port}/v1", language="en",
        model="contract-test", chunk_chars=10000, source=source, overview=overview, title=None, work="OL88800W",
        edition="Test edition", output=draft, timeout=5)
    errors = {
        "unknown": "could not identify",
        "missing_explanations": "omitted keyword",
        "wrong_term": "each keyword",
        "repeated_term": "appear twice",
        "repeated_explanation": "distinct explanation",
        "self_definition": "explain itself",
    }
    try:
        if material in {"title", "toc"}:
            # A title or table of contents alone is no longer a valid source.
            with pytest.raises(ValueError):
                guide.generate(args)
            assert calls == [] and not draft.exists()
            return
        if material in errors:
            with pytest.raises(ValueError, match=errors[material]):
                guide.generate(args)
        else:
            guide.generate(args)
    finally:
        server.shutdown()
        thread.join()
        server.server_close()
    if material in errors:
        assert calls and not draft.exists()
        return
    assert len(calls) == 2
    assert all("keywordExplanations" in prompt for prompt in calls)
    assert "Sunrise" in calls[0] and "Sunset" not in calls[0]
    assert "Sunset" in calls[1] and "Sunrise" not in calls[1]
    root = tmp_path / "site"
    (root / "data").mkdir(parents=True)
    (root / "data/books.json").write_text('[{"id":"OL88800W"}]')
    digest = run([sys.executable, str(TOOLS / "guide.py"), "publish", str(draft), "--site", str(root)],
                 text=True, capture_output=True, check=True).stdout.strip()
    published = json.loads((root / "data/guides" / (digest + ".json")).read_bytes())
    assert published["summary"] == "A quick guide.\n\nTest author https://example.org/guide"
    assert published["keyPoints"] == ["First light, then night."]
    assert all(chapter["keywordExplanations"] == meanings for chapter in published["chapters"])
    assert [c["chapterTitle"] for c in published["chapters"]] == ["Morning", "Evening"]
    assert not any(s in json.dumps(published) for s in ("Sunrise", "Sunset"))
    assert json.loads((root / "data/guides.json").read_bytes())["OL88800W"]["en"] == digest
