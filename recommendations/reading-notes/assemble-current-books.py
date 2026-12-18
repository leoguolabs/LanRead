"""Check complete five-language drafts and stage them for local import."""
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
NOTES = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT / 'recommendations' / 'scripts'))
from guide import validate_for_publication

LANGUAGES = ('zh-Hans', 'en', 'ja', 'ko', 'hi')
FORBIDDEN = re.compile(
    r'PDF|阅读目标|章节脉络|reading goals?|page\s+\d+|第\s*\d+\s*页|'
    r'\d+\s*페이지|\d+\s*ページ|पृष्ठ\s*\d+', re.I
)
BOOKS = {
    'art-of-the-start': {
        'directory': 'art-of-the-start-drafts',
        'work_id': 'OL1847363W',
        'title': 'The Art of the Start',
        'author': 'Guy Kawasaki',
        'edition': 'Guy Kawasaki, The Art of the Start, Portfolio (2004), ISBN 1591840562',
        'chapters': 11,
        'pattern': '{language}-complete.json',
    },
    'javascript-good-parts': {
        'directory': 'javascript-good-parts-drafts',
        'work_id': 'OL9486352W',
        'title': 'JavaScript: The Good Parts',
        'author': 'Douglas Crockford',
        'edition': 'Douglas Crockford, JavaScript: The Good Parts, first edition (2008), ISBN 9780596517748',
        'chapters': 10,
        'pattern': '{language}-complete.json',
    },
    'tufte-visual-display': {
        'directory': 'tufte-visual-display-drafts',
        'work_id': 'OL2824012W',
        'title': 'The Visual Display of Quantitative Information',
        'author': 'Edward R. Tufte',
        'edition': 'Edward R. Tufte, The Visual Display of Quantitative Information, second edition, fifth printing (2007)',
        'chapters': 9,
        'pattern': '{language}-complete.json',
    },
    'society-of-mind': {
        'directory': 'society-of-mind-drafts',
        'work_id': 'OL4981641W',
        'title': 'The society of mind',
        'author': 'Marvin Minsky',
        'edition': 'Marvin Minsky, The Society of Mind, Simon & Schuster edition, ISBN 9780671657130',
        'chapters': 30,
        'pattern': '{language}.json',
    },
    'introduction-statistical-learning-first': {
        'directory': 'islr-drafts',
        'work_id': 'OL25772533W',
        'title': 'Introduction to Statistical Learning',
        'author': 'Gareth James',
        'edition': 'Gareth James et al., An Introduction to Statistical Learning with Applications in R, first edition, corrected eighth printing (2017)',
        'chapters': 10,
        'pattern': '{language}-complete.json',
    },
    'innovators-dilemma': {
        'directory': 'innovators-dilemma-drafts',
        'work_id': 'OL1999873W',
        'title': "The Innovator's Dilemma",
        'author': 'Clayton M. Christensen',
        'edition': 'Clayton M. Christensen, The Innovator’s Dilemma, text including developments through February 2000',
        'chapters': 11,
        'pattern': '{language}-complete.json',
    },
    'how-to-read-a-book': {
        'directory': 'how-to-read-a-book-drafts',
        'work_id': 'OL487444W',
        'title': 'How to Read a Book',
        'author': 'Mortimer J. Adler',
        'edition': 'Mortimer J. Adler and Charles Van Doren, How to Read a Book, revised edition (1972), ISBN 0671212095',
        'chapters': 21,
        'pattern': '{language}-complete.json',
    },
    'effective-java-third': {
        'directory': 'effective-java-drafts',
        'work_id': 'OL6223299W',
        'title': 'Effective Java',
        'author': 'Joshua Bloch',
        'edition': 'Joshua Bloch, Effective Java, third edition (2018), ISBN 9780134685991',
        'chapters': 12,
        'pattern': '{language}-complete.json',
    },
    'phoenix-project': {
        'directory': 'phoenix-project-drafts',
        'work_id': 'OL16806686W',
        'title': 'The Phoenix Project',
        'author': 'Gene Kim',
        'edition': 'Gene Kim, Kevin Behr and George Spafford, The Phoenix Project, 2013 electronic edition, ISBN 9780988262577',
        'chapters': 18,
        'pattern': '{language}-complete.json',
    },
    'coders-at-work': {
        'directory': 'coders-at-work-drafts',
        'work_id': 'OL16301038W',
        'title': 'Coders at Work',
        'author': 'Peter Seibel',
        'edition': 'Peter Seibel, Coders at Work, Apress (2009), electronic ISBN 9781430219491',
        'chapters': 15,
        'pattern': '{language}-complete.json',
    },
    'refactoring-first': {
        'directory': 'refactoring-first-drafts',
        'work_id': 'OL17820325W',
        'title': 'Refactoring',
        'author': 'Martin Fowler',
        'edition': 'Martin Fowler, Refactoring: Improving the Design of Existing Code, first-edition text (1999)',
        'chapters': 15,
        'pattern': '{language}-complete.json',
    },
    'learn-c-hard-way': {
        'directory': 'learn-c-hard-way-drafts',
        'work_id': 'OL20011395W',
        'title': 'Learn C the hard way',
        'author': 'Zed Shaw',
        'edition': 'Zed A. Shaw, Learn C the Hard Way, 2016 text associated with print ISBN 9780321884923',
        'chapters': 18,
        'pattern': '{language}-complete.json',
    },
    'practice-of-programming': {
        'directory': 'practice-of-programming-drafts',
        'work_id': 'OL15333872W',
        'title': 'The Practice of Programming',
        'author': 'Brian W. Kernighan',
        'edition': 'Brian W. Kernighan and Rob Pike, The Practice of Programming, second printing (1999), ISBN 020161586X',
        'chapters': 9,
        'pattern': '{language}-complete.json',
    },
    'programming-collective-intelligence': {
        'directory': 'programming-collective-intelligence-drafts',
        'work_id': 'OL8167707W',
        'title': 'Programming Collective Intelligence',
        'author': 'Toby Segaran',
        'edition': 'Toby Segaran, Programming Collective Intelligence, first edition (2007), ISBN 9780596529321',
        'chapters': 12,
        'pattern': '{language}-complete.json',
    },
    'cuckoos-egg': {
        'directory': 'cuckoos-egg-drafts',
        'work_id': 'OL3741565W',
        'title': 'The Cuckoo’s Egg',
        'author': 'Clifford Stoll',
        'edition': "Clifford Stoll, The Cuckoo's Egg, Doubleday electronic edition, ISBN 9780307819420",
        'chapters': 15,
        'pattern': '{language}-complete.json',
    },
}


