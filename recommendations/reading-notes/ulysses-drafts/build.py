# coding: utf-8

from pathlib import Path
import json, re, sys
sys.path.insert(0, 'recommendations/scripts')
from guide import validate
base = Path('recommendations/reading-notes/ulysses-drafts')
meta = {
'zh-Hans': ('尤利西斯', '1904 年 6 月 16 日的都柏林，一名年轻教师离开海边塔楼，一名广告业务员为妻子准备早餐。斯蒂芬·迪达勒斯和利奥波德·布卢姆起初互不相伴：一个带着亡母的记忆与对历史的疑问走过城市，另一个赴葬礼、办广告、吃午饭，努力不去想妻子莫莉和博伊兰的约会。\n\n他们会经过同一条街、同一间报馆，直到夜深才真正坐下来交谈。与他们擦肩的人也有自己的故事：饥饿的迪莉、难产的普雷福伊太太、买肉回家的小迪格纳姆。到了最后，莫莉的声音接过叙述，让这段婚姻从另一双眼睛里重新展开。\n\n乔伊斯不断变换写法：新闻标题、乐声、戏剧幻象、问答和几乎不停顿的内心独白，都为这一天换了一种听法。遇到陌生典故不必急着全部解开，先跟着人物走，留意哪些是眼前发生的事，哪些只是记忆、猜想或幻想。', ['同一天里，城市如何让彼此陌生的人反复擦肩？','记忆、偏见和幻想怎样改变人物所见？','布卢姆、斯蒂芬和莫莉各自寻找什么样的归属？']),
'en': ('Ulysses', 'On 16 June 1904 in Dublin, a young teacher leaves a tower by the sea while an advertising canvasser makes breakfast for his wife. Stephen Dedalus carries memories of his dead mother and questions about history through the city. Leopold Bloom attends a funeral, pursues an advertisement and eats lunch while trying not to dwell on Molly’s appointment with Boylan.\n\nTheir routes cross before they finally sit down together late at night. People they pass have stories of their own: hungry Dilly, Mina Purefoy in difficult labour, young Paddy Dignam sent out to buy meat. At the end Molly’s voice takes over, letting us encounter the marriage through another person’s memories and desires.\n\nJoyce changes the way the day sounds and looks: headlines, music, theatrical visions, questions and answers, and a nearly unpunctuated monologue each make their own demands. You need not solve every reference at once. Follow the people first, and notice when an event gives way to memory, speculation or fantasy.', ['How does the city bring strangers across one another’s paths?','How do memory, prejudice and fantasy alter what the characters see?','What kind of belonging does each of the three central characters seek?']),
'ja': ('ユリシーズ', '1904年6月16日のダブリン。若い教師が海辺の塔を出る一方、広告の仕事をする男が妻の朝食を用意する。スティーヴンは亡母の記憶と歴史への疑問を抱えて歩き、ブルームは葬儀、広告、昼食へ向かいながら、妻モリーとボイランの約束を気にかける。\n\n二人は何度もすれ違い、夜更けになってようやく向かい合う。その周囲にも、空腹のディリー、難産のミナ、買い物に出た幼いパディそれぞれの生活がある。最後はモリーの声が語りを引き継ぎ、結婚生活が別の記憶と欲望から見えてくる。\n\n新聞見出し、音楽、舞台の幻、問答、句読点のほとんどない独白。ジョイスは書き方を次々に変える。知らない典故を一度に解こうとせず、まず人物の足取りを追い、現実の出来事が記憶や推測、幻想に変わる瞬間に耳を澄ませたい。', ['同じ街は見知らぬ人々の道をどう交差させるか','記憶や偏見、幻想は見えるものをどう変えるか','三人はそれぞれどんな居場所を求めるか']),
'ko': ('율리시스', '1904년 6월 16일 더블린. 젊은 교사가 바닷가 탑을 떠나는 동안 광고 일을 하는 남자는 아내의 아침을 준비한다. 스티븐은 죽은 어머니의 기억과 역사에 대한 물음을 안고 걷고, 블룸은 장례식과 광고 일, 점심을 거치며 몰리와 보일런의 약속을 애써 생각하지 않으려 한다.\n\n두 사람은 여러 번 스친 뒤 밤늦게야 마주 앉는다. 그 곁을 지나는 배고픈 딜리, 난산을 겪는 미나, 고기를 사러 나온 어린 패디에게도 각자의 삶이 있다. 마지막에는 몰리의 목소리가 이어받아, 다른 기억과 욕망을 통해 결혼을 다시 보여 준다.\n\n신문 제목, 음악, 연극 같은 환상, 문답, 쉼표도 거의 없는 독백까지 조이스는 하루의 말투를 끊임없이 바꾼다. 낯선 전거를 한꺼번에 풀려고 서두르지 않아도 된다. 먼저 사람들의 발걸음을 따라가며 실제 사건이 기억과 추측, 환상으로 바뀌는 순간을 살펴보자.', ['도시는 낯선 사람들의 길을 어떻게 교차시키는가','기억과 편견, 환상은 인물들이 보는 것을 어떻게 바꾸는가','세 주인공은 각자 어떤 소속감을 찾는가']),
'hi': ('यूलिसिस', '16 जून 1904 का डबलिन। एक युवा शिक्षक समुद्र किनारे का टावर छोड़ता है और एक विज्ञापन एजेंट अपनी पत्नी का नाश्ता बनाता है। स्टीफ़न मृत माँ की स्मृति और इतिहास के सवाल लेकर शहर में चलता है। ब्लूम अंतिम संस्कार, विज्ञापन और भोजन के बीच मॉली और बॉयलन की मुलाकात का खयाल टालने की कोशिश करता है।\n\nदोनों कई बार पास से गुजरते हैं और देर रात आखिर बैठकर बात करते हैं। उनके आसपास भूखी डिली, कठिन प्रसव झेलती मीना और मांस खरीदने निकले छोटे पैडी का भी अपना जीवन है। अंत में मॉली की आवाज़ कथा सँभालती है और विवाह को दूसरी स्मृतियों तथा इच्छाओं से देखने देती है।\n\nजॉयस इस दिन की भाषा बदलते रहते हैं: सुर्खियाँ, संगीत, नाटकीय भ्रम, प्रश्नोत्तर और लगभग बिना विराम का आत्मसंवाद। हर संदर्भ तुरंत सुलझाना ज़रूरी नहीं। पहले लोगों के साथ चलें और देखें कि कब सामने की घटना स्मृति, अनुमान या कल्पना में बदल जाती है।', ['एक शहर अजनबियों के रास्ते कैसे मिलाता है','स्मृति, पूर्वाग्रह और कल्पना दिखाई देने वाली बातों को कैसे बदलते हैं','तीनों मुख्य पात्र किस तरह का अपनापन खोजते हैं'])}
for lang,(title, summary, points) in meta.items():
    source = (base / (lang + '.txt')).read_text()
    pieces = re.split(r'(?m)^(?=\d+\s*[｜|])', source)[1:]
    assert len(pieces) == 33, (lang, len(pieces))
    chapters = []
    episodes = [1,2,3,4,5,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13,14,14,15,15,15,16,16,17,17,17,18,18,18]
    labels = {'zh-Hans': '（第 {n} 节）', 'en': ' (Episode {n})', 'ja': '（第{n}節）', 'ko': ' (제{n}절)', 'hi': ' (खंड {n})'}
    for expected, piece in enumerate(pieces, 1):
        head, body = piece.strip().split('\n', 1)
        fields = re.split(r'\s*[｜|]\s*', head)
        assert len(fields) == 5 and int(fields[0]) == expected, (lang, head)
        paras = body.strip().split('\n\n')
        assert len(paras) == 3, (lang, expected)
        keywords = [x.strip() for x in re.split('[,，、]', fields[2])]
        chapters.append({'chapterTitle': fields[1] + labels[lang].format(n=episodes[expected-1]), 'keywords': keywords, 'inspectionQuestions': fields[3:5], 'keySentences': [], 'aiNarrative': '\n\n'.join(paras), 'structure': [], 'estimatedMinutes': 8})
    guide = {'version': 1, 'workID': 'OL86318W', 'title': title, 'edition': 'James Joyce, Ulysses, Project Gutenberg ebook 4300, English edition updated 27 November 2025.', 'language': lang, 'basis': 'source', 'summary': summary, 'keyPoints': points, 'chapters': chapters}
    validate(guide)
    (base / ('ulysses.' + lang + '.json')).write_text(json.dumps(guide, ensure_ascii=False, indent=2) + '\n')
