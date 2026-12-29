"""Check the guide catalog against local sitemaps and optional live XML snapshots."""

import argparse
import hashlib
import json
from collections import Counter
from pathlib import Path
import sys
from xml.etree import ElementTree

from starlette.requests import Request

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from app import discovery  # noqa: E402


def locations(xml):
    root = ElementTree.fromstring(xml)
    urls = [item.text for item in root.findall("{*}url/{*}loc")]
    if not urls or len(urls) != len(set(urls)):
        raise ValueError("Empty or duplicate sitemap entries")
    if len(urls) > 50000 or len(xml) > 50 * 1024 * 1024:
        raise ValueError("Split this sitemap before publishing")
    return urls


def audit(snapshot=None, snapshot_2=None):
    if snapshot_2 and not snapshot:
        raise ValueError("--snapshot-2 requires --snapshot")
    origin = discovery._site_origin()
    data = discovery.ROOT / "data"
    catalog = discovery.catalog((data / "books.json").stat().st_mtime_ns)
    manifest = discovery.dataset("guides.json")
    shards = {}
    for name in ("sitemap-guides.xml", "sitemap-guides-2.xml"):
        request = Request({"type": "http", "method": "GET", "path": f"/discover/{name}", "headers": []})
        shards[name] = set(locations(discovery.sitemap_guides(request).body))
    shard_counts = {name: len(urls) for name, urls in shards.items()}
    urls = set().union(*shards.values())
    if len(urls) != sum(shard_counts.values()):
        raise ValueError("Duplicate guide URLs across sitemaps")

    if snapshot:
        live = set(locations(snapshot.read_bytes()))
        # A single file may also be a complete sitemap from before the split.
        if live != shards["sitemap-guides.xml"] and (snapshot_2 or live != urls):
            raise ValueError("Live and locally generated guide URLs differ in sitemap-guides.xml")
    if snapshot_2 and set(locations(snapshot_2.read_bytes())) != shards["sitemap-guides-2.xml"]:
        raise ValueError("Live and locally generated guide URLs differ in sitemap-guides-2.xml")

    expected = set()
    titles = Counter()
    descriptions = Counter()
    counts = Counter()
    for work, versions in manifest.items():
        book = catalog[work]
        editions = {}
        for lang, digest in versions.items():
            if not discovery.DIGEST.fullmatch(digest):
                raise ValueError(f"Invalid guide digest for {work}/{lang}")
            raw = (data / "guides" / f"{digest}.json").read_bytes()
            guide = json.loads(raw)
            if hashlib.sha256(raw).hexdigest() != digest or (guide["workID"], guide["language"]) != (work, lang):
                raise ValueError(f"Incorrect guide identity for {work}/{lang}")
            if not guide["chapters"]:
                raise ValueError(f"No chapters for {work}/{lang}")
            editions[lang] = guide["chapters"]
            expected.add(f"{origin}/discover/?ui={lang}&book={work}")
            counts["editions"] += 1
        for lang, chapters in editions.items():
            name = discovery.book_title(book, lang)
            brand = discovery.locales()[lang]["siteName"]
            for index, chapter in enumerate(chapters, 1):
                params = {"book": work, "lang": lang, "read": str(index)}
                alternates = discovery.localized_discover_urls(origin, params)
                targets = {
                    code: f"{origin}/discover/?ui={code}&book={work}&lang={code}&read={index}"
                    for code, contents in editions.items() if len(contents) >= index
                }
                counts["cross_language_links"] += len(targets) - 1
                if "en" in targets:
                    targets["x-default"] = targets["en"]
                if alternates != targets:
                    raise ValueError(f"Incorrect alternates for {work}/{lang}/{index}")
                expected.add(targets[lang])
                if not chapter["chapterTitle"].strip() or not chapter["aiNarrative"].strip():
                    raise ValueError(f"Missing chapter content for {work}/{lang}/{index}")
                titles[lang, f'{chapter["chapterTitle"]} · {name} · {brand}'] += 1
                descriptions[lang, discovery._trim_text(chapter["aiNarrative"])] += 1
                counts["chapters"] += 1
    if expected != urls:
        raise ValueError("Sitemap and published guide inventory differ")
    return {
        "origin": origin,
        "live_snapshot_checked": bool(snapshot),
        "snapshot_files_checked": sum(bool(path) for path in (snapshot, snapshot_2)),
        "works": len(manifest),
        "urls": len(urls),
        "urls_by_sitemap": shard_counts,
        "remaining_urls_before_split": 50000 - max(shard_counts.values()),
        "extra_identical_titles": counts["chapters"] - len(titles),
        "extra_identical_descriptions": counts["chapters"] - len(descriptions),
        **counts,
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--snapshot", type=Path, help="Uncompressed sitemap-guides.xml (first shard or legacy sitemap)")
    parser.add_argument("--snapshot-2", type=Path, help="Also verify the uncompressed sitemap-guides-2.xml")
    args = parser.parse_args()
    print(json.dumps(audit(args.snapshot, args.snapshot_2), indent=2))
