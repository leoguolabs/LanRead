"""Assemble all five reviewed Seneca drafts only after all 124 letters are ready."""
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
DRAFTS = Path(__file__).resolve().parent / "seneca-drafts"
sys.path.insert(0, str(ROOT / "recommendations" / "scripts"))
from guide import validate_for_publication

LANGUAGES = ("zh-Hans", "en", "ja", "ko", "hi")


def assemble(language):
    path = DRAFTS / ("seneca-gummere.zh-Hans.draft.json" if language == "zh-Hans" else f"{language}-complete.json")
    draft = json.loads(path.read_text())
    if draft["language"] != language:
        raise ValueError(f"{language}: wrong language")
    chapters = draft["chapters"]
    if len(chapters) != 124:
        raise ValueError(f"{language}: found {len(chapters)} of 124 letters")
    for number, chapter in enumerate(chapters, 1):
        match = re.search(r"\d+", chapter["chapterTitle"])
        if not match or int(match.group()) != number:
            raise ValueError(f"{language}: expected letter {number}, found {chapter['chapterTitle']}")
        if (len(chapter["keywords"]) < 3 or len(chapter["inspectionQuestions"]) < 2
                or len(chapter["keySentences"]) < 3 or len(chapter["aiNarrative"].split("\n\n")) < 3):
            raise ValueError(f"{language}: incomplete letter {number}")
        chapter["structure"] = []
        chapter["estimatedMinutes"] = 5
    guide = {
        "version": 1,
        "workID": "OL29096812W",
        "title": draft["title"],
        "language": language,
        "edition": "Seneca, Moral Letters to Lucilius, translated by Richard Mott Gummere, complete 124 letters",
        "basis": "source",
        "summary": draft["summary"],
        "keyPoints": draft["keyPoints"],
        "chapters": chapters,
    }
    validate_for_publication(guide)
    return guide


def main():
    drafts = {}
    errors = []
    for language in LANGUAGES:
        try:
            drafts[language] = assemble(language)
            print(f"{language}: 124 letters ready")
        except (OSError, KeyError, ValueError) as error:
            errors.append(f"{language}: {error}")
            print(errors[-1])
    if errors:
        raise SystemExit(1)
    for language, draft in drafts.items():
        path = ROOT / "recommendations" / "guides" / f"letters-from-a-stoic-gummere.{language}.json"
        path.write_text(json.dumps(draft, ensure_ascii=False, indent=2) + "\n")
        print(f"wrote {path}")


if __name__ == "__main__":
    main()
