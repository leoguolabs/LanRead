"""Check complete five-language drafts and stage them for local import."""
import json
from pathlib import Path
import re
import sys
from urllib.parse import urlsplit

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
    'name-of-wind-rothfuss': {
        'directory': 'name-of-wind-drafts',
        'work_id': 'OL8479867W',
        'title': 'The Name of the Wind',
        'author': 'Patrick Rothfuss',
        'edition': 'Patrick Rothfuss, The Name of the Wind, third-party electronic text, edition correspondence unconfirmed',
        'chapters': 94,
        'pattern': '{language}-complete.json',
    },
    'permutation-city-egan': {
        'directory': 'permutation-city-drafts',
        'work_id': 'OL115336W',
        'title': 'Permutation City',
        'author': 'Greg Egan',
        'edition': 'Greg Egan, Permutation City, third-party electronic text, edition correspondence unconfirmed',
        'chapters': 34,
        'pattern': '{language}-complete.json',
    },
    'deepness-vinge': {
        'directory': 'deepness-vinge-drafts',
        'work_id': 'OL1975705W',
        'title': 'A Deepness in the Sky',
        'author': 'Vernor Vinge',
        'edition': 'Vernor Vinge, A Deepness in the Sky, third-party online text, edition unidentified',
        'chapters': 68,
        'pattern': '{language}-complete.json',
    },
    'sapiens-harari': {
        'directory': 'sapiens-drafts',
        'work_id': 'OL17075811W',
        'title': 'Sapiens',
        'author': 'Yuval Noah Harari',
        'edition': 'Yuval Noah Harari, Sapiens, Signal Books English text marked 2014, edition correspondence unconfirmed',
        'chapters': 20,
        'pattern': '{language}-complete.json',
    },
    'seveneves-stephenson': {
        'directory': 'seveneves-drafts',
        'work_id': 'OL17829905W',
        'title': 'Seveneves',
        'author': 'Neal Stephenson',
        'edition': 'Neal Stephenson, Seveneves, HarperCollins electronic edition marked May 2015, ISBN 9780062190413',
        'chapters': 29,
        'pattern': '{language}-complete.json',
    },
    'anathem-stephenson': {
        'directory': 'anathem-drafts',
        'work_id': 'OL14911626W',
        'title': 'Anathem',
        'author': 'Neal Stephenson',
        'edition': 'Neal Stephenson, Anathem, third-party electronic text, edition correspondence unconfirmed',
        'chapters': 13,
        'pattern': '{language}-complete.json',
    },
    'surely-joking-feynman': {
        'directory': 'surely-joking-drafts',
        'work_id': 'OL514629W',
        'title': '"Surely You\'re Joking, Mr. Feynman"',
        'author': 'Richard Phillips Feynman',
        'edition': 'Richard P. Feynman, as told to Ralph Leighton, Norton edition marked 1997, ISBN 9780393316049',
        'chapters': 40,
        'pattern': '{language}-complete.json',
    },
    'deep-learning-goodfellow': {
        'directory': 'deep-learning-drafts',
        'work_id': 'OL17801809W',
        'title': 'Deep Learning',
        'author': 'Ian Goodfellow',
        'edition': 'Ian Goodfellow, Yoshua Bengio and Aaron Courville, Deep Learning, third-party compilation of the online text, exact edition unidentified',
        'chapters': 20,
        'pattern': '{language}-complete.json',
    },
    'inmates-asylum': {
        'directory': 'inmates-asylum-drafts',
        'work_id': 'OL58154W',
        'title': 'The inmates are running the asylum',
        'author': 'Alan Cooper',
        'edition': 'Alan Cooper, The Inmates Are Running the Asylum, Sams Publishing (2004), ISBN 0672326140',
        'chapters': 14,
        'pattern': '{language}-complete.json',
    },
    'blood-meridian': {
        'directory': 'blood-meridian-drafts',
        'work_id': 'OL40879W',
        'title': 'Blood Meridian',
        'author': 'Cormac McCarthy',
        'edition': 'Cormac McCarthy, Blood Meridian, third-party electronic text, edition unidentified',
        'chapters': 24,
        'pattern': '{language}-complete.json',
    },
    'the-box': {
        'directory': 'the-box-drafts',
        'work_id': 'OL4988033W',
        'title': 'The Box',
        'author': 'Marc Levinson',
        'edition': 'Marc Levinson, The Box, Princeton University Press (2006), ISBN 9780691123240',
        'chapters': 14,
        'pattern': '{language}-complete.json',
    },
    'typographic-style': {
        'directory': 'typographic-style-drafts',
        'work_id': 'OL854086W',
        'title': 'The Elements of Typographic Style',
        'author': 'Robert Bringhurst',
        'edition': 'Robert Bringhurst, The Elements of Typographic Style, version 3.0 (2004), ISBN 0881792055',
        'chapters': 11,
        'pattern': '{language}-complete.json',
    },
    'red-plenty': {
        'directory': 'red-plenty-drafts',
        'work_id': 'OL15919521W',
        'title': 'Red Plenty',
        'author': 'Francis Spufford',
        'edition': 'Francis Spufford, Red Plenty, electronic text marked 2010, edition not identified',
        'chapters': 18,
        'pattern': '{language}-complete.json',
    },
    'moonwalking-with-einstein': {
        'directory': 'moonwalking-drafts',
        'work_id': 'OL15683431W',
        'title': 'Moonwalking with Einstein',
        'author': 'Joshua Foer',
        'edition': 'Joshua Foer, Moonwalking with Einstein, Penguin Press electronic edition (2011), ISBN 9781101475973',
        'chapters': 11,
        'pattern': '{language}-complete.json',
    },
    'feynman-what-care': {
        'directory': 'feynman-what-care-drafts',
        'work_id': 'OL514628W',
        'title': 'What Do You Care What Other People Think?',
        'author': 'Richard Phillips Feynman',
        'edition': 'Richard P. Feynman and Ralph Leighton, What Do You Care What Other People Think?, Penguin electronic edition (2007), ISBN 9780141937588',
        'chapters': 23,
        'pattern': '{language}-complete.json',
    },
    'computer-networks-fifth': {
        'directory': 'computer-networks-fifth-drafts',
        'work_id': 'OL1970691W',
        'title': 'Computer Networks',
        'author': 'Andrew S. Tanenbaum',
        'edition': 'Andrew S. Tanenbaum and David J. Wetherall, Computer Networks, fifth edition (2011), ISBN 9780132126953',
        'chapters': 46,
        'pattern': '{language}-complete.json',
    },
    'ubik': {
        'directory': 'ubik-drafts',
        'work_id': 'OL2172454W',
        'title': 'Ubik',
        'author': 'Philip K. Dick',
        'edition': 'Philip K. Dick, Ubik, electronic text, edition not identified',
        'chapters': 17,
        'pattern': '{language}-complete.json',
    },
    'god-delusion': {
        'directory': 'god-delusion-drafts',
        'work_id': 'OL1966485W',
        'title': 'The God Delusion',
        'author': 'Richard Dawkins',
        'edition': 'Richard Dawkins, The God Delusion, Bantam Press (2006), ISBN 9780593055489',
        'chapters': 10,
        'pattern': '{language}-complete.json',
    },
    'clean-architecture': {
        'directory': 'clean-architecture-drafts',
        'work_id': 'OL19809141W',
        'title': 'Clean Architecture',
        'author': 'Robert C. Martin',
        'edition': 'Robert C. Martin, Clean Architecture, Pearson (copyright 2018), ISBN 9780134494166',
        'chapters': 17,
        'pattern': '{language}-complete.json',
    },
    'signal-and-noise': {
        'directory': 'signal-and-noise-drafts',
        'work_id': 'OL16700318W',
        'title': 'The Signal and the Noise',
        'author': 'Nate Silver',
        'edition': 'Nate Silver, The Signal and the Noise, Penguin electronic edition (2012), ISBN 9781101595954',
        'chapters': 13,
        'pattern': '{language}-complete.json',
    },
    'flowers-for-algernon': {
        'directory': 'flowers-for-algernon-drafts',
        'work_id': 'OL515754W',
        'title': 'Flowers for Algernon',
        'author': 'Daniel Keyes',
        'edition': 'Daniel Keyes, Flowers for Algernon, novel text associated with Harvest edition, ISBN 9780156030083',
        'chapters': 12,
        'pattern': '{language}-complete.json',
    },
    'why-nations-fail': {
        'directory': 'why-nations-fail-drafts',
        'work_id': 'OL16568759W',
        'title': 'Why Nations Fail',
        'author': 'Daron Acemoglu',
        'edition': 'Daron Acemoglu and James A. Robinson, Why Nations Fail, Crown electronic edition (2012), ISBN 9780307719232',
        'chapters': 15,
        'pattern': '{language}-complete.json',
    },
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


