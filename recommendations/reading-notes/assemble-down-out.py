"""Assemble complete drafts of Down and Out in Paris and London without publishing."""
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
NOTES = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT / "recommendations" / "scripts"))
from guide import validate_for_publication

LANGUAGES = ("zh-Hans", "en", "ja", "ko", "hi")


def assemble(language, introductions):
    prefix = "zh" if language == "zh-Hans" else language
    directory = NOTES / "down-out-drafts" if language in ("ja", "ko") else NOTES
    pattern = f"{prefix}-*.json" if language in ("ja", "ko") else f"down-out-{prefix}-*.json"
    paths = [path for path in directory.glob(pattern) if re.search(r"-\d+-\d+\.json$", path.name)]
    paths.sort(key=lambda path: int(re.search(r"-(\d+)-\d+\.json$", path.name).group(1)))
    chapters = []
    for path in paths:
        chapters.extend(json.loads(path.read_text()))
    if len(chapters) != 38:
        raise ValueError(f"{language}: found {len(chapters)} of 38 chapters")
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
            raise ValueError(f"{language}: expected chapter {number}, found {chapter['chapterTitle']}")
        if (len(chapter["keywords"]) < 3 or len(chapter["inspectionQuestions"]) < 2
                or len(chapter["keySentences"]) < 3 or len(chapter["aiNarrative"].split("\n\n")) < 3):
            raise ValueError(f"{language}: incomplete chapter {number}")
        chapter["structure"] = []
        chapter["estimatedMinutes"] = 5
    intro = json.loads((NOTES / "down-out-hi-intro.json").read_text()) if language == "hi" else introductions[language]
    result = {
        "version": 1,
        "workID": "OL1168030W",
        "title": intro["title"],
        "language": language,
        "edition": "George Orwell, Down and Out in Paris and London, Project Gutenberg Australia text",
        "basis": "source",
        "summary": intro["summary"],
        "keyPoints": intro["keyPoints"],
        "chapters": chapters,
    }
    validate_for_publication(result)
    return result


def main():
    introductions = json.loads((NOTES / "down-out-intros.json").read_text())
    drafts = {}
    errors = []
    for language in LANGUAGES:
        try:
            drafts[language] = assemble(language, introductions)
            print(f"{language}: 38 chapters ready")
        except (OSError, KeyError, ValueError) as error:
            errors.append(f"{language}: {error}")
            print(errors[-1])
    if errors:
        raise SystemExit(1)
    for language, draft in drafts.items():
        path = ROOT / "recommendations" / "guides" / f"down-and-out-in-paris-and-london.{language}.json"
        path.write_text(json.dumps(draft, ensure_ascii=False, indent=2) + "\n")
        print(f"wrote {path}")


if __name__ == "__main__":
    main()
