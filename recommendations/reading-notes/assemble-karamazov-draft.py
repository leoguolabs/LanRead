"""Assemble local review candidates only; never writes the published site or index."""
import argparse
import copy
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
DRAFT = ROOT / 'reading-notes' / 'karamazov-individual-draft'
ZH_DRAFT = ROOT / 'reading-notes' / 'brothers-karamazov-draft'
OUTPUT = ROOT / 'reading-notes' / 'karamazov-merged-draft'
sys.path.insert(0, str(ROOT / 'scripts'))
from guide import validate_for_publication

LANGUAGES = ('zh-Hans', 'en', 'ja', 'ko', 'hi')
COUNTS = (5, 8, 11, 7, 7, 3, 4, 8, 9, 7, 10, 14, 3)
ROMAN = ('I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI', 'XII')
CHINESE = ('一', '二', '三', '四', '五', '六', '七', '八', '九', '十', '十一', '十二')
FIELDS = ('chapterTitle', 'aiNarrative', 'keySentences', 'keywords', 'inspectionQuestions')
TITLES = {'zh-Hans': '卡拉马佐夫兄弟', 'en': 'The Brothers Karamazov', 'ja': 'カラマーゾフの兄弟', 'ko': '카라마조프가의 형제들', 'hi': 'करामाज़ोव बंधु'}


def read(path):
    return json.loads(path.read_text(encoding='utf-8'))


def chapter_file(language, part):
    name = 'epilogue' if part == 13 else f'book-{part:02}'
    if language == 'zh-Hans':
        return ZH_DRAFT / f'zh-Hans.{name}.json'
    suffix = 'en-ja' if language in ('en', 'ja') else language
    return DRAFT / f'{name}.{suffix}.json'


def check_order(chapters, part, language):
    if part == 13:
        prefixes = {'zh-Hans': r'尾声\s*第\s*(\d+)\s*章', 'en': r'Epilogue,\s*Chapter\s*(\d+)', 'ja': r'エピローグ\s*第\s*(\d+)\s*章', 'ko': r'(?:에필로그|맺음말|후기|에필로그)\s*(?:제\s*)?(\d+)\s*장', 'hi': r'(?:उपसंहार|उपसंहारा)\s*,?\s*(?:अध्याय\s*)?(\d+)'}
        pattern = prefixes[language]
    else:
        hindi_part = str(part).translate(str.maketrans('0123456789', '०१२३४५६७८९'))
        prefixes = {
            'zh-Hans': rf'第\s*(?:{CHINESE[part-1]}|{part})\s*卷\s*第\s*(\d+)\s*章',
            'en': rf'Book\s+{ROMAN[part-1]},\s*Chapter\s*(\d+)',
            'ja': rf'第\s*{part}\s*巻\s*第\s*(\d+)\s*章',
            'ko': rf'제\s*{part}\s*(?:권|편)\s*(?:제\s*)?(\d+)\s*장',
            'hi': rf'(?:पुस्तक|खंड)\s*(?:{part}|{hindi_part})\s*,?\s*अध्याय\s*(\d+)',
        }
        pattern = prefixes[language]
    for number, chapter in enumerate(chapters, 1):
        match = re.search(pattern, chapter['chapterTitle'], re.IGNORECASE)
        if not match or int(match.group(1)) != number:
            raise ValueError(f'{language} part {part} chapter {number}: unexpected title {chapter["chapterTitle"]!r}')


def build(language):
    intro = DRAFT / f'{language}.intro.json'
    paths = [(part, chapter_file(language, part)) for part in range(1, 14)]
    missing = [str(path.relative_to(ROOT)) for _, path in paths if not path.is_file()]
    if not intro.is_file():
        missing.insert(0, str(intro.relative_to(ROOT)))
    if missing:
        raise FileNotFoundError('\n  '.join(missing))
    book = read(intro)
    chapters = []
    for (part, path), expected in zip(paths, COUNTS):
        source = read(path)
        raw = source[language] if language in ('en', 'ja') else source
        if len(raw) != expected:
            raise ValueError(f'{language} part {part}: expected {expected} chapters, got {len(raw)}')
        check_order(raw, part, language)
        for chapter in raw:
            item = {field: copy.deepcopy(chapter[field]) for field in FIELDS}
            item['structure'] = []
            item['estimatedMinutes'] = chapter.get('estimatedMinutes', 15)
            chapters.append(item)
    guide = {
        'version': 1,
        'workID': 'OL24600223W',
        'title': TITLES[language],
        'language': language,
        'edition': 'Fyodor Dostoyevsky, The Brothers Karamazov, translated by Constance Garnett, Lowell Press, Project Gutenberg #28054',
        'summary': book['summary'],
        'keyPoints': book['keyPoints'],
        'chapters': chapters,
        'basis': 'source',
    }
    validate_for_publication(guide)
    visible = json.dumps({k: v for k, v in guide.items() if k != 'edition'}, ensure_ascii=False)
    if re.search(r'\bPDF\b|阅读目标|翻到\s*\d+\s*页', visible, re.IGNORECASE):
        raise ValueError(f'{language}: prohibited page or reading-goal text')
    return guide


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('languages', nargs='+', choices=LANGUAGES)
    args = parser.parse_args()
    OUTPUT.mkdir(parents=True, exist_ok=True)
    failed = False
    for language in args.languages:
        try:
            guide = build(language)
        except (FileNotFoundError, KeyError, ValueError, json.JSONDecodeError) as error:
            print(f'{language}: NOT BUILT — {error}', file=sys.stderr)
            failed = True
            continue
        path = OUTPUT / f'{language}.json'
        path.write_text(json.dumps(guide, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        print(f'{language}: {len(guide["chapters"])} chapters validated -> {path}')
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
