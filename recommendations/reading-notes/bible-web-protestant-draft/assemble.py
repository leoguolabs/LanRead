"""Assemble a complete, checked 66-book draft without publishing it."""
import argparse
import json
from pathlib import Path
import re
import sys

DRAFT = Path(__file__).resolve().parent
ROOT = DRAFT.parents[2]
sys.path.insert(0, str(ROOT / "recommendations" / "scripts"))
from guide import validate_for_publication

BOOKS = [
    ("genesis", 50), ("exodus", 40), ("leviticus", 27), ("numbers", 36),
    ("deuteronomy", 34), ("joshua", 24), ("judges", 21), ("ruth", 4),
    ("1samuel", 31), ("2samuel", 24), ("1kings", 22), ("2kings", 25),
    ("1chronicles", 29), ("2chronicles", 36), ("ezra", 10), ("nehemiah", 13),
    ("esther", 10), ("job", 42), ("psalms", 150), ("proverbs", 31),
    ("ecclesiastes", 12), ("song-of-songs", 8), ("isaiah", 66),
    ("jeremiah", 52), ("lamentations", 5), ("ezekiel", 48), ("daniel", 12),
    ("hosea", 14), ("joel", 3), ("amos", 9), ("obadiah", 1), ("jonah", 4),
    ("micah", 7), ("nahum", 3), ("habakkuk", 3), ("zephaniah", 3),
    ("haggai", 2), ("zechariah", 14), ("malachi", 4), ("matthew", 28),
    ("mark", 16), ("luke", 24), ("john", 21), ("acts", 28), ("romans", 16),
    ("1corinthians", 16), ("2corinthians", 13), ("galatians", 6),
    ("ephesians", 6), ("philippians", 4), ("colossians", 4),
    ("1thessalonians", 5), ("2thessalonians", 3), ("1timothy", 6),
    ("2timothy", 4), ("titus", 3), ("philemon", 1), ("hebrews", 13),
    ("james", 5), ("1peter", 5), ("2peter", 3), ("1john", 5),
    ("2john", 1), ("3john", 1), ("jude", 1), ("revelation", 22),
]
LANGUAGES = ("zh-Hans", "en", "ja", "ko", "hi")
JAPANESE_NAMES = {
    "song-of-songs": "雅歌", "isaiah": "イザヤ書", "jeremiah": "エレミヤ書",
    "lamentations": "哀歌", "ezekiel": "エゼキエル書", "daniel": "ダニエル書",
    "hosea": "ホセア書", "joel": "ヨエル書", "amos": "アモス書",
    "obadiah": "オバデヤ書", "jonah": "ヨナ書", "micah": "ミカ書",
    "nahum": "ナホム書", "habakkuk": "ハバクク書", "zephaniah": "ゼファニヤ書",
    "haggai": "ハガイ書", "zechariah": "ゼカリヤ書", "malachi": "マラキ書",
    "matthew": "マタイによる福音書", "mark": "マルコによる福音書",
    "luke": "ルカによる福音書", "john": "ヨハネによる福音書", "acts": "使徒言行録",
    "romans": "ローマの信徒への手紙", "1corinthians": "コリントの信徒への手紙一",
    "2corinthians": "コリントの信徒への手紙二", "galatians": "ガラテヤの信徒への手紙",
    "ephesians": "エフェソの信徒への手紙", "philippians": "フィリピの信徒への手紙",
    "colossians": "コロサイの信徒への手紙", "1thessalonians": "テサロニケの信徒への手紙一",
    "2thessalonians": "テサロニケの信徒への手紙二", "1timothy": "テモテへの手紙一",
    "2timothy": "テモテへの手紙二", "titus": "テトスへの手紙", "philemon": "フィレモンへの手紙",
    "hebrews": "ヘブライ人への手紙", "james": "ヤコブの手紙", "1peter": "ペトロの手紙一",
    "2peter": "ペトロの手紙二", "1john": "ヨハネの手紙一", "2john": "ヨハネの手紙二",
    "3john": "ヨハネの手紙三", "jude": "ユダの手紙", "revelation": "ヨハネの黙示録",
}
PATTERN = re.compile(r"^(?P<lang>zh-Hans|en|ja|ko|hi)\.(?P<slug>[a-z0-9-]+?)-(?P<start>\d+)(?:-(?P<end>\d+))?\.json$")