def main(slug, replace_reviewed_chapters=False):
    book = BOOKS[slug]
    entries = json.loads((ROOT / 'server/app/static/discover/data/books.json').read_text(encoding='utf-8'))
    matches = [entry for entry in entries if entry['id'] == book['work_id']]
    if len(matches) != 1 or book['author'] not in matches[0]['authors']:
        raise ValueError(f'{slug}: work ID and author do not match the catalog')
    drafts = NOTES / book['directory']
    index = json.loads((ROOT / 'server/app/static/discover/data/guides.json').read_text(encoding='utf-8'))
    overview_sources_path = drafts / 'overview-sources.json'
    overview_sources = (json.loads(overview_sources_path.read_text(encoding='utf-8'))
                        if overview_sources_path.exists() else {})
    prepared = {}
    for language in LANGUAGES:
        path = drafts / book['pattern'].format(language=language)
        draft = json.loads(path.read_text(encoding='utf-8'))
        if draft['language'] != language or len(draft['chapters']) != book['chapters']:
            raise ValueError(f'{slug}/{language}: language or chapter count mismatch')
        current_hash = index.get(book['work_id'], {}).get(language)
        current_path = ROOT / 'server/app/static/discover/data/guides' / f'{current_hash}.json'
        current = json.loads(current_path.read_text(encoding='utf-8')) if current_hash and current_path.exists() else None
        overview_unchanged = (current is not None and draft['summary'] == current['summary']
                              and draft['keyPoints'] == current['keyPoints'])
        if not overview_unchanged:
            source = overview_sources.get(language, {})
            source_url = source.get('sourceURL', '')
            attribution = source.get('attribution', '')
            parsed = urlsplit(source_url)
            if (parsed.scheme not in ('http', 'https') or not parsed.hostname or not attribution
                    or source_url not in draft['summary'] or attribution not in draft['summary']):
                raise ValueError(f'{slug}/{language}: new or changed overview requires a sourced, attributed '
                                 f'overview in {overview_sources_path}')
        if FORBIDDEN.search(json.dumps(draft, ensure_ascii=False)):
            raise ValueError(f'{slug}/{language}: prohibited reader-facing wording')
        for number, chapter in enumerate(draft['chapters'], 1):
            counts = (len(chapter['keywords']), len(chapter['inspectionQuestions']),
                      len(chapter['keySentences']), len(chapter['aiNarrative'].split('\n\n')))
            if counts != (3, 2, 3, 3):
                raise ValueError(f'{slug}/{language}: chapter {number} has counts {counts}')
            chapter['structure'] = []
            chapter['estimatedMinutes'] = 5
        if (current is not None and draft['chapters'] != current['chapters']
                and not replace_reviewed_chapters):
            raise ValueError(
                f'{slug}/{language}: draft chapters differ from the current guide; '
                'review the differences before using --replace-reviewed-chapters'
            )
        prepared[language] = validate_for_publication({
            'version': 1,
            'workID': book['work_id'],
            'title': book['title'],
            'language': language,
            # Keep the reviewed reader-facing edition when restaging an existing guide.
            'edition': current['edition'] if current is not None else book['edition'],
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
    if len(sys.argv) not in (2, 3) or (len(sys.argv) == 3 and sys.argv[2] != '--replace-reviewed-chapters'):
        raise SystemExit('Usage: assemble-current-books.py SLUG [--replace-reviewed-chapters]')
    main(sys.argv[1], replace_reviewed_chapters=len(sys.argv) == 3)
