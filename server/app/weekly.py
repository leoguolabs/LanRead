"""Rolling Hacker News recommendations for the public booklist."""
from collections import defaultdict
from datetime import datetime, timezone
import html
import json
import os
from pathlib import Path
import re
import time

import httpx

DATA = Path(__file__).parent / "static/discover/data"
OUTPUT = Path(os.environ.get("ISLA_WEEKLY_DIR", DATA)) / "weekly.json"
WEEK = 7 * 86400
SEARCH = "https://hn.algolia.com/api/v1/search_by_date"


def comments(client, start, end):
    """Split saturated windows instead of silently truncating at the search limit."""
    params = {
        "tags": "comment",
        "numericFilters": f"created_at_i>={start},created_at_i<{end}",
        "hitsPerPage": 1000,
        "attributesToRetrieve": "author,comment_text,created_at_i",
        "attributesToHighlight": "",
    }
    for attempt in range(4):
        try:
            response = client.get(SEARCH, params=params)
            response.raise_for_status()
            result = response.json()
            break
        except (httpx.HTTPError, ValueError):
            if attempt == 3:
                raise
            time.sleep(2 ** attempt)
    hits = result["hits"]
    if len(hits) >= 1000 or result["nbHits"] > len(hits) or result["nbPages"] > 1:
        if end - start <= 1:
            raise ValueError("HN search window truncated")
        middle = (start + end) // 2
        yield from comments(client, start, middle)
        yield from comments(client, middle, end)
    else:
        for hit in hits:
            if not start <= hit["created_at_i"] < end:
                raise ValueError("HN search ignored time bounds")
            yield hit


POSITIVE = re.compile(
    r"\b(?:recommend(?:ed)?|must[- ]read|worth (?:a )?read(?:ing)?|"
    r"(?:should|must|go) read|(?:excellent|great|fantastic|wonderful|best) (?:book|novel))\b"
)
NEGATIVE = re.compile(r"\b(?:not|never|avoid|overrated|wouldn't|don't|didn't|can't|cannot|doesn't|won't)\b")
WORDS = re.compile(r"\w+")
LINK = re.compile(r"openlibrary\.org/works/(OL\d+W)", re.I)


def title_index(books):
    titles = defaultdict(list)
    for work, book in books.items():
        words = tuple(WORDS.findall(book["title"].casefold()))
        if words:
            titles[words].append(work)
    return titles


def recommended_works(text, titles, books):
    """Require a nearby positive cue and unambiguous evidence of a book title."""
    text = re.sub(r'<a [^>]*href="([^"]+)"[^>]*>', r' \1 ', text, flags=re.I)
    text = re.sub(r"<(?:p|br)\b[^>]*>", "\n", text, flags=re.I)
    text = html.unescape(re.sub(r"<[^>]+>", " ", text)).replace("’", "'")
    for sentence in re.split(r"(?<=[.!?])\s+|[;\n]", text):
        folded = sentence.strip().casefold()
        if folded.startswith(">") or folded.endswith("?") or not POSITIVE.search(folded):
            continue
        if NEGATIVE.search(re.sub(r"(?:can't|cannot) recommend (.+) enough", r"recommend \1", folded)):
            continue
        for work in LINK.findall(sentence):
            if work.upper() in books:
                yield work.upper()
        tokens = list(WORDS.finditer(folded))
        words = [token.group() for token in tokens]
        # Prefer the longest matching title so a subtitle cannot cast a second vote.
        i = 0
        while i < len(words):
            for j in range(min(i + 20, len(words)), i, -1):
                matches = titles.get(tuple(words[i:j]))
                if not matches:
                    continue
                start, end = tokens[i].start(), tokens[j-1].end()
                before = folded[max(0, start-75):start]
                after = folded[end:end+75]
                if after.startswith("'s ") or re.match(r"\s+(?:series|podcast|movie|film|code)\b", after):
                    break
                if not (POSITIVE.search(before) or POSITIVE.search(after.split(",")[0])):
                    break
                named = re.search(r'(?:book|novel|reading|read|recommend)\s+["“*\x27]?$', before)
                quoted = before.endswith(('"', '“', '*', "'")) and after.startswith(('"', '”', '*', "'"))
                for work in matches:
                    authors = books[work]["authors"]
                    author = any(a and len(a.split()[-1]) >= 4 and
                                 re.search(r"\b" + re.escape(a.split()[-1].casefold()) + r"\b", before + " " + after)
                                 for a in authors if a.strip())
                    unique_title = len(matches) == 1 and (
                        (quoted and end - start >= 4) or (named and j - i >= 2 and end - start >= 9)
                    )
                    if author or unique_title:
                        yield work
                i = j-1
                break
            i += 1


PERIODS = {"quarterly": 90, "annual": 365}


def verified_rows(items, books, titles, start, end):
    for item in items:
        if not item or item.get("dead") or item.get("deleted") or item.get("type") != "comment":
            continue
        if not item.get("by") or not start <= item["time"] < end:
            continue
        for work in recommended_works(item.get("text", ""), titles, books):
            text = re.sub(r"<(?:p|br)\b[^>]*>", "\n", item["text"], flags=re.I)
            text = html.unescape(re.sub(r"<[^>]+>", "", text)).strip()
            yield [work, item["id"], item["by"], item["time"], text]


