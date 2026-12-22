"""Build the shared Discover layout from the local catalog and discussion index."""
import argparse
from collections import defaultdict
import json
import math
from pathlib import Path


# Keep neighboring subjects in the same sector. Unlisted subjects are humanities.
SECTORS = {
    "tech": "programming systems hardware ai-ml computer-science security web lisp-functional software-engineering tech-history video-games",
    "science": "math physics biology data-statistics space climate-energy popular-science",
    "mind": "psychology productivity health family lifestyle sports",
    "business": "business economics startups investing",
    "humanities": "",
    "fiction": "fiction science-fiction fantasy comics mystery poetry",
}
GROUP = {topic: group for group, topics in SECTORS.items() for topic in topics.split()}


def positions(books):
    # Evenly spaced points in a disc, with curved sector boundaries. Each
    # primary subject gets exactly as many slots as it has books.
    slots = []
    golden_angle = math.pi * (3 - math.sqrt(5))
    for index in range(len(books)):
        radius = math.sqrt((index + 0.5) / len(books))
        angle = index * golden_angle
        sector = (angle - radius * 1.1) % math.tau
        x = round(500 + 465 * radius * math.cos(angle), 1)
        y = round(500 + 465 * radius * math.sin(angle), 1)
        slots.append((sector, x, y))

    subjects = defaultdict(list)
    for book in books:
        topic = next(iter(book["topics"]), "other")
        subjects[GROUP.get(topic, "humanities"), topic].append(book["id"])
    slots = iter(sorted(slots))
    result = {}
    for group in SECTORS:
        for key in sorted(subjects):
            if key[0] != group:
                continue
            for work in sorted(subjects[key]):
                _, x, y = next(slots)
                result[work] = (x, y)
    return result


def zoom_levels(books, points):
    # Reserve space for the most recommended books first. Stars revealed at
    # an earlier level keep their positions and remain visible at every step.
    levels = {}
    for zoom, gap in [(1, 31), (2, 16), (4, 8)]:
        grid = defaultdict(list)
        for work in points:
            if work in levels:
                x, y = points[work]
                grid[x // gap, y // gap].append((x, y))
        for book in books:
            work = book["id"]
            if work in levels:
                continue
            x, y = points[work]
            col, row = x // gap, y // gap
            occupied = any(
                (x - a) ** 2 + (y - b) ** 2 < gap ** 2
                for i in (col - 1, col, col + 1)
                for j in (row - 1, row, row + 1)
                for a, b in grid.get((i, j), ())
            )
            if not occupied:
                levels[work] = zoom
                grid[col, row].append((x, y))
    return levels


def build_map(books, related):
    books = sorted(books, key=lambda b: (-b["recommendations"], -b["readers"], b["id"]))
    indices = {book["id"]: index for index, book in enumerate(books)}
    if len(indices) != len(books):
        raise ValueError("Duplicate work in book map")
    points = positions(books)
    levels = zoom_levels(books, points)
    nodes = [[work, *points[work], levels.get(work, 8)] for work in indices]
    edges = set()
    for work, neighbors in related.items():
        if work not in indices:
            continue
        for other in neighbors:
            if other in indices and other != work:
                edges.add(tuple(sorted((indices[work], indices[other]))))
    return {"version": 2, "nodes": nodes, "edges": [list(edge) for edge in sorted(edges)]}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--data", type=Path, default=Path(__file__).resolve().parents[2] / "server/app/static/discover/data")
    data = parser.parse_args().data
    layout = build_map(json.loads((data / "books.json").read_bytes()), json.loads((data / "co-index.json").read_bytes()))
    (data / "map.json").write_text(json.dumps(layout, separators=(",", ":")), encoding="utf-8")
