"""Journal accepts only reviewed metadata, including during upstream failures."""
import asyncio
from datetime import date
import json
from urllib.parse import urlsplit
from xml.etree import ElementTree as XML

import httpx
import pytest
from starlette.testclient import TestClient

from app import journal
from app.discovery import site


def sources():
    return json.loads(journal.CATALOG.read_bytes())["sources"]


def test_bundled_journal_is_attributed_and_links_only():
    publications = sources()
    assert len({s["id"] for s in publications}) == len(publications)
    assert {"history", "humanities", "art", "science", "technology"} <= {s["topic"] for s in publications}
    for source in publications:
        assert source["name"] and source["author"] and source["articles"]
        assert source["kind"] in {"newsletter", "blog"}
        assert date.fromisoformat(source["verifiedOn"])
        assert source["evidenceURL"].startswith("https://")
        assert urlsplit(source["url"]).scheme == "https"
        if "feedURL" in source:
            assert source["feedURL"] == journal.FEEDS[source["id"]]
            assert source["licenseURL"] == "https://creativecommons.org/licenses/by/4.0/"
        if "ratingPercent" in source:
            assert 0 <= source["ratingPercent"] <= 100 and source["ratingCount"] >= 100
        links = set()
        for article in source["articles"]:
            assert set(article) <= {"title", "url", "publishedOn", "popularURL"}
            assert article["title"] and article["url"] not in links
            url = urlsplit(article["url"])
            assert url.scheme == "https" and not url.username and not url.port
            assert url.hostname.removeprefix("www.") == urlsplit(source["url"]).hostname.removeprefix("www.")
            if "popularURL" in article:
                evidence = urlsplit(article["popularURL"])
                assert evidence.scheme == "https" and evidence.hostname == url.hostname
            if "publishedOn" in article:
                assert date.fromisoformat(article["publishedOn"])
            links.add(article["url"])


def test_atom_discards_coauthors_offsite_links_duplicates_and_bodies():
    source = next(s for s in sources() if s["id"] == "our-world-in-data")
    author = f'<author><name>{source["author"]}</name></author>'
    url = "https://ourworldindata.org/example"

    def entry(link, authors):
        return (f'<entry><title>Example &amp; more</title>{authors}<link href="{link}"/>'
                '<updated>2026-01-10T00:00:00Z</updated><content>Private</content></entry>')

    entries = [entry(url, author), entry(url, author), entry(url + "2", author + author),
               entry(url + "3", ""), entry("https://ourworldindata.org.other.test/", author),
               entry("https://ourworldindata.org@other.test/", author)]
    raw = ('<feed xmlns="http://www.w3.org/2005/Atom">' + "".join(entries) + "</feed>").encode()
    assert journal.feed_articles(source, raw) == [
        {"title": "Example & more", "url": url, "publishedOn": "2026-01-10"}
    ]


def test_rss_requires_license_notice_and_rejects_dtd():
    source = next(s for s in sources() if s["id"] == "pluralistic")
    raw = b"""<rss xmlns:dc="http://purl.org/dc/elements/1.1/"><channel><item>
      <dc:creator>Cory Doctorow</dc:creator><title>Example</title><link>https://pluralistic.net/example/</link>
      <pubDate>Thu, 01 Jan 2026 00:00:00 GMT</pubDate>
      <description>This work is licensed under a Creative Commons Attribution 4.0 license</description>
    </item></channel></rss>"""
    assert journal.feed_articles(source, raw)[0]["publishedOn"] == "2026-01-01"
    assert not journal.feed_articles(source, raw.replace(b"Attribution", b"Restricted"))
    assert not journal.feed_articles(source, raw.replace(b"Example", b"Serialized fiction"))
    with pytest.raises((ValueError, XML.ParseError)):
        journal.feed_articles(source, b'<!DOCTYPE rss SYSTEM "example.dtd">' + raw)


