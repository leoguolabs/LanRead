"""Journal metadata. Only the reviewed feeds below may make outbound requests."""
import asyncio
from datetime import datetime, timezone
from email.utils import parsedate_to_datetime
from html import unescape
import json
import logging
from pathlib import Path
import re
from time import monotonic
from urllib.parse import urlsplit
from xml.etree import ElementTree as XML

import httpx
from starlette.responses import JSONResponse

CATALOG = Path(__file__).with_name("JournalCatalog.json")
FEEDS = {
    "pluralistic": "https://pluralistic.net/feed/",
    "our-world-in-data": "https://ourworldindata.org/atom.xml",
}
MAX_BYTES = 3_000_000
ATOM = "{http://www.w3.org/2005/Atom}"
CREATOR = "{http://purl.org/dc/elements/1.1/}creator"
logger = logging.getLogger(__name__)


class FeedTree(XML.TreeBuilder):
    def doctype(self, name, pubid, system):
        raise ValueError("Feed DTDs are not accepted")


def feed_articles(source: dict, raw: bytes) -> list[dict]:
    """Keep only original, single-author links. Never return HTML or feed bodies."""
    root = XML.fromstring(raw, parser=XML.XMLParser(target=FeedTree()))
    atom = root.tag == ATOM + "feed"
    items = root.findall(ATOM + "entry" if atom else "channel/item")
    host = urlsplit(source["url"]).hostname
    articles = []
    seen = set()
    for item in items[:50]:
        if atom:
            authors = [node.text for node in item.findall(f"{ATOM}author/{ATOM}name")]
            title = item.findtext(ATOM + "title", "")
            url = next((link.get("href", "") for link in item.findall(ATOM + "link")
                        if link.get("rel", "alternate") == "alternate"), "")
            stamp = item.findtext(ATOM + "published") or item.findtext(ATOM + "updated", "")
        else:
            authors = [node.text for node in item.findall(CREATOR)]
            title = item.findtext("title", "")
            url = item.findtext("link", "")
            stamp = item.findtext("pubDate", "")
        if authors != [source["author"]]:
            continue

        title = " ".join(unescape(title).split())
        if not title or len(title) > 500 or "<" in title or ">" in title:
            continue
        if source["id"] == "pluralistic":
            # Skip serial fiction and items without the publisher's reuse notice.
            if "is licensed under a Creative Commons Attribution 4.0 license" not in "".join(item.itertext()):
                continue
            if re.search(r"\b(serialized|fiction|podcast|audiobook)\b", title, re.I):
                continue
        try:
            if not url.startswith(f"https://{host}/") or len(url) > 2048 or url in seen:
                continue
            if urlsplit(url).query or urlsplit(url).fragment or re.search(r"[\s\\\x00-\x1f]", url):
                continue
            published = datetime.fromisoformat(stamp) if atom else parsedate_to_datetime(stamp)
            day = published.date()
        except (TypeError, ValueError, OverflowError):
            continue
        if day > datetime.now(timezone.utc).date():
            continue
        articles.append({"title": title, "url": url, "publishedOn": day.isoformat()})
        seen.add(url)
    return sorted(articles, key=lambda article: article["publishedOn"], reverse=True)[:5]


async def download(client: httpx.AsyncClient, source: dict) -> list[dict]:
    async with asyncio.timeout(6):
        async with client.stream("GET", FEEDS[source["id"]], headers={"Accept-Encoding": "identity"}) as response:
            response.raise_for_status()
            if response.headers.get("content-encoding", "identity") != "identity":
                raise ValueError("Unexpected feed encoding")
            body = bytearray()
            async for chunk in response.aiter_bytes():
                if len(body) + len(chunk) > MAX_BYTES:
                    raise ValueError("Feed too large")
                body.extend(chunk)
    return feed_articles(source, bytes(body))


# Per worker. A failed upstream cannot remove curated links or block other publishers.
_cache: dict[str, tuple[float, list[dict]]] = {}
_refresh_lock = asyncio.Lock()


async def refresh_source(client: httpx.AsyncClient, source: dict) -> None:
    key = source["id"]
    previous = _cache.get(key, (0, []))[1]
    try:
        articles = await download(client, source)
        _cache[key] = (monotonic() + 3600, articles)
    except (httpx.HTTPError, TimeoutError, XML.ParseError, ValueError, LookupError) as exc:
        logger.warning("Journal feed %s unavailable (%s)", key, type(exc).__name__)
        _cache[key] = (monotonic() + 600, previous)


async def journal(request):
    catalog = json.loads(CATALOG.read_bytes())
    sources = catalog["sources"]
    reviewed = [
        source for source in sources
        if source["id"] in FEEDS and source.get("feedURL") == FEEDS[source["id"]]
        and source.get("licenseURL") == "https://creativecommons.org/licenses/by/4.0/"
    ]
    # While a refresh is in flight, serve the previous snapshot or the bundled links.
    due = [s for s in reviewed if _cache.get(s["id"], (0, []))[0] <= monotonic()]
    if due and not _refresh_lock.locked():
        async with _refresh_lock:
            async with httpx.AsyncClient(follow_redirects=False, timeout=4,
                                         headers={"User-Agent": "LanRead-Journal/1.0"}) as client:
                await asyncio.gather(*(refresh_source(client, source) for source in due))
    for source in reviewed:
        latest = _cache.get(source["id"], (0, []))[1]
        curated = source["articles"]
        known = {a["url"] for a in curated}
        source["articles"] = curated + [article for article in latest if article["url"] not in known]
    # Withdrawals must also cover articles cached before a complaint.
    for source in sources:
        withdrawn = set(source.get("withdrawnURLs", []))
        source["articles"] = [item for item in source["articles"] if item["url"] not in withdrawn]
    catalog["sources"] = [source for source in sources if source["articles"]]
    return JSONResponse(catalog, headers={"Cache-Control": "public, max-age=600"})
