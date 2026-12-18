"""Seed the rolling lists from Hacker Books mentions, reviewed HN updates and the live week."""
import argparse
import csv
from datetime import datetime
import gzip
import hashlib
import json
from pathlib import Path
import sys

import httpx

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT.parent / "server"))
from app.weekly import DATA, WEEK, collect_rows, publish_periods


def build(mentions, data=DATA):
    books = {book["id"]: book for book in json.loads((data / "books.json").read_bytes())}
    weekly = json.loads((data / "weekly.json").read_bytes())
    end = weekly["asOf"]
    source = json.loads((data / "discussions/source.json").read_bytes())
    if hashlib.sha256(mentions.read_bytes()).hexdigest() != source["manualRefresh"]["baselineSHA256"]:
        raise ValueError("Hacker Books mentions do not match the reviewed baseline")
    cutoff = int(datetime.fromisoformat(source["manualRefresh"]["throughUTC"]).timestamp())
    rows = {}
    with gzip.open(mentions, "rt", encoding="utf-8") as stream:
        for item in csv.DictReader(stream):
            stamp = int(item["unix_time"])
            work = item["openlibrary_work"]
            if work in books and item["stance"] == "recommend" and end - 365 * 86400 <= stamp < cutoff:
                rows[work, int(item["hn_item_id"])] = [item["hn_user"], stamp, ""]
    for source in sorted((ROOT / "snapshots").glob("hn-*.jsonl")):
        for line in source.read_text().splitlines():
            item = json.loads(line)
            key = item["workID"], item["itemID"]
            if key[0] in books and item["timestamp"] < cutoff:
                if item["stance"] == "recommend":
                    rows[key] = [item["user"], item["timestamp"], ""]
                else:
                    rows.pop(key, None)
    for shard in (data / "discussions").glob("[0-9]*.json"):
        for work, comments in json.loads(shard.read_bytes()).items():
            for identifier, _, _, excerpt in comments:
                if (work, identifier) in rows:
                    rows[work, identifier][2] = excerpt
    history = [[work, identifier, *row] for (work, identifier), row in sorted(rows.items())]
    with httpx.Client(timeout=30) as client:
        fresh = collect_rows(
            client, books, set(weekly["commentIDs"]),
            start=cutoff, scan_end=end - WEEK, lower_bound=cutoff, end=end,
        )
    history.extend(fresh)
    publish_periods(data, history, books, end)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mentions", type=Path)
    build(parser.parse_args().mentions)
