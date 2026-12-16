"""Extract traceable discussion examples from open-index/hacker-news on the operator's machine.

Install pyarrow and pyahocorasick locally. Finished month files are checkpoints.
Only short excerpts, dates and links enter the public site. Counts/rankings come
from build_catalog's separately dated book-level snapshot.
"""
import argparse
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
import csv
from datetime import datetime, timezone
import hashlib
import html
import io
import json
from pathlib import Path
import re
from shutil import copyfileobj
import time
from urllib.request import urlopen

import ahocorasick
import pyarrow.compute as pc
import pyarrow.parquet as pq

from build_catalog import SITE, ROOT, write_json

REVISION = "c54ced5973b95d80cd934b8921f44ec8d87c3cd1"
REPO = "open-index/hacker-news"
BOOK_CONTEXT = r"(?i)\b(book|books|read|reading|author|novel|isbn|recommend|recommended|goodreads|openlibrary)\b"
EDITION_LINK = re.compile(r"openlibrary\.org/works/(OL\d+W)", re.I)
TAGS = re.compile(r"<[^>]+>")


def matcher(books):
    tree = ahocorasick.Automaton()
    counts = Counter(b["title"].strip().casefold() for b in books)
    for b in books:
        name = b["title"].strip().casefold()
        # Short/ambiguous titles require an explicit works link or the author's name.
        if len(name) < 3 or counts[name] > 1:
            continue
        authors = [a.casefold().strip() for a in b["authors"] if a.strip()]
        if len(name.split()) >= 3 and len(name) >= 12:
            authors += [a.split()[-1] for a in authors if len(a.split()[-1]) >= 4]
        tree.add_word(name, (b["id"], name, authors))
    tree.make_automaton()
    return tree


def examples(path, tree, after_id=0):
    found = defaultdict(dict)
    columns = ["id", "type", "deleted", "dead", "by", "time", "text"]
    for batch in pq.ParquetFile(path).iter_batches(batch_size=8192, columns=columns):
        live = pc.and_(pc.and_(pc.equal(batch["type"], 2), pc.equal(batch["dead"], 0)),
                       pc.equal(batch["deleted"], 0))
        relevant = pc.and_(live, pc.match_substring_regex(batch["text"], BOOK_CONTEXT))
        if after_id:
            relevant = pc.and_(relevant, pc.greater(batch["id"], after_id))
        for row in batch.filter(relevant).to_pylist():
            original = row["text"]
            matches = {k.upper(): (3, 0) for k in EDITION_LINK.findall(original)}
            plain = " ".join(html.unescape(TAGS.sub(" ", original)).split())
            folded = plain.casefold()
            for end, (key, title, authors) in tree.iter(folded):
                start = end + 1 - len(title)
                if (start and folded[start-1].isalnum()) or (end+1 < len(folded) and folded[end+1].isalnum()):
                    continue
                vicinity = folded[max(0, start-130):end+131]
                has_author = any(len(a) >= 3 and re.search(r"\b"+re.escape(a)+r"\b", vicinity) for a in authors)
                # Avoid matching ordinary phrases merely because a long comment mentions reading.
                nearby = folded[max(0,start-25):start]
                named = nearby.endswith(('book "', 'book “', 'book \x27', 'reading "', 'novel "', 'book called ', 'book titled '))
                if has_author or (named and len(title) >= 9):
                    matches[key] = max(matches.get(key, (0, 0)), (2 if has_author else 1, start))
            for key, (confidence, offset) in matches.items():
                comment_id = row["id"]
                bucket = found[key]
                if len(bucket) >= 3 and (confidence, comment_id) <= min(bucket.values())[:2]:
                    continue
                stamp = row["time"]
                date = (stamp if isinstance(stamp, datetime) else datetime.fromtimestamp(stamp, timezone.utc)).date().isoformat()
                start_word = max(0, len(plain[:offset].split()) - 5)
                words = plain.split()
                excerpt = " ".join(words[start_word:start_word + 20])
                excerpt = re.sub(r"https?://\S+", "[link]", excerpt)
                excerpt = ("…" if start_word else "") + excerpt + ("…" if start_word + 20 < len(words) else "")
                bucket[comment_id] = (confidence, comment_id, row["by"], date, excerpt)
                if len(bucket) > 3:
                    del bucket[min(bucket, key=bucket.get)]
    return {k: list(v.values()) for k, v in found.items()}


