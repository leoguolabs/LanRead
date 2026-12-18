"""Prepare Founders at Work guide files for local import."""
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
DRAFTS = Path(__file__).resolve().parent / 'founders-at-work-drafts'
STAGING = DRAFTS / 'import-ready'
sys.path.insert(0, str(ROOT / 'recommendations' / 'scripts'))
from guide import validate_for_publication

WORK_ID = 'OL16063674W'
LANGUAGES = {'zh-Hans': 'zh', 'en': 'en', 'ja': 'ja', 'ko': 'ko', 'hi': 'hi'}
FORBIDDEN = re.compile(
    r'PDF|reading goals?|chapter structure|page\s+\d+|阅读目标|章节脉络|'
    r'第\s*\d+\s*页|\d+\s*ページ|\d+\s*페이지|पृष्ठ\s*\d+', re.I
)


def assemble(language, draft_language):
    draft = json.loads((DRAFTS / f'{draft_language}-complete.json').read_text(encoding='utf-8'))
    chapters = draft['chapters']
    if len(chapters) != 32 or FORBIDDEN.search(json.dumps(draft, ensure_ascii=False)):
        raise ValueError(f'{language}: invalid chapter count or prohibited wording')
    for number, chapter in enumerate(chapters, 1):
        if not chapter['chapterTitle'].startswith(f'{number} '):
            raise ValueError(f'{language}: unexpected chapter {number}')
        if (len(chapter['keywords']) != 3 or len(chapter['inspectionQuestions']) != 2
                or len(chapter['keySentences']) != 3 or len(chapter['aiNarrative'].split('\n\n')) != 3):
            raise ValueError(f'{language}: incomplete chapter {number}')
        chapter['structure'] = []
        chapter['estimatedMinutes'] = 5
    guide = {
        'version': 1,
        'workID': WORK_ID,
        'title': 'Founders at Work',
        'language': language,
        'edition': 'Jessica Livingston, Founders at Work, Apress first edition (2007), ISBN 1-59059-714-1',
        'summary': draft['summary'],
        'keyPoints': draft['keyPoints'],
        'chapters': chapters,
    }
    return validate_for_publication(guide)


def main():
    books = json.loads((ROOT / 'server/app/static/discover/data/books.json').read_text(encoding='utf-8'))
    matches = [book for book in books if book['id'] == WORK_ID]
    if (len(matches) != 1 or matches[0]['title'].casefold() != 'founders at work'
            or 'Jessica Livingston' not in matches[0]['authors']):
        raise ValueError('Work ID does not uniquely match the expected book and author')
    guides = {language: assemble(language, draft) for language, draft in LANGUAGES.items()}
    STAGING.mkdir(exist_ok=True)
    for language, guide in guides.items():
        target = STAGING / f'founders-at-work.{language}.json'
        target.write_text(json.dumps(guide, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        print(f'{language}: {len(guide["chapters"])} units staged')


if __name__ == '__main__':
    main()
