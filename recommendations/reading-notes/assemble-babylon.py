"""Assemble the five Babylon guide drafts after source and editorial review."""
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
DRAFTS = Path(__file__).resolve().parent / "babylon-drafts"
sys.path.insert(0, str(ROOT / "recommendations" / "scripts"))
from guide import validate_for_publication

LANGUAGES = ("zh-Hans", "en", "ja", "ko", "hi")


def assemble(language):
    draft = json.loads((DRAFTS / f"{language}-complete.json").read_text())
    if draft["language"] != language:
        raise ValueError(f"{language}: wrong language")
    chapters = draft["chapters"]
    if len(chapters) != 11:
        raise ValueError(f"{language}: found {len(chapters)} of 11 sections")
    for number, chapter in enumerate(chapters, 1):
        match = re.search(r"\d+", chapter["chapterTitle"])
        chinese = re.search(r"第([一二三四五六七八九十]+)章", chapter["chapterTitle"])
        if match:
            actual = int(match.group())
        elif chinese:
            values = {"一": 1, "二": 2, "三": 3, "四": 4, "五": 5, "六": 6, "七": 7, "八": 8, "九": 9}
            text = chinese.group(1)
            if "十" in text:
                tens, ones = text.split("十")
                actual = values.get(tens, 1) * 10 + values.get(ones, 0)
            else:
                actual = values[text]
        else:
            actual = None
        if actual != number:
            raise ValueError(f"{language}: expected section {number}, found {chapter['chapterTitle']}")
        if (len(chapter["keywords"]) < 3 or len(chapter["inspectionQuestions"]) < 2
                or len(chapter["keySentences"]) < 3 or len(chapter["aiNarrative"].split("\n\n")) < 3):
            raise ValueError(f"{language}: incomplete section {number}")
        chapter["structure"] = []
        chapter["estimatedMinutes"] = 5
    result = {
        "version": 1,
        "workID": "OL8165007W",
        "title": draft["title"],
        "language": language,
        "edition": "George S. Clason, The Richest Man in Babylon, Global Grey online edition",
        "basis": "source",
        "summary": draft["summary"],
        "keyPoints": draft["keyPoints"],
        "chapters": chapters,
    }
    validate_for_publication(result)
    return result


def main():
    drafts = {}
    failures = []
    for language in LANGUAGES:
        try:
            drafts[language] = assemble(language)
            print(f"{language}: 11 sections ready")
        except (OSError, KeyError, ValueError) as error:
            failures.append(f"{language}: {error}")
            print(failures[-1])
    if failures:
        raise SystemExit(1)
    for language, draft in drafts.items():
        path = ROOT / "recommendations" / "guides" / f"richest-man-in-babylon.{language}.json"
        path.write_text(json.dumps(draft, ensure_ascii=False, indent=2) + "\n")
        print(f"wrote {path}")


if __name__ == "__main__":
    main()
