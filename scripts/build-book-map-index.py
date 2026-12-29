"""Bundle the full Discover layout and its matching searchable catalog."""
import hashlib
import json
from pathlib import Path
import sys


def main():
    directory, output = map(Path, sys.argv[1:])
    catalog = (directory / "catalog.json").read_bytes()
    layout = json.loads((directory / "map.json").read_bytes())
    ids = {node[0] for node in layout["nodes"]}
    books = json.loads((directory / "books.json").read_bytes())
    if layout.get("version") != 2 or len(ids) != len(layout["nodes"]) or ids != {book["id"] for book in books}:
        raise ValueError("Rebuild the full map with recommendations/scripts/build_book_map.py")
    fields = {
        "id", "title", "zh", "zhHant", "subtitle", "subtitleHant", "aliases", "authors", "topics",
        "readers", "recommendations", "year", "score", "mentions", "cover", "openLibraryCover", "coverArtwork",
    }
    entries = [
        {key: value for key, value in book.items() if key in fields}
        for book in books
    ]
    index = {"catalogDigest": hashlib.sha256(catalog).hexdigest(), "books": entries, "layout": layout}
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(index, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")


if __name__ == "__main__":
    main()