def main(slug):
    book = BOOKS[slug]
    entries = json.loads((ROOT / 'server/app/static/discover/data/books.json').read_text(encoding='utf-8'))
    matches = [entry for entry in entries if entry['id'] == book['work_id']]
    if len(matches) != 1 or book['author'] not in matches[0]['authors']:
        raise ValueError(f'{slug}: work ID and author do not match the catalog')
    drafts = NOTES / book['directory']
    prepared = {}
    for language in LANGUAGES:
        path = drafts / book['pattern'].format(language=language)
        draft = json.loads(path.read_text(encoding='utf-8'))
        if draft['language'] != language or len(draft['chapters']) != book['chapters']:
            raise ValueError(f'{slug}/{language}: language or chapter count mismatch')
        if FORBIDDEN.search(json.dumps(draft, ensure_ascii=False)):
            raise ValueError(f'{slug}/{language}: prohibited reader-facing wording')
        for number, chapter in enumerate(draft['chapters'], 1):
            counts = (len(chapter['keywords']), len(chapter['inspectionQuestions']),
                      len(chapter['keySentences']), len(chapter['aiNarrative'].split('\n\n')))
            if counts != (3, 2, 3, 3):
                raise ValueError(f'{slug}/{language}: chapter {number} has counts {counts}')
            chapter['structure'] = []
            chapter['estimatedMinutes'] = 5
        prepared[language] = validate_for_publication({
            'version': 1,
            'workID': book['work_id'],
            'title': book['title'],
            'language': language,
            'edition': book['edition'],
            'summary': draft['summary'],
            'keyPoints': draft['keyPoints'],
            'chapters': draft['chapters'],
        })
    destination = drafts / 'import-ready'
    destination.mkdir(exist_ok=True)
    for language, guide in prepared.items():
        path = destination / f'{slug}.{language}.json'
        path.write_text(json.dumps(guide, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        print(f'{slug}/{language}: {len(guide["chapters"])} chapters staged')


if __name__ == '__main__':
    main(sys.argv[1])
