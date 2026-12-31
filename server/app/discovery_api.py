"""Read-only HTTP API for native Discover browsing and explicit guide downloads."""
from functools import lru_cache
from itertools import islice
import json
from pathlib import Path
import re
from threading import Lock
import unicodedata

from starlette.responses import FileResponse, JSONResponse
from starlette.routing import Route

from .journal import journal

ROOT = Path(__file__).parent / "static/discover"
DATA = ROOT / "data"
NO_STORE = {"Cache-Control": "no-store"}


_catalog_lock = Lock()
_search_lock = Lock()


def catalog(mtime):
    # Lock before the cache lookup. Concurrent cold misses otherwise each
    # retain a decoded copy of the full catalog until their request ends.
    with _catalog_lock:
        return _load_catalog(mtime)


@lru_cache(maxsize=1)
def _load_catalog(_mtime):
    books = json.loads((DATA / "books.json").read_bytes())
    return {b["id"]: b for b in books}


@lru_cache(maxsize=16)
def detail_shard(path, _mtime):
    return json.loads(path.read_bytes())


def dataset(file):
    path = DATA / file
    return detail_shard(path, path.stat().st_mtime_ns)


def normalized(value):
    text = unicodedata.normalize("NFKD", value.casefold())
    return "".join(ch for ch in text if not unicodedata.combining(ch))


def search_index(mtime):
    # Building the search index calls catalog(), so use a separate lock.
    with _search_lock:
        return _build_search_index(mtime)


@lru_cache(maxsize=1)
def _build_search_index(mtime):
    return {work: normalized(" ".join([book["title"], book.get("zh", ""), book.get("zhHant", ""),
                                       book.get("subtitle", ""), book.get("subtitleHant", ""), *book["authors"],
                                       *book.get("aliases", [])])) for work, book in catalog(mtime).items()}


def card(book, manifest):
    work = book["id"]
    return {**book, "hasSiteCover": (ROOT / "covers" / f"{work}.webp").is_file(),
            "guides": manifest.get(work, {})}


def list_books(request):
    params = request.query_params
    try:
        offset, limit = int(params.get("offset", 0)), int(params.get("limit", 60))
    except ValueError:
        offset, limit = -1, 0
    query = params.get("q", "").strip()
    ready = params.get("ready", "false")
    if offset < 0 or not 1 <= limit <= 100 or len(query) > 256 or ready not in {"true", "false"}:
        return JSONResponse({"error": "Invalid catalog parameters"}, status_code=400, headers=NO_STORE)

    mtime = (DATA / "books.json").stat().st_mtime_ns
    books = catalog(mtime)
    manifest = dataset("guides.json")
    terms = list(dict.fromkeys(normalized(query).split()))
    matches = books.keys()
    if ready == "true":
        matches = [work for work in matches if manifest.get(work)]
    if terms:
        index = search_index(mtime)
        matches = [work for work in matches if all(term in index[work] for term in terms)]
    total = len(matches)
    start = min(offset, total)
    page = [card(books[work], manifest) for work in islice(matches, start, min(start + limit, total))]
    featured = []
    if not query and ready == "false" and offset == 0:
        featured = [card(books[work], manifest) for work in islice((w for w in books if manifest.get(w)), 3)]
    end = start + len(page)
    return JSONResponse({"books": page, "featured": featured, "total": total,
                         "nextOffset": end if end < total else None}, headers=NO_STORE)


def book_detail(request):
    work = request.path_params["work"]
    books = catalog((DATA / "books.json").stat().st_mtime_ns)
    if work not in books:
        return JSONResponse({"error": "Unknown work"}, status_code=404, headers=NO_STORE)
    book = books[work]
    manifest = dataset("guides.json")
    shard = f"{int(work[2:-1]) % 100:02d}.json"
    context = dataset("context/" + shard).get(work)
    excerpts = dataset("discussions/" + shard).get(work, [])
    together = [w for w in dataset("co-index.json").get(work, []) if w in books][:6]
    primary = together
    if not primary:
        topics = set(book["topics"])
        primary = list(islice((w for w, b in books.items() if w != work and topics.intersection(b["topics"])), 6))
    related = [w for w in (context or {}).get("related", []) if w in books and w not in primary][:6]
    return JSONResponse({"book": card(book, manifest), "context": context, "excerpts": excerpts,
                         "sameDiscussion": bool(together), "suggestions": [card(books[w], manifest) for w in primary],
                         "related": [card(books[w], manifest) for w in related]}, headers=NO_STORE)


def download_guide(request):
    digest = request.path_params["digest"]
    if re.fullmatch("[a-f0-9]{64}", digest):
        path = DATA / "guides" / f"{digest}.json"
        if path.is_file():
            return FileResponse(path, media_type="application/json", headers=NO_STORE)
    return JSONResponse({"error": "Unknown guide"}, status_code=404, headers=NO_STORE)


routes = [
    Route("/api/v1/journal", journal),
    Route("/api/v1/books", list_books),
    Route("/api/v1/books/{work}", book_detail),
    Route("/api/v1/guides/{digest}", download_guide),
]
