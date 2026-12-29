"""Aggregate first-party book actions on the server without exporting individual events."""

import argparse
import csv
import json
import re
import sys
from collections import Counter
from datetime import date, datetime
from zoneinfo import ZoneInfo

# These two requests verified the deployed API and are not reader conversions.
SMOKE_TESTS = {
    ("2026-12-16T03:42:08.757720+00:00", "isla-reader.top:direct"),
    ("2026-12-16T03:42:12.630194+00:00", "lanread.top:direct"),
}
LABEL = re.compile(r"((?:www\.)?(?:isla-reader|lanread)\.top):(google|direct|other)")
BOOK = re.compile(r"/discover/book/(OL[0-9]+W)")
ACTIONS = ("guide_start", "app_open_attempt", "appstore")
REPORT_ZONE = ZoneInfo("America/Los_Angeles")


def summarize(stream, start, end):
    totals = Counter()
    excluded = 0
    malformed = 0
    for line in stream:
        if "cta_click" not in line:
            continue
        try:
            event = json.loads(line)
        except json.JSONDecodeError:
            malformed += 1
            continue
        action = event.get("cta_target")
        if event.get("event_type") != "cta_click" or action not in ACTIONS:
            continue
        label = event.get("cta_label") or ""
        match = LABEL.fullmatch(label)
        path = event.get("path", "")
        book = BOOK.fullmatch(path)
        if not match or (not book and path != "/discover/"):
            continue
        timestamp = event["timestamp"]
        day = datetime.fromisoformat(timestamp).astimezone(REPORT_ZONE).date()
        if not start <= day <= end:
            continue
        if (timestamp, label) in SMOKE_TESTS:
            excluded += 1
            continue
        domain, source = match.groups()
        language = event.get("lang")
        if language not in ("en", "zh-Hans", "zh-Hant", "ja", "ko", "hi"):
            language = "unknown"
        totals[day, domain, source, language, book[1] if book else "", action] += 1
    print(f"Excluded {excluded} test events and {malformed} malformed lines", file=sys.stderr)
    return totals


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log", type=argparse.FileType("r", encoding="utf-8"))
    parser.add_argument("--start", type=date.fromisoformat, required=True)
    parser.add_argument("--end", type=date.fromisoformat, required=True)
    args = parser.parse_args()
    if args.end < args.start:
        parser.error("end precedes start")
    counts = summarize(args.log, args.start, args.end)
    writer = csv.writer(sys.stdout)
    writer.writerow(("date_pt", "domain", "source", "language", "book", "action", "clicks"))
    for key, count in sorted(counts.items()):
        writer.writerow((*key, count))