def rank_rows(rows, books, start, end, count_key="periodCount"):
    by_work = defaultdict(dict)
    for work, identifier, author, stamp, text in rows:
        if work in books and author and start <= stamp < end:
            by_work[work][identifier] = (author, stamp, text)
    counts = {work: len({row[0] for row in items.values()}) for work, items in by_work.items()}
    latest = {work: max(row[1] for row in items.values()) for work, items in by_work.items()}
    ordered = sorted(by_work, key=lambda work: (-counts[work], -latest[work], work))[:120]
    comments_by_book = {}
    for work in ordered:
        items = by_work[work]
        comments_by_book[work] = []
        for identifier in sorted(items, key=lambda i: (items[i][1], i), reverse=True):
            author, stamp, text = items[identifier]
            date = datetime.fromtimestamp(stamp, timezone.utc).date().isoformat()
            comments_by_book[work].append([identifier, author, date, text])
    return {
        "asOf": end,
        "commentsByBook": comments_by_book,
        "books": [{**books[work], count_key: counts[work]} for work in ordered],
    }


def ranking(items, books, titles, end):
    rows = list(verified_rows(items, books, titles, end - WEEK, end))
    return weekly_snapshot(rows, books, end)


def weekly_snapshot(rows, books, end):
    snapshot = rank_rows(rows, books, end - WEEK, end, "weeklyCount")
    snapshot["commentIDs"] = sorted({row[1] for row in rows if end - WEEK <= row[3] < end})
    return snapshot


def publish(path, snapshot):
    temporary = path.with_suffix(".tmp")
    temporary.write_text(json.dumps(snapshot, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    temporary.replace(path)


def publish_periods(directory, rows, books, end):
    # Keep all candidates, including books below the top 120, for later windows.
    history = [row for row in rows if end - 365 * 86400 <= row[3] < end]
    snapshots = {
        period: rank_rows(history, books, end - days * 86400, end)
        for period, days in PERIODS.items()
    }
    publish(directory / "ranking-history.json", {"asOf": end, "rows": history})
    publish(directory / "rankings.json", snapshots)


def collect_rows(client, books, candidates, *, start, scan_end, lower_bound, end):
    """Scan uncovered time and recheck candidate IDs against the official HN API."""
    titles = title_index(books)
    scanned = 0
    for lower in range(start, scan_end, 5400):
        for row in comments(client, lower, min(lower + 5400, scan_end)):
            scanned += 1
            if any(recommended_works(row["comment_text"] or "", titles, books)):
                candidates.add(int(row["objectID"]))
    if start < scan_end and not scanned:
        raise ValueError("Empty HN search response")

    def verified_items():
        for identifier in sorted(candidates):
            response = client.get(f"https://hacker-news.firebaseio.com/v0/item/{identifier}.json")
            response.raise_for_status()
            item = response.json()
            if item and item["id"] != identifier:
                raise ValueError("Unexpected HN item")
            yield item

    return list(verified_rows(verified_items(), books, titles, lower_bound, end))


def refresh(client, end, data=DATA, output=None):
    path = output or data / "weekly.json"
    baseline = path if path.exists() else data / "weekly.json"
    previous = json.loads(baseline.read_bytes()) if baseline.exists() else {}
    start = end - WEEK
    candidates = set()
    # Re-scan the overlap for indexing delays and the entire week once per UTC day.
    if previous and previous["asOf"] // 86400 == end // 86400:
        start = max(start, previous["asOf"] - 7200)
        candidates.update(previous["commentIDs"])
    history_path = path.parent / "ranking-history.json"
    if not history_path.exists():
        history_path = data / "ranking-history.json"
    history = json.loads(history_path.read_bytes()) if history_path.exists() else None
    if history:
        start = min(start, history["asOf"] - 7200)
        candidates.update(row[1] for row in history["rows"] if row[3] >= end - WEEK)
    books = {b["id"]: b for b in json.loads((data / "books.json").read_bytes())}
    lower_bound = min(start, end - WEEK)
    fresh = collect_rows(
        client, books, candidates, start=start, scan_end=end, lower_bound=lower_bound, end=end
    )
    snapshot = weekly_snapshot(fresh, books, end)
    if history:
        retained = [row for row in history["rows"] if row[3] < lower_bound]
        publish_periods(path.parent, retained + fresh, books, end)
    publish(path, snapshot)
    print(f"HN rankings updated through {end}", flush=True)


if __name__ == "__main__":
    import fcntl

    # One writer per shared site, including multi-worker server installs.
    with DATA.joinpath("books.json").open("rb") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise SystemExit(0)
        end = int(time.time()) - 120
        previous = json.loads(OUTPUT.read_bytes()) if OUTPUT.exists() else {}
        if "commentsByBook" not in previous or end - previous["asOf"] >= 3600:
            with httpx.Client(timeout=30) as client:
                refresh(client, end, output=OUTPUT)
