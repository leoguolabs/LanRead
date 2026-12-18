"""Assemble complete, reviewed language drafts for Candide without publishing."""
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
NOTES = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT / "recommendations" / "scripts"))
from guide import validate_for_publication

LANGS = ("zh-Hans", "en", "ja", "ko", "hi")


def chapter_files(language):
    files = list(NOTES.glob(f"candide-{language}-*.json"))
    files += list(NOTES.glob(f"candide.{language}.*.json"))
    local_name = "zh" if language == "zh-Hans" else language
    files += list((NOTES / "candide-draft").glob(f"{local_name}-*.json"))
    files = [path for path in files if re.search(r"[.-]\d+[.-]\d+\.json$", path.name)]
    return sorted(files, key=lambda path: int(re.search(r"[.-](\d+)[.-]\d+\.json$", path.name).group(1)))


def assemble(language):
    chapters = []
    consolidated = NOTES / "candide-draft" / f"{language}.json"
    if language == "hi" and consolidated.exists():
        chapters = json.loads(consolidated.read_text())["chapters"]
    else:
        for path in chapter_files(language):
            part = json.loads(path.read_text())
            if not isinstance(part, list):
                raise ValueError(f"Expected a chapter array in {path}")
            chapters.extend(part)
    if len(chapters) != 30:
        raise ValueError(f"{language}: found {len(chapters)} of 30 chapters")
    for number, chapter in enumerate(chapters, 1):
        title = chapter["chapterTitle"]
        found = re.search(r"\d+", title)
        chinese = re.search(r"第([一二三四五六七八九十]+)章", title)
        if found:
            actual = int(found.group())
        elif chinese:
            values = {"一": 1, "二": 2, "三": 3, "四": 4, "五": 5, "六": 6, "七": 7, "八": 8, "九": 9}
            text = chinese.group(1)
            if "十" in text:
                tens, ones = text.split("十")
                actual = (values.get(tens, 1) * 10) + values.get(ones, 0)
            else:
                actual = values[text]
        else:
            actual = None
        if actual != number:
            raise ValueError(f"{language}: expected chapter {number}, found {title}")
        chapter["structure"] = []
        chapter["estimatedMinutes"] = 5
    intro_path = NOTES / f"candide-{language}-intro.json"
    if not intro_path.exists():
        local_name = "zh" if language == "zh-Hans" else language
        intro_path = NOTES / "candide-draft" / f"{local_name}-intro.json"
        if not intro_path.exists():
            intro_path = consolidated
    intro = json.loads(intro_path.read_text())
    result = {
        "version": 1,
        "workID": "OL100672W",
        "title": intro["title"],
        "language": language,
        "edition": "Voltaire, Candide, Modern Library English translation, Project Gutenberg 19942",
        "basis": "source",
        "summary": intro["summary"],
        "keyPoints": intro["keyPoints"],
        "chapters": chapters,
    }
    validate_for_publication(result)
    return result


def main():
    guides = {}
    failures = []
    for language in LANGS:
        try:
            guides[language] = assemble(language)
            print(f"{language}: 30 chapters ready")
        except (OSError, KeyError, ValueError) as error:
            failures.append(f"{language}: {error}")
            print(failures[-1])
    if failures:
        raise SystemExit(1)
    for language, item in guides.items():
        path = ROOT / "recommendations" / "guides" / f"candide.{language}.json"
        path.write_text(json.dumps(item, ensure_ascii=False, indent=2) + "\n")
        print(f"wrote {path}")


if __name__ == "__main__":
    main()
