"""Rolling Hacker News recommendations for the public booklist."""
from collections import defaultdict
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


def ranking(items, books, titles, end):
    voters = defaultdict(set)
    latest = {}
    sources = set()
    for item in items:
        if not item or item.get("dead") or item.get("deleted") or item.get("type") != "comment":
            continue
        if not item.get("by") or not end - WEEK <= item["time"] < end:
            continue
        for work in recommended_works(item.get("text", ""), titles, books):
            voters[work].add(item["by"])
            latest[work] = max(latest.get(work, 0), item["time"])
            sources.add(item["id"])
    ordered = sorted(voters, key=lambda work: (-len(voters[work]), -latest[work], work))
    return {
        "asOf": end,
        "commentIDs": sorted(sources),
        "books": [{**books[work], "weeklyCount": len(voters[work])} for work in ordered[:120]],
    }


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
    books = {b["id"]: b for b in json.loads((data / "books.json").read_bytes())}
    titles = title_index(books)
    scanned = 0
    for lower in range(start, end, 5400):
        for row in comments(client, lower, min(lower + 5400, end)):
            scanned += 1
            if any(recommended_works(row["comment_text"] or "", titles, books)):
                candidates.add(int(row["objectID"]))
    if not scanned:
        raise ValueError("Empty HN search response")

    def verified_items():
        for identifier in sorted(candidates):
            response = client.get(f"https://hacker-news.firebaseio.com/v0/item/{identifier}.json")
            response.raise_for_status()
            item = response.json()
            if item and item["id"] != identifier:
                raise ValueError("Unexpected HN item")
            yield item

    snapshot = ranking(verified_items(), books, titles, end)
    temporary = path.with_suffix(".tmp")
    temporary.write_text(json.dumps(snapshot, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    temporary.replace(path)
    print(f'Weekly HN: {scanned} comments scanned, {len(snapshot["books"])} books as of {end}', flush=True)


if __name__ == "__main__":
    import fcntl

    # One writer per shared site, including multi-worker server installs.
    with DATA.joinpath("books.json").open("rb") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise SystemExit(0)
        end = int(time.time()) - 120
        if not OUTPUT.exists() or end - json.loads(OUTPUT.read_bytes())["asOf"] >= 3600:
            with httpx.Client(timeout=30) as client:
                refresh(client, end, output=OUTPUT)
