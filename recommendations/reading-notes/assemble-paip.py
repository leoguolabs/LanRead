"""Assemble PAIP drafts after the full source and all languages are reviewed."""
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
DRAFTS = Path(__file__).resolve().parent / "paip-drafts"
sys.path.insert(0, str(ROOT / "recommendations" / "scripts"))
from guide import validate_for_publication

LANGUAGES = ("zh-Hans", "en", "ja", "ko", "hi")


def assemble(language):
    draft = json.loads((DRAFTS / f"{language}-complete.json").read_text())
    if draft["language"] != language:
        raise ValueError(f"{language}: wrong language")
    chapters = draft["chapters"]
    if len(chapters) != 25:
        raise ValueError(f"{language}: found {len(chapters)} of 25 chapters")
    for number, chapter in enumerate(chapters, 1):
        match = re.search(r"\d+", chapter["chapterTitle"])
        if not match or int(match.group()) != number:
            raise ValueError(f"{language}: expected chapter {number}, found {chapter['chapterTitle']}")
        if (len(chapter["keywords"]) < 3 or len(chapter["inspectionQuestions"]) < 2
                or len(chapter["keySentences"]) < 3 or len(chapter["aiNarrative"].split("\n\n")) < 3):
            raise ValueError(f"{language}: incomplete chapter {number}")
        chapter["structure"] = []
        chapter["estimatedMinutes"] = 5
    result = {
        "version": 1,
        "workID": "OL4115690W",
        "title": draft["title"],
        "language": language,
        "edition": "Peter Norvig, Paradigms of Artificial Intelligence Programming, author-released text",
        "basis": "source",
        "summary": draft["summary"],
        "keyPoints": draft["keyPoints"],
        "chapters": chapters,
    }
    validate_for_publication(result)
    return result


def main():
    guides = {}
    failures = []
    for language in LANGUAGES:
        try:
            guides[language] = assemble(language)
            print(f"{language}: 25 chapters ready")
        except (OSError, KeyError, ValueError) as error:
            failures.append(f"{language}: {error}")
            print(failures[-1])
    if failures:
        raise SystemExit(1)
    for language, draft in guides.items():
        path = ROOT / "recommendations" / "guides" / f"paradigms-of-artificial-intelligence-programming.{language}.json"
        path.write_text(json.dumps(draft, ensure_ascii=False, indent=2) + "\n")
        print(f"wrote {path}")


if __name__ == "__main__":
    main()
