"""Cache portrait cover images and record their original dimensions for the bookshelf."""
# /// script
# dependencies = ["pillow"]
# ///
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from urllib.request import urlopen
from urllib.error import HTTPError

from PIL import Image

from build_catalog import SITE, write_json


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--limit", type=int, default=120)
    parser.add_argument("--metadata-only", action="store_true", help="Measure already cached covers without downloading")
    args = parser.parse_args()
    books = json.loads((SITE / "data/books.json").read_bytes())
    out = SITE / "covers"
    out.mkdir(exist_ok=True)

    def cache(b):
        if not b.get("cover"):
            return
        file = out / (b["id"] + ".webp")
        if file.exists():
            return
        try:
            with urlopen(f"https://hackerbooks.qiaomu.ai/covers/{b['cover']}.webp", timeout=25) as response:
                data = response.read()
        except HTTPError as error:
            if error.code in (404, 410):
                return
            raise
        if data[:4] != b"RIFF" or data[8:12] != b"WEBP":
            raise ValueError(f"Invalid thumbnail for {b['id']}")
        file.write_bytes(data)

    if not args.metadata_only:
        with ThreadPoolExecutor(max_workers=2) as pool:
            list(pool.map(cache, [*books[:args.limit], next(b for b in books if b["id"] == "OL88800W")]))
    covers = {}
    for file in sorted(out.glob("*.webp")):
        with Image.open(file) as cover:
            if cover.height > cover.width:
                covers[file.stem] = cover.size
    write_json(SITE / "data/covers.json", covers)
    print(f"{len(covers)} local portrait covers")


if __name__ == "__main__":
    main()
