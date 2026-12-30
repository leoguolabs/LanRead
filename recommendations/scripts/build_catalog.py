"""Build the distributable book index from the public Hacker Books snapshot."""
import argparse
import hashlib
import json
import math
from pathlib import Path
from urllib.request import urlopen
from urllib.parse import urlencode
from xml.etree import ElementTree as ET

from build_book_map import build_map
from traditional_chinese import add_guide_title, localize_book

ROOT = Path(__file__).resolve().parents[1]
SITE = ROOT.parent / "server/app/static/discover"
SOURCE = "https://hackerbooks.qiaomu.ai/data/"


def packed(value):
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"), allow_nan=False).encode()


def write_json(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(packed(value))


def published_traditional_titles(directory):
    """Use published editions only. Drafts may change before publication."""
    manifest = directory / "guides.json"
    if not manifest.is_file():
        return {}
    titles = {}
    for work, editions in json.loads(manifest.read_bytes()).items():
        digest = editions.get("zh-Hant")
        if not digest:
            continue
        guide = json.loads((directory / "guides" / f"{digest}.json").read_bytes())
        if guide["workID"] != work or guide["language"] != "zh-Hant":
            raise ValueError(f"Incorrect Traditional Chinese edition for {work}")
        titles[work] = guide["title"]
    return titles


def load_source(cache, name):
    file = cache / (name + ".json")
    if not file.exists():
        with urlopen(SOURCE + name + ".json", timeout=120) as response:
            data = response.read()
        json.loads(data)
        file.write_bytes(data)
    return json.loads(file.read_bytes())


def subscription_files(site, base, catalog, date):
    site.mkdir(parents=True, exist_ok=True)
    base = base.rstrip("/") + "/"
    languages = {file.stem: json.loads(file.read_bytes()) for file in sorted((SITE / "locales").glob("*.json"))}

    def url(**params):
        return base + "?" + urlencode(params)

    urls = ET.Element("urlset", xmlns="http://www.sitemaps.org/schemas/sitemap/0.9")
    counts = {}
    lists = ("quarterly", "annual", "ready", "best", "recommended", "rising", "trends", "map")
    locations = [base] + [url(ui="zh-Hans", view=view) for view in lists]
    for language in languages:
        if language == "zh-Hans":
            continue
        locations.append(url(ui=language))
        locations.extend(url(ui=language, view=view) for view in lists)

    # Tier-1 static sitemap fallback: published guides (all languages) + top 2,000 high-signal books (en + both Chinese scripts)
    guides_file = site / "data/guides.json"
    published_guides = json.loads(guides_file.read_bytes()) if guides_file.is_file() else {}
    for work, versions in sorted(published_guides.items()):
        for lang in sorted(versions):
            locations.append(url(ui=lang, book=work))

    tier1_added = 0
    for b in catalog:
        for author in b["authors"]:
            counts[author] = counts.get(author, 0) + 1
        if b["id"] in published_guides:
            continue
        if tier1_added < 2000 and (b.get("recommendations", 0) >= 10 or b.get("mentions", 0) >= 5):
            locations.append(url(ui="en", book=b["id"]))
            locations.append(url(ui="zh-Hans", book=b["id"]))
            locations.append(url(ui="zh-Hant", book=b["id"]))
            tier1_added += 1

    for a in sorted(counts, key=counts.get, reverse=True)[:300]:
        if counts[a] >= 2:
            locations.append(url(ui="en", author=a))
            locations.append(url(ui="zh-Hans", author=a))
            locations.append(url(ui="zh-Hant", author=a))

    for location in locations:
        entry = ET.SubElement(urls, "url")
        ET.SubElement(entry, "loc").text = location
        ET.SubElement(entry, "lastmod").text = date
    ET.ElementTree(urls).write(site / "sitemap.xml", encoding="utf-8", xml_declaration=True)

    rising = sorted((b for b in catalog if b["mentions"] >= 5 and b.get("rise", 0) > 0),
                    key=lambda b: (-b["rise"] * math.log(b["mentions"]), b["id"]))[:40]
    for language, copy in languages.items():
        rss = ET.Element("rss", version="2.0")
        channel = ET.SubElement(rss, "channel")
        for tag, value in (
            ("title", copy["feedTitle"]),
            ("link", url(ui=language, view="rising")),
            ("description", copy["feedDescription"].format(date=date)),
            ("language", language),
        ):
            ET.SubElement(channel, tag).text = value
        for book in rising:
            item = ET.SubElement(channel, "item")
            title_key = {"zh-Hans": "zh", "zh-Hant": "zhHant"}.get(language, "title")
            title = book.get(title_key) or book["title"]
            counts = copy["recommendationCounts"].format(recommended=book["recommendations"], readers=book["readers"])
            href = url(ui=language, book=book["id"])
            # Keep the historical RSS identity so existing subscribers do not see duplicate items.
            guid = href.replace("https://lanread.top/", "https://isla-reader.top/", 1)
            for tag, value in (("title", title), ("link", href), ("guid", guid), ("description", counts)):
                ET.SubElement(item, tag).text = value
        suffix = "" if language == "zh-Hans" else "." + language
        ET.ElementTree(rss).write(site / f"feed{suffix}.xml", encoding="utf-8", xml_declaration=True)
        manifest = {
            "id": "./",
            "name": copy["siteName"],
            "short_name": copy["siteName"],
            "description": copy["siteDescription"],
            "lang": language,
            "start_url": "./?" + urlencode({"ui": language}),
            "scope": "./",
            "display": "standalone",
            "background_color": "#0a0f18",
            "theme_color": "#0a0f18",
            "icons": [
                {"src": f"./icon-{size}.png", "sizes": f"{size}x{size}", "type": "image/png", "purpose": "any"}
                for size in (192, 512)
            ],
        }
        (site / f"manifest{suffix}.webmanifest").write_text(
            json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
        )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cache", type=Path, required=True, help="Use an empty directory for a new upstream snapshot")
    parser.add_argument("--output", type=Path, default=SITE / "data")
    parser.add_argument("--base-url", default="https://lanread.top/discover/")
    args = parser.parse_args()
    args.cache.mkdir(parents=True, exist_ok=True)
    load = lambda name: load_source(args.cache, name)
    meta, topics, books = load("meta"), load("topics"), load("books")
    pinyin = load("py-index")
    if len({b["id"] for b in books}) != len(books) or len(books) != meta["n_books"]:
        raise ValueError("Index count and source manifest disagree")
    guide_titles = published_traditional_titles(SITE / "data")
    reviewed_titles = json.loads((ROOT / "catalog-titles.json").read_bytes())
    catalog = []
    for b in books:
        row = dict(id=b["id"], title=b["t"], authors=b.get("a", []), topics=b["tp"],
                   mentions=b["n"], readers=b["u"], recommendations=b.get("ru", 0),
                   critics=b.get("cu", 0), first=b["f"], last=b["l"])
        for key, source in [("zh", "tz"), ("subtitle", "sz"), ("year", "y"), ("score", "q"),
                            ("recent", "lr"), ("rise", "r"), ("change", "dr"), ("cover", "c")]:
            if source in b:
                row[key] = b[source]
        aliases = b.get("k", []) + pinyin.get(b["id"], [])
        if aliases:
            row["aliases"] = aliases
        reviewed = reviewed_titles.get(row["id"], {})
        if reviewed.get("zh"):
            row["zh"] = reviewed["zh"]
        localize_book(row, guide_titles.get(row["id"]))
        for title in reviewed.get("aliases", []):
            add_guide_title(row, title)
        catalog.append(row)
    catalog.sort(key=lambda b: (-b["recommendations"], -b["readers"], b["id"]))
    out = args.output
    write_json(out / "books.json", catalog)
    featured = catalog[:600]
    for work in ("OL88800W", "OL3267304W"):
        if not any(b["id"] == work for b in featured):
            featured.append(next(b for b in catalog if b["id"] == work))
    write_json(out / "featured.json", featured)
    partitions = [[] for _ in range(100)]
    for book in catalog:
        partitions[int(book["id"][2:-1]) % 100].append(book)
    for number, records in enumerate(partitions):
        write_json(out / "records" / f"{number:02d}.json", records)
    # iOS compares this manifest with its bundled search index before using it.
    write_json(out / "catalog.json", {"version": 1, "date": meta["generated"], "count": len(catalog),
               "booksSHA256": hashlib.sha256((out / "books.json").read_bytes()).hexdigest(),
               "mentions": meta["n_mentions"], "topics": topics, "lastYear": meta["last_year"]})
    related = load("co-index")
    write_json(out / "co-index.json", related)
    write_json(out / "map.json", build_map(catalog, related))
    for name in ("trends", "topic-years"):
        write_json(out / (name + ".json"), load(name))
    paths = {slug: {level: [b["id"] for b in group] for level, group in tiers.items()}
             for slug, tiers in load("paths").items()}
    write_json(out / "paths.json", paths)
    subscription_files(out.parent, args.base_url, catalog, meta["generated"])
    print(f"{len(catalog):,} books · snapshot {meta['generated']} · {(out / 'books.json').stat().st_size:,} index bytes")


if __name__ == "__main__":
    main()
