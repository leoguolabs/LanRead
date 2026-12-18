"""Prepare reviewed guides in a staging directory; never publish or update the index."""
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
DRAFTS = Path(__file__).resolve().parent / "les-miserables-drafts"
STAGING = DRAFTS / "import-ready"
sys.path.insert(0, str(ROOT / "recommendations" / "scripts"))
from guide import validate_for_publication

LANGUAGES = ("zh-Hans", "en", "ja", "ko", "hi")
VOLUME_LENGTHS = (8, 8, 8, 15, 9)
WORK_ID = "OL1063588W"
FORBIDDEN = re.compile(
    r"PDF|电子书出处|阅读目标|閱讀目標|章节脉络|閱讀目標|"
    r"reading goals?|learning objectives?|chapter (?:goals?|structure)|"
    r"page\s+\d+|第\s*\d+\s*页|\d+\s*페이지|\d+\s*ページ|पृष्ठ\s*\d+",
    re.IGNORECASE,
)


def check_title(language, title, ordinal, volume, book):
    if language == "zh-Hans":
        volumes = ("一", "二", "三", "四", "五")
        expected = f"第{volumes[volume - 1]}卷·第{book}部："
        if not title.startswith(expected):
            raise ValueError(f"{language} unit {ordinal}: expected {expected}")
    elif language == "en":
        expected = f"Volume {volume}, Book {book}: "
        if not title.startswith(expected):
            raise ValueError(f"{language} unit {ordinal}: expected {expected}")
    elif language == "ja":
        expected = f"第{volume}巻・第{book}部："
        if not title.startswith(expected):
            raise ValueError(f"{language} unit {ordinal}: expected {expected}")
    elif not title.startswith(f"{ordinal}. "):
        raise ValueError(f"{language} unit {ordinal}: unexpected numbering")


def assemble(language):
    draft = json.loads((DRAFTS / f"{language}-complete.json").read_text(encoding="utf-8"))
    if draft["language"] != language or len(draft["chapters"]) != sum(VOLUME_LENGTHS):
        raise ValueError(f"{language}: invalid language or unit count")
    if FORBIDDEN.search(json.dumps(draft, ensure_ascii=False)):
        raise ValueError(f"{language}: prohibited wording detected")
    ordinal = 0
    for volume, count in enumerate(VOLUME_LENGTHS, 1):
        for book in range(1, count + 1):
            chapter = draft["chapters"][ordinal]
            ordinal += 1
            check_title(language, chapter["chapterTitle"], ordinal, volume, book)
            if (len(chapter["keywords"]) != 3 or len(chapter["inspectionQuestions"]) != 2
                    or len(chapter["keySentences"]) != 3
                    or len(chapter["aiNarrative"].split("\n\n")) != 3):
                raise ValueError(f"{language} unit {ordinal}: incomplete structure")
            chapter["structure"] = []
            chapter["estimatedMinutes"] = 5
    guide = {
        "version": 1,
        "workID": WORK_ID,
        "title": draft["title"],
        "language": language,
        "edition": "Victor Hugo, Les Misérables, Isabel Florence Hapgood translation, Project Gutenberg #135",
        "summary": draft["summary"],
        "keyPoints": draft["keyPoints"],
        "chapters": draft["chapters"],
    }
    return validate_for_publication(guide)


def main():
    catalog = json.loads((ROOT / "server/app/static/discover/data/books.json").read_text(encoding="utf-8"))
    matches = [book for book in catalog if book["id"] == WORK_ID]
    if len(matches) != 1 or matches[0]["title"] != "Les Misérables" or "Victor Hugo" not in matches[0]["authors"]:
        raise ValueError("Work ID does not uniquely match the expected catalog title and author")
    guides = {language: assemble(language) for language in LANGUAGES}
    STAGING.mkdir(exist_ok=True)
    for language, guide in guides.items():
        target = STAGING / f"les-miserables.{language}.json"
        target.write_text(json.dumps(guide, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        print(f"{language}: {len(guide['chapters'])} units staged at {target}")


if __name__ == "__main__":
    main()
