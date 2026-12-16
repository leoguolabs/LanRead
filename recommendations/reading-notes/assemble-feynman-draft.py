"""Build local review candidates without touching published guides or their index."""
import argparse
import copy
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'scripts'))
from guide import validate_for_publication

LANGUAGES = ('zh-Hans', 'en', 'ja', 'ko', 'hi')
TITLES = {
    'zh-Hans': '费曼物理学讲义（第一至三卷）',
    'en': 'The Feynman Lectures on Physics, Volumes I–III',
    'ja': 'ファインマン物理学 第 I–III 巻',
    'ko': '파인만의 물리학 강의 제1–3권',
    'hi': 'फ़ाइनमैन भौतिकी व्याख्यान, खंड I–III',
}
BOOK_POINTS = {
    'ko': [
        '본편 세 권은 역학·복사·열, 전자기학과 물질, 양자역학을 다룬다.',
        '파인만은 구체적인 사례와 수학적 모형으로 설명하면서 실험과 근사의 조건을 살핀다.',
        '일부 과학 설명은 강의 당시의 지식이므로 이후의 발견과 구분해 읽어야 한다.',
    ],
    'hi': [
        'तीनों मुख्य खंड यांत्रिकी, विकिरण और ऊष्मा; विद्युतचुंबकत्व और पदार्थ; तथा क्वांटम यांत्रिकी पर हैं।',
        'फ़ाइनमैन ठोस उदाहरण और गणितीय मॉडल से समझाते हुए प्रयोग तथा सन्निकटन की शर्तें जाँचते हैं।',
        'कुछ वैज्ञानिक विवरण व्याख्यान के समय के हैं और उन्हें बाद की खोजों से अलग समझना चाहिए।',
    ],
}
CHAPTER_FIELDS = ('chapterTitle', 'aiNarrative', 'keySentences', 'keywords', 'inspectionQuestions')


def load(path):
    return json.loads(path.read_text(encoding='utf-8'))


def check_order(chapters, volume, language):
    if language == 'zh-Hans':
        chinese_volume = {'I': '一', 'II': '二', 'III': '三'}[volume]
        pattern = rf'第\s*{chinese_volume}\s*卷\s*第\s*(\d+)\s*章'
    elif language == 'en':
        pattern = rf'Volume\s+{volume},\s*Chapter\s+(\d+)\b'
    elif language == 'ja':
        japanese_volume = {'I': r'(?:I|1|一)', 'II': r'(?:II|2|二)', 'III': r'(?:III|3|三)'}[volume]
        pattern = rf'第\s*{japanese_volume}\s*巻\s*第\s*(\d+)\s*章'
    elif language == 'ko':
        numeric_volume = {'I': 1, 'II': 2, 'III': 3}[volume]
        pattern = rf'제\s*{numeric_volume}\s*권\s*(?:제\s*)?(\d+)\s*장'
    else:
        pattern = rf'खंड\s*{volume},\s*अध्याय\s*(\d+)'
    for number, chapter in enumerate(chapters, 1):
        match = re.search(pattern, chapter['chapterTitle'], re.IGNORECASE)
        if not match or int(match.group(1)) != number:
            raise ValueError(f'{language} volume {volume}: chapter {number} has unexpected title {chapter["chapterTitle"]!r}')


def build(language):
    if language == 'zh-Hans':
        volume_one = load(ROOT / 'reading-notes' / 'feynman-volume-i-draft' / 'zh-Hans.individual.json')
        metadata = load(ROOT / 'reading-notes' / 'feynman-guide-zh-Hans.intro.json')
        summary, points = metadata['summary'], metadata['keyPoints']
    elif language in ('en', 'ja'):
        first = load(ROOT / 'reading-notes' / f'feynman-volume-1.{language}.draft.json')
        summary, points = first['bookSummary'], first['bookKeyPoints']
    else:
        first = load(ROOT / 'reading-notes' / 'feynman-volume-i-draft' / f'{language}.individual.json')
        summary, points = first['summary'], BOOK_POINTS[language]
    if language != 'zh-Hans':
        volume_one = first['chapters']
    volume_two = []
    for number in range(1, 43):
        path = ROOT / 'drafts' / 'feynman-lectures' / f'volume-ii-chapter-{number:02}.json'
        volume_two.append(load(path)[language])
    third = load(ROOT / 'reading-notes' / 'feynman-volume-iii-draft' / f'{language}.individual.json')
    volume_three = third['chapters']
    for volume, chapters, expected in (('I', volume_one, 52), ('II', volume_two, 42), ('III', volume_three, 21)):
        if len(chapters) != expected:
            raise ValueError(f'{language} volume {volume}: expected {expected} chapters, found {len(chapters)}')
        check_order(chapters, volume, language)
    chapters = []
    for raw in [*volume_one, *volume_two, *volume_three]:
        item = {field: copy.deepcopy(raw[field]) for field in CHAPTER_FIELDS}
        item['structure'] = []
        item['estimatedMinutes'] = raw.get('estimatedMinutes', 15)
        chapters.append(item)
    guide = {
        'version': 1,
        'workID': 'OL514630W',
        'title': TITLES[language],
        'language': language,
        'edition': 'The Feynman Lectures on Physics, New Millennium Edition, Caltech online edition, Volumes I–III',
        'summary': summary,
        'keyPoints': points,
        'chapters': chapters,
        'basis': 'source',
    }
    validate_for_publication(guide)
    visible = json.dumps(guide, ensure_ascii=False)
    if re.search(r'\bPDF\b|阅读目标|翻到\s*\d+\s*页', visible, re.IGNORECASE):
        raise ValueError(f'{language}: prohibited page or reading-goal text')
    return guide


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('languages', nargs='+', choices=LANGUAGES)
    args = parser.parse_args()
    output = ROOT / 'reading-notes' / 'feynman-merged-draft'
    output.mkdir(parents=True, exist_ok=True)
    for language in args.languages:
        guide = build(language)
        path = output / f'{language}.json'
        path.write_text(json.dumps(guide, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        print(f'{language}: {len(guide["chapters"])} chapters, strict structure valid -> {path}')


if __name__ == '__main__':
    main()
