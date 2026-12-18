"""Stage reviewed five-language Orwell guides without a provenance field."""
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
NOTES = Path(__file__).resolve().parent
DRAFTS = NOTES / 'down-out-paris-london-drafts'
READY = NOTES / 'down-out-paris-london-import-ready'
sys.path.insert(0, str(ROOT / 'recommendations' / 'scripts'))
from guide import validate_for_publication

LANGUAGES = ('zh-Hans', 'en', 'ja', 'ko', 'hi')
introductions = json.loads((NOTES / 'down-out-intros.json').read_text())
introductions['hi'] = json.loads((NOTES / 'down-out-hi-intro.json').read_text())
READY.mkdir(exist_ok=True)
for language in LANGUAGES:
    if language in ('zh-Hans', 'en'):
        draft = json.loads((DRAFTS / f'{language}-complete.json').read_text())
        chapters = draft['chapters']
        introduction = draft
    else:
        directory = NOTES / 'down-out-drafts' if language in ('ja', 'ko') else NOTES
        pattern = f'{language}-*.json' if language in ('ja', 'ko') else 'down-out-hi-[0-9]*.json'
        paths = sorted(directory.glob(pattern))
        chapters = [chapter for path in paths for chapter in json.loads(path.read_text())]
        introduction = introductions[language]
    if len(chapters) != 38:
        raise ValueError(f'{language}: expected 38 chapters, found {len(chapters)}')
    for number, chapter in enumerate(chapters, 1):
        match = re.search(r'\d+', chapter['chapterTitle'])
        if not match or int(match.group()) != number:
            raise ValueError(f'{language}: incorrect chapter order at {number}')
        if (len(chapter['keywords']) != 3 or len(chapter['inspectionQuestions']) != 2
                or len(chapter['keySentences']) != 3 or len(chapter['aiNarrative'].split('\n\n')) < 3):
            raise ValueError(f'{language}: incomplete chapter {number}')
        chapter['structure'] = []
        chapter['estimatedMinutes'] = 5
    guide = {'version': 1, 'workID': 'OL1168030W', 'title': introduction['title'],
             'language': language, 'edition': 'Down and Out in Paris and London (38 chapters)',
             'summary': introduction['summary'], 'keyPoints': introduction['keyPoints'], 'chapters': chapters}
    validate_for_publication(guide)
    (READY / f'{language}.json').write_text(json.dumps(guide, ensure_ascii=False, indent=2) + '\n')
    print(f'{language}: 38 chapters validated')