def live_records(cache, files, tree, workers):
    checkpoint = cache / ("live-" + REVISION + ".json")
    if checkpoint.exists():
        return json.loads(checkpoint.read_bytes())
    base = f"https://huggingface.co/datasets/{REPO}/resolve/{REVISION}/"
    with urlopen(base + "stats.csv", timeout=60) as response:
        stats = csv.DictReader(io.StringIO(response.read().decode()))
        last_month_id = max(int(row["highest_id"]) for row in stats)

    def read_block(shard):
        for attempt in range(4):
            try:
                with urlopen(base + shard["rfilename"], timeout=60) as response:
                    data = response.read()
                if len(data) != shard["size"] or hashlib.sha256(data).hexdigest() != shard["lfs"]["sha256"]:
                    raise ValueError("Live block checksum mismatch: " + shard["rfilename"])
                break
            except (OSError, ValueError):
                if attempt == 3:
                    raise
                time.sleep(2**attempt)
        ids = pq.ParquetFile(io.BytesIO(data)).read(columns=["id"]).column("id").to_pylist()
        new = [identifier for identifier in ids if identifier > last_month_id]
        return new, examples(io.BytesIO(data), tree, last_month_id) if new else {}

    items, rows = set(), defaultdict(list)
    with ThreadPoolExecutor(max_workers=workers) as executor:
        for ids, extracted in executor.map(read_block, files):
            items.update(ids)
            for work, values in extracted.items():
                rows[work].extend(values)
    result = {"statistics": {"liveFiles": len(files), "liveParquetBytes": sum(f["size"] for f in files),
              "lastMonthlyItem": last_month_id, "additionalItems": len(items)}, "examples": rows}
    temporary = checkpoint.with_suffix(".tmp")
    write_json(temporary, result)
    temporary.replace(checkpoint)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cache", type=Path, required=True)
    parser.add_argument("--months", nargs="*", help="Optional YYYY-MM subsets. Default: all monthly shards.")
    parser.add_argument("--workers", type=int, default=3)
    parser.add_argument("--prepare-live", action="store_true", help="Cache only checked, deduplicated live updates")
    parser.add_argument("--site", type=Path, default=SITE)
    args = parser.parse_args()
    args.cache.mkdir(parents=True, exist_ok=True)
    books = json.loads((args.site / "data/books.json").read_bytes())
    ids = {b["id"] for b in books}
    tree = matcher(books)
    with urlopen(f"https://huggingface.co/api/datasets/{REPO}/revision/{REVISION}?blobs=true", timeout=60) as r:
        files = json.load(r)["siblings"]
    shards = [f for f in files if f["rfilename"].startswith("data/") and f["rfilename"].endswith(".parquet")]
    live_files = [f for f in files if f["rfilename"].startswith("today/") and f["rfilename"].endswith(".parquet")]
    if args.prepare_live:
        print(live_records(args.cache, live_files, tree, args.workers)["statistics"], flush=True)
        return
    if args.months:
        shards = [f for f in shards if Path(f["rfilename"]).stem in args.months]
        if len(shards) != len(set(args.months)):
            raise ValueError("Unknown month")

    def process(shard):
        name = shard["rfilename"]
        month = Path(name).stem
        checkpoint = args.cache / (month + ".json")
        if checkpoint.exists():
            return
        raw = args.cache / (month + ".parquet")
        for attempt in range(4):
            try:
                with urlopen(f"https://huggingface.co/datasets/{REPO}/resolve/{REVISION}/{name}", timeout=90) as r, raw.open("wb") as dest:
                    copyfileobj(r, dest)
                if raw.stat().st_size != shard["size"] or hashlib.sha256(raw.read_bytes()).hexdigest() != shard["lfs"]["sha256"]:
                    raise ValueError(f"Download checksum mismatch for {month}")
                break
            except (OSError, ValueError):
                if attempt == 3:
                    raise
                time.sleep(2**attempt)
        records = examples(raw, tree)
        temporary = checkpoint.with_suffix(".tmp")
        write_json(temporary, records)
        temporary.replace(checkpoint)
        raw.unlink()
        print(f"{month}: {len(records)} works", flush=True)

    with ThreadPoolExecutor(max_workers=args.workers) as executor:
        list(executor.map(process, reversed(shards)))
    groups = defaultdict(list)
    for shard in shards:
        for key, values in json.loads((args.cache / (Path(shard["rfilename"]).stem + ".json")).read_bytes()).items():
            if key in ids:
                groups[key].extend(values)
    live_stats = {}
    if not args.months:
        live = live_records(args.cache, live_files, tree, args.workers)
        live_stats = live["statistics"]
        for key, values in live["examples"].items():
            if key in ids:
                groups[key].extend(values)
    # Partition by suffix so a single detail never needs the entire corpus.
    partitions = defaultdict(dict)
    for key, rows in groups.items():
        unique = {}
        for raw in rows:
            row = tuple(raw)
            comment_id = row[1]
            if comment_id not in unique or row > unique[comment_id]:
                unique[comment_id] = row
        top = sorted(unique.values(), reverse=True)[:4]
        partitions[f"{int(key[2:-1]) % 100:02d}"][key] = [r[1:] for r in top]
    dest = args.site / "data/discussions"
    for index in range(100):
        suffix = f"{index:02d}"
        write_json(dest / (suffix + ".json"), partitions[suffix])
    write_json(dest / "source.json", {"repository": REPO, "revision": REVISION,
               "months": [Path(f["rfilename"]).stem for f in shards], "worksWithExamples": len(groups),
               "parquetBytes": sum(f["size"] for f in shards), **live_stats})
    print(f"{len(groups)} works with verified examples in {len(shards)} months")


if __name__ == "__main__":
    main()