def test_catalog_keeps_curated_picks_during_failures_and_caches(monkeypatch):
    calls = []
    monkeypatch.setattr(journal, "_cache", {})
    monkeypatch.setattr(journal, "_refresh_lock", asyncio.Lock())

    async def download(client, source):
        calls.append(source["id"])
        if source["id"] == "pluralistic":
            raise httpx.ReadTimeout("Not available")
        return [source["articles"][0], {"title": "New", "url": "https://ourworldindata.org/new"}]

    monkeypatch.setattr(journal, "download", download)
    client = TestClient(site)
    response = client.get("/api/v1/journal?feedURL=https://example.invalid/")
    assert response.status_code == 200
    assert client.get("/api/v1/journal").json() == response.json()
    assert sorted(calls) == sorted(journal.FEEDS)
    for original, updated in zip(sources(), response.json()["sources"], strict=True):
        if original["id"] == "our-world-in-data":
            assert updated["articles"] == original["articles"] + [{"title": "New", "url": "https://ourworldindata.org/new"}]
        else:
            assert original == updated


def test_withdrawal_also_blocks_cached_feed_links(monkeypatch, tmp_path):
    source = next(s for s in sources() if s["id"] == "our-world-in-data")
    article = {"title": "Removed", "url": "https://ourworldindata.org/no-longer-available"}
    source["withdrawnURLs"] = [article["url"]]
    path = tmp_path / "catalog.json"
    path.write_text(json.dumps({"sources": [source]}))
    monkeypatch.setattr(journal, "CATALOG", path)
    monkeypatch.setattr(journal, "_cache", {source["id"]: (float("inf"), [article])})
    result = TestClient(site).get("/api/v1/journal").json()["sources"]
    assert result == [source]


def test_unreviewed_or_unlicensed_feeds_make_no_outbound_requests(monkeypatch, tmp_path):
    first, second = [s for s in sources() if "feedURL" in s]
    first["feedURL"] = "https://example.invalid/feed/"
    second.pop("licenseURL")
    path = tmp_path / "catalog.json"
    path.write_text(json.dumps({"sources": [first, second]}))
    monkeypatch.setattr(journal, "CATALOG", path)
    monkeypatch.setattr(journal, "_cache", {})

    async def unexpected_request(*args):
        pytest.fail("Unreviewed feed was requested")

    monkeypatch.setattr(journal, "download", unexpected_request)
    assert TestClient(site).get("/api/v1/journal").json()["sources"] == [first, second]


def test_inflight_refresh_serves_the_last_catalog_without_waiting(monkeypatch):
    previous = {"title": "Earlier", "url": "https://ourworldindata.org/earlier"}
    current = {"title": "New", "url": "https://ourworldindata.org/new"}
    cache = {"our-world-in-data": (0, [previous])}
    monkeypatch.setattr(journal, "_cache", cache)
    monkeypatch.setattr(journal, "_refresh_lock", asyncio.Lock())
    calls = []

    async def run():
        refreshing = asyncio.Event()
        resume = asyncio.Event()

        async def download(client, source):
            calls.append(source["id"])
            refreshing.set()
            await resume.wait()
            return [current] if source["id"] == "our-world-in-data" else []

        monkeypatch.setattr(journal, "download", download)
        first = asyncio.create_task(journal.journal(None))
        await asyncio.wait_for(refreshing.wait(), timeout=10)
        try:
            second = await asyncio.wait_for(journal.journal(None), timeout=2)
        finally:
            resume.set()
        updated = await first

        def articles(response, key):
            return next(s["articles"] for s in json.loads(response.body)["sources"] if s["id"] == key)

        assert previous in articles(second, "our-world-in-data")
        assert current in articles(updated, "our-world-in-data")
        assert articles(second, "pluralistic") == articles(updated, "pluralistic")
        assert sorted(calls) == sorted(journal.FEEDS)

    asyncio.run(run())
