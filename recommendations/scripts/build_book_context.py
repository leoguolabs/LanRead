"""Build compact, independently hosted per-work discussion and year records."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from html import unescape
import json
from pathlib import Path
import re
import time

import httpx

from traditional_chinese import localize_bibliography
from build_catalog import ROOT, SITE, SOURCE, write_json


def summary_text(value):
    # Catalog descriptions mix plain text, formatted HTML and Markdown links.
    text = re.sub(r"</?(?:p|div|blockquote|br|li|ul|ol|h[1-6]|dl|dt|dd)\b[^>]*>", "\n", value, flags=re.I)
    text = re.sub(r"</?(?:a|b|strong|i|em|span|u|sub|sup|font)\b[^>]*>", "", text, flags=re.I)
    text = re.sub(r"\[([^\]\n]+)\]\(https?://[^)\s]+\)", r"\1", text)
    return re.sub(r"\n(?:[ \t]*\n)+", "\n\n", unescape(text)).strip()


def valid_isbn(value):
    if re.fullmatch(r"[0-9]{9}[0-9X]", value):
        digits = [10 if char == "X" else int(char) for char in value]
        return sum(weight * digit for weight, digit in zip(range(10, 0, -1), digits)) % 11 == 0
    if re.fullmatch(r"97[89][0-9]{10}", value):
        return sum(int(char) * (1 if i % 2 == 0 else 3) for i, char in enumerate(value)) % 10 == 0
    return False


def publish_context(books, cache, data):
    editions = json.loads((ROOT / "editions.json").read_bytes())
    partitions = [{} for _ in range(100)]
    for book in books:
        key = book["id"]
        record = json.loads((cache / (key + ".json")).read_bytes())
        bibliography = record["bibliography"]
        bibliography.update(editions.get(key, {}))
        for field in ("summary", "summaryZh"):
            if field in bibliography:
                bibliography[field] = summary_text(bibliography[field])
        localize_bibliography(bibliography, book.get("topics", ()))
        if "isbn" in bibliography:
            isbn = re.sub(r"[-\s]", "", bibliography.pop("isbn")).upper()
            if valid_isbn(isbn):
                bibliography["isbn"] = isbn
        partitions[int(key[2:-1]) % 100][key] = record
    for idx, partition in enumerate(partitions):
        dest = data / "context" / f"{idx:02d}.json"
        temp = dest.with_suffix(".tmp")
        write_json(temp, partition)
        temp.replace(dest)


def extract(item, book, known):
    if item["id"] != book["id"] or (item["n"], item["u"]) != (book["mentions"], book["readers"]):
        raise ValueError(f"Book details do not match the snapshot: {book['id']}")
    citations = {}
    for group in ("r", "c", "n"):
        chosen = [c for c in item.get("comments", []) if c.get("sv", "n") == group][:3]
        for c in chosen:
            if c.get("id") and c.get("by") and c.get("ts"):
                date = datetime.fromtimestamp(c["ts"], timezone.utc).date().isoformat()
                citations[c["id"]] = [c["id"], c["by"], date, group]
    years = item.get("years", {})
    stances = item.get("sy", {})
    rows = []
    for year in sorted(years.keys() | stances.keys()):
        rows.append([int(year), years.get(year, 0), *stances.get(year, [0, 0, 0])])
    bibliography = {
        key: value.strip()
        for key, value in (("isbn", item.get("isbn")), ("summary", item.get("desc")),
                           ("summaryZh", item.get("dz")), ("subtitle", item.get("st")))
        if isinstance(value, str) and value.strip()
    }
    return {"bibliography": bibliography, "years": rows, "citations": list(citations.values()), "score": item.get("qb", []),
            "related": [i for i in item.get("related", []) if i in known and i != book["id"]][:8]}


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--cache", type=Path, required=True, help="Use a separate directory for each upstream snapshot")
    cli.add_argument("--workers", type=int, default=6)
    args = cli.parse_args()
    args.cache.mkdir(parents=True, exist_ok=True)
    data = SITE / "data"
    books = json.loads((data / "books.json").read_bytes())
    known = {b["id"] for b in books}
    with httpx.Client(timeout=30, follow_redirects=True, headers={"User-Agent": "LanRead book metadata sync/1.0"}) as http:
        def fetch(book):
            key = book["id"]
            dest = args.cache / (key + ".json")
            if dest.exists() and "bibliography" in json.loads(dest.read_bytes()):
                return
            for attempt in range(5):
                try:
                    response = http.get(SOURCE + "book/" + key + ".json")
                    response.raise_for_status()
                    compact = extract(response.json(), book, known)
                    if response.status_code == 200:
                        break
                except (httpx.TransportError, httpx.HTTPStatusError) as exc:
                    if isinstance(exc, httpx.HTTPStatusError) and exc.response.status_code not in (429, 500, 502, 503, 504):
                        raise
                    if attempt == 4:
                        raise
                    retry = response.headers.get("Retry-After", "") if isinstance(exc, httpx.HTTPStatusError) else ""
                    time.sleep(float(retry) if retry.isdecimal() else 2**attempt)
            temporary = dest.with_suffix(".tmp")
            write_json(temporary, compact)
            temporary.replace(dest)

        with ThreadPoolExecutor(max_workers=args.workers) as pool:
            for count, _ in enumerate(pool.map(fetch, books), 1):
                if count % 250 == 0:
                    print(f"{count:,}/{len(books):,} source records", flush=True)
    publish_context(books, args.cache, data)
    print(f"Published context for {len(books):,} books", flush=True)


if __name__ == "__main__":
    main()
