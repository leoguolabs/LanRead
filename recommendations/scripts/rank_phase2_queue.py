#!/usr/bin/env python3
"""Rank the Top 200 highest-SEO-value books for Phase 2 5-language reading guides."""
from __future__ import annotations

import json
import math
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SITE = ROOT.parent / "server/app/static/discover"
SNAPSHOT = ROOT / "snapshots/full-text-top-2000-2026-12-11.json"
OUTPUT = ROOT / "snapshots/phase2-top200-seo-queue.json"

HIGH_CONVERSION_TOPICS = {
    "programming": 1.25,
    "computer-science": 1.25,
    "psychology": 1.20,
    "business": 1.20,
    "productivity": 1.20,
    "economics": 1.15,
    "philosophy": 1.15,
    "science-fiction": 1.15,
    "math": 1.10,
}


def main() -> None:
    books = {b["id"]: b for b in json.loads((SITE / "data/books.json").read_bytes())}
    published = json.loads((SITE / "data/guides.json").read_bytes())
    snap = json.loads(SNAPSHOT.read_bytes())
    top_ids = snap["topWorkIDs"]
    weekly_set = set(snap["weeklyWorkIDs"])

    scored = []
    for rank_idx, work_id in enumerate(top_ids, 1):
        if work_id in published:
            continue
        b = books.get(work_id)
        if not b:
            continue
        recs = b.get("recommendations", 0)
        mentions = b.get("mentions", 0)
        recent = b.get("recent", 0)
        score = b.get("score") or 50
        topic_mult = max((HIGH_CONVERSION_TOPICS.get(t, 1.0) for t in b.get("topics", [])), default=1.0)
        weekly_bonus = 1.15 if work_id in weekly_set else 1.0
        zh_bonus = 1.08 if b.get("zh") else 1.0

        # Composite SEO opportunity score: evergreen demand + recent search momentum + topic conversion fit
        seo_score = (
            (math.log1p(recs) * 28.0 + math.log1p(mentions) * 18.0 + math.log1p(recent) * 14.0 + score * 0.25)
            * topic_mult
            * weekly_bonus
            * zh_bonus
        )

        scored.append(
            {
                "workID": work_id,
                "catalogRank": rank_idx,
                "title": b["title"],
                "zh": b.get("zh") or "",
                "authors": b.get("authors", []),
                "year": b.get("year"),
                "topics": b.get("topics", []),
                "recommendations": recs,
                "mentions": mentions,
                "recent": recent,
                "inWeekly": work_id in weekly_set,
                "seoScore": round(seo_score, 2),
            }
        )

    scored.sort(key=lambda x: (-x["seoScore"], x["catalogRank"]))
    top200 = scored[:200]
    for idx, item in enumerate(top200, 1):
        item["priorityRank"] = idx
        if idx <= 20:
            item["wave"] = "wave-1"
        elif idx <= 50:
            item["wave"] = "wave-2"
        elif idx <= 100:
            item["wave"] = "wave-3"
        else:
            item["wave"] = "wave-4"

    payload = {
        "generatedAt": date.today().isoformat(),
        "alreadyPublishedCount": len(published),
        "alreadyPublishedWorkIDs": sorted(published.keys()),
        "queueCount": len(top200),
        "waves": {
            "wave-1": "1-20 (Immediate high-intent classics & CS/nonfiction)",
            "wave-2": "21-50 (Core programming, business, psychology & sci-fi)",
            "wave-3": "51-100 (High-demand evergreen long-tail)",
            "wave-4": "101-200 (Scale-out multi-language catalog)",
        },
        "items": top200,
    }
    OUTPUT.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote {len(top200)} prioritized books to {OUTPUT}")
    print("\nTop 20 (Wave 1):")
    for item in top200[:20]:
        print(
            f"  #{item['priorityRank']:>2} [{item['workID']}] score={item['seoScore']:>6} "
            f"rec={item['recommendations']:>4} recent={item['recent']:>3} | "
            f"{item['title']} ({item['zh']}) — {', '.join(item['authors'][:2])}"
        )


if __name__ == "__main__":
    main()
