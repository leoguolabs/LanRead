from pathlib import Path
import json
import re
import sys

sys.path.insert(0, 'recommendations/scripts')
from guide import validate_for_publication

root = Path('recommendations/reading-notes/anna-karenina-draft')
text = (root / 'zh-Hans.work.md').read_text()
summary = text.split('## 快速导读\n\n', 1)[1].split('\n\n## 1 ', 1)[0]
sections = re.split(r'\n## (\d+) ', text)[1:]
chapters = []
for number, content in zip(sections[::2], sections[1::2]):
    title, content = content.split('\n', 1)
    keywords, content = content.split('关键词：', 1)[1].split('\n带着问题读：\n', 1)
    questions, content = content.split('\n要点：\n', 1)
    sentences, narrative = content.split('\n章节概览：\n', 1)
    bullet = lambda value: [line[2:].strip() for line in value.splitlines() if line.startswith('- ')]
    chapters.append({
        'chapterTitle': title,
        'keywords': keywords.split('、'),
        'inspectionQuestions': bullet(questions),
        'keySentences': bullet(sentences),
        'aiNarrative': narrative.strip(),
        'structure': [],
        'estimatedMinutes': 5,
    })
guide = {
    'version': 1,
    'workID': 'OL17519279W',
    'title': '安娜·卡列尼娜',
    'language': 'zh-Hans',
    'edition': 'Leo Tolstoy, Anna Karenina, translated by Constance Garnett, Project Gutenberg ebook 1399',
    'basis': 'source',
    'summary': summary,
    'keyPoints': [
        '留意同一件事在不同人物眼中怎样变化，也区分人物的猜测与小说呈现的事实。',
        '跟随安娜、多莉和吉提各自的处境，观察爱情、婚姻、母职与社会评价如何影响选择。',
        '留意列文面对土地、亲人和死亡时的困惑，以及他如何在日常生活中寻找方向。',
    ],
    'chapters': chapters,
}
validate_for_publication(guide)
(root / 'anna-karenina.zh-Hans.draft.json').write_text(json.dumps(guide, ensure_ascii=False, indent=2) + '\n')
print(f'Validated {len(chapters)} draft units')
