"""Validate and stage Let Over Lambda guides without publication."""
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
DRAFTS = Path(__file__).resolve().parent / 'let-over-lambda-drafts'
STAGING = DRAFTS / 'import-ready'
sys.path.insert(0, str(ROOT / 'recommendations' / 'scripts'))
from guide import validate_for_publication

LANGUAGES = ('zh-Hans', 'en', 'ja', 'ko', 'hi')
WORK_ID = 'OL15736552W'
FORBIDDEN = re.compile(r'PDF|阅读目标|章节脉络|reading goals?|page\s+\d+|第\s*\d+\s*页|\d+\s*페이지|\d+\s*ページ|पृष्ठ\s*\d+', re.I)


def assemble(language):
    draft = json.loads((DRAFTS / f'{language}-complete.json').read_text(encoding='utf-8'))
    if draft['language'] != language or draft['title'] != 'Let Over Lambda' or len(draft['chapters']) != 12:
        raise ValueError(f'{language}: unexpected language, title, or chapter count')
    if FORBIDDEN.search(json.dumps(draft, ensure_ascii=False)):
        raise ValueError(f'{language}: prohibited reader-facing wording')
    for number, chapter in enumerate(draft['chapters'], 1):
        if not chapter['chapterTitle'].startswith(f'{number} '):
            raise ValueError(f'{language}: unexpected chapter {number}')
        if (len(chapter['keywords']) != 3 or len(chapter['inspectionQuestions']) != 2
                or len(chapter['keySentences']) != 3 or len(chapter['aiNarrative'].split('\n\n')) != 3):
            raise ValueError(f'{language}: incomplete chapter {number}')
        chapter['structure'] = []
        chapter['estimatedMinutes'] = 5
    result = {
        'version': 1,
        'workID': WORK_ID,
        'title': draft['title'],
        'language': language,
        'edition': 'Doug Hoyte, Let Over Lambda, edition 1.0 (2008), ISBN 978-1-4357-1275-1',
        'summary': draft['summary'],
        'keyPoints': draft['keyPoints'],
        'chapters': draft['chapters'],
    }
    return validate_for_publication(result)


def main():
    books = json.loads((ROOT / 'server/app/static/discover/data/books.json').read_text(encoding='utf-8'))
    matches = [book for book in books if book['id'] == WORK_ID]
    if (len(matches) != 1 or ' '.join(matches[0]['title'].casefold().split()) != 'let over lambda'
            or 'Doug Hoyte' not in matches[0]['authors']):
        raise ValueError('Work ID does not match a unique catalog entry')
    guides = {language: assemble(language) for language in LANGUAGES}
    STAGING.mkdir(exist_ok=True)
    for language, guide in guides.items():
        path = STAGING / f'let-over-lambda.{language}.json'
        path.write_text(json.dumps(guide, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        print(f'{language}: {len(guide["chapters"])} units staged')


if __name__ == '__main__':
    main()
