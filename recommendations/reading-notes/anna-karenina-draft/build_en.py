from pathlib import Path
import json
import re
import sys

sys.path.insert(0, 'recommendations/scripts')
from guide import validate_for_publication

root = Path('recommendations/reading-notes/anna-karenina-draft')
text = (root / 'en.work.md').read_text()
summary = text.split('## Quick guide\n\n', 1)[1].split('\n\n## 1 ', 1)[0]
sections = re.split(r'\n## (\d+) ', text)[1:]
chapters = []
for number, content in zip(sections[::2], sections[1::2]):
    title, content = content.split('\n', 1)
    keywords, content = content.split('Keywords: ', 1)[1].split('\nQuestions:\n', 1)
    questions, content = content.split('\nKey points:\n', 1)
    sentences, narrative = content.split('\nOverview:\n', 1)
    def bullets(value):
        return [line[2:].strip() for line in value.splitlines() if line.startswith('- ')]
    chapters.append({
        'chapterTitle': title,
        'keywords': keywords.split(', '),
        'inspectionQuestions': bullets(questions),
        'keySentences': bullets(sentences),
        'aiNarrative': narrative.strip(),
        'structure': [],
        'estimatedMinutes': 5,
    })
guide = {
    'version': 1,
    'workID': 'OL17519279W',
    'title': 'Anna Karenina',
    'language': 'en',
    'edition': 'Leo Tolstoy, Anna Karenina, translated by Constance Garnett, Project Gutenberg ebook 1399',
    'basis': 'source',
    'summary': summary,
    'keyPoints': [
        'Notice how the same event changes across characters, and distinguish their guesses from what the novel establishes.',
        'Follow Anna, Dolly, and Kitty as love, marriage, motherhood, and social judgment shape their choices.',
        'Watch Levin seek a direction through his work, his relationships, and his encounters with death.',
    ],
    'chapters': chapters,
}
validate_for_publication(guide)
(root / 'anna-karenina.en.draft.json').write_text(json.dumps(guide, ensure_ascii=False, indent=2) + '\n')
print(f'Validated {len(chapters)} draft units')