def chinese_number(value):
    digits = {"零": 0, "〇": 0, "一": 1, "二": 2, "三": 3, "四": 4, "五": 5,
              "六": 6, "七": 7, "八": 8, "九": 9}
    if value.isdecimal():
        return int(value)
    total = 0
    current = 0
    for char in value:
        if char in digits:
            current = digits[char]
        elif char in ("十", "百"):
            total += (current or 1) * (10 if char == "十" else 100)
            current = 0
        else:
            raise ValueError(f"Unrecognized Chinese chapter number: {value}")
    return total + current


def chapter_number(title):
    prefix = re.split(r"[·—:：]", title, maxsplit=1)[0]
    chinese = re.search(r"第([零〇一二三四五六七八九十百0-9]+)[章节篇]", prefix)
    if chinese:
        return chinese_number(chinese.group(1))
    numbers = re.findall(r"\d+", prefix)
    if not numbers:
        raise ValueError(f"Cannot identify chapter number: {title}")
    return int(numbers[-1])


def collect(language):
    parts = {}
    for path in DRAFT.glob(f"{language}.*.json"):
        if path.name.endswith(".intro.json"):
            continue
        match = PATTERN.fullmatch(path.name)
        if not match:
            raise ValueError(f"Unexpected draft filename: {path.name}")
        slug = match.group("slug")
        if slug == "song":
            slug = "song-of-songs"
        start = int(match.group("start"))
        end = int(match.group("end") or start)
        value = json.loads(path.read_text())
        chapters = value["chapters"]
        if len(chapters) != end - start + 1:
            raise ValueError(f"Incorrect chapter range: {path.name}")
        for number, chapter in enumerate(chapters, start):
            actual = chapter_number(chapter["chapterTitle"])
            if actual != number:
                raise ValueError(f"{path.name}: expected chapter {number}, title says {actual}")
        book = value.get("book") or (JAPANESE_NAMES.get(slug) if language == "ja" else None)
        if not book:
            raise ValueError(f"Missing book name: {path.name}")
        parts.setdefault(slug, []).append((start, end, book, chapters))

    assembled = []
    expected_slugs = {slug for slug, _ in BOOKS}
    if set(parts) - expected_slugs:
        raise ValueError(f"Unexpected books: {sorted(set(parts) - expected_slugs)}")
    for slug, expected_count in BOOKS:
        cursor = 1
        for start, end, book, chapters in sorted(parts.get(slug, [])):
            if start != cursor:
                raise ValueError(f"{language} {slug}: expected chapter {cursor}, found {start}")
            for chapter in chapters:
                item = dict(chapter)
                if not item["chapterTitle"].startswith(book):
                    item["chapterTitle"] = f"{book} · {item['chapterTitle']}"
                item["structure"] = []
                item["estimatedMinutes"] = 3
                assembled.append(item)
            cursor = end + 1
        if cursor != expected_count + 1:
            raise ValueError(f"{language} {slug}: got {cursor - 1} of {expected_count} chapters")
    intro = json.loads((DRAFT / f"{language}.intro.json").read_text())
    guide = {
        "version": 1,
        "workID": "OL17732W",
        "title": intro["title"],
        "language": language,
        "edition": "World English Bible Protestant Edition (66 books)",
        "basis": "source",
        "summary": intro["summary"],
        "keyPoints": intro["keyPoints"],
        "chapters": assembled,
    }
    validate_for_publication(guide)
    return guide


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--write", action="store_true", help="write complete guides after all languages validate")
    args = parser.parse_args()
    guides = {}
    errors = []
    for language in LANGUAGES:
        try:
            guides[language] = collect(language)
            print(f"{language}: {len(guides[language]['chapters'])} chapters structurally valid")
        except (KeyError, ValueError, json.JSONDecodeError) as error:
            errors.append(f"{language}: {error}")
            print(errors[-1])
    if errors:
        raise SystemExit(1)
    if args.write:
        out = ROOT / "recommendations" / "guides"
        out.mkdir(parents=True, exist_ok=True)
        for language, guide in guides.items():
            path = out / f"bible.{language}.json"
            path.write_text(json.dumps(guide, ensure_ascii=False, indent=2) + "\n")
            print(f"wrote {path}")


if __name__ == "__main__":
    main()
