# 用户可见内容中格式、页码和翻页描述审计

范围：`recommendations/guides/*.json` 共 1200 份；递归检查展示字段，排除用户指定的 `readingGoal`，以及非展示元数据 `edition`、`workID`、`basis` 等。字段路径下标从 0 开始。未改正式指南或索引。

对五语格式关键词的窄扫描命中 48 份文件、78 个字段；逐项分类如下。数值页码与翻页使用另外的宽扫描；正常叙事情节、专业术语、作品原名与来源版次的差错警示不能机械替换。格式敏感扫描是关键词检索，不能证明隐晦表达已全部找到。

## 建议改写：所读版本的格式和无助阅读的版式细节

下列为候选建议，不是已修改。涉及数学和版本校勘之处保留“确认的版本”及差错提示，避免让错误看起来像作者的一般主张；改稿前须复核原章语义。

### `a-mathematicians-apology.en.json`

- `chapters[6].keySentences[2]`：原文“The denominator in this electronic edition’s example for pi has an extra zero.”
  建议：The version consulted gives an extra zero in the denominator of the example for pi.

### `a-mathematicians-apology.ja.json`

- `chapters[6].keySentences[2]`：原文“この電子版の円周率の例では分母のゼロが一つ多い。”
  建议：確認した版の円周率の例では、分母のゼロが一つ多い。

### `a-mathematicians-apology.ko.json`

- `chapters[6].keySentences[2]`：原文“이 전자판의 원주율 예시에는 분모에 0이 하나 더 찍혔다.”
  建议：확인한 판본의 원주율 예시에는 분모에 0이 하나 더 찍혔다.

### `capital-volume-1.ja.json`

- `chapters[97].aiNarrative`：原文“以前は差額地代を生まなかった土地が、肥沃にならなくても地代を生むことはあるでしょうか。本章は、優等地への後の投資が低い生産性を示し、より高い基準価格を決める場合を検討します。その仮定では、以前の基準地にも差額が生じえます。  結果は各投資の平均費用と市場価格の関係によります。地主にすでに支払う地代も借り手の計算に影響します。最も不利な土地が常に地代を払うという話ではなく、基準を決める条件が変わればその位置も変わりうるという比較です。  エンゲルスは一つの算例に誤りがあると注記しています。この電子版の数値にも計算上の難点があるため、ここでは表を繰り返さず概念上の比較を追います。後の手稿は人工排水と自然の優位も比べています。”
  建议：将句子「この電子版の数値にも計算上の難点があるため、ここでは表を繰り返さず概念上の比較を追います。」改为「確認した版の数値にも計算上の難点があるため、ここでは表を繰り返さず概念上の比較を追います。」其余段落保留。
- `chapters[97].keySentences[2]`：原文“エンゲルスは算例の誤りを指摘し、この電子版の数値にも注意が必要である。”
  建议：エンゲルスは算例の誤りを指摘し、確認した版の数値にも注意が必要である。

### `getting-things-done.ja.json`

- `chapters[32].chapterTitle`：原文“巻末注と電子版の目次 · 引っ越し一件が十五件になった週”
  建议：巻末注 · 引っ越し一件が十五件になった週

### `getting-things-done.ko.json`

- `chapters[32].chapterTitle`：原文“미주와 전자책 차례 · 이사 한 건이 프로젝트 열다섯 개로”
  建议：미주 · 이사 한 건이 프로젝트 열다섯 개로
- `chapters[32].keywords[4]`：原文“전자책 차례”
  建议：다음 행동
- `chapters[32].inspectionQuestions[1]`：原文“전자책 차례에서 같은 장 제목이 두 번 나오는 이유는?”
  建议：종이 자료를 스캔한 뒤에도 앨런이 원본을 그리워한 까닭은?

### `good-calories-bad-calories.hi.json`

- `chapters[27].keySentences[2]`：原文“ईबुक के अंत में शीर्षक, उपशीर्षक और लेखक वाला आवरण फिर आता है।”
  建议：टॉब्स ने वेस्टन प्राइस की 1939 की पुस्तक का उल्लेख आभार में किया।

### `good-calories-bad-calories.ja.json`

- `chapters[27].keySentences[2]`：原文“電子版の最後に書名と副題と著者名の入った表紙がある。”
  建议：トーブスはウェストン・プライスの1939年の著作を謝辞で取り上げた。

### `good-calories-bad-calories.ko.json`

- `chapters[27].keySentences[2]`：原文“전자책은 맨 끝에 제목과 부제, 저자 이름이 들어간 표지를 실었다.”
  建议：토브스는 웨스턴 프라이스의 1939년 저작을 감사의 말에서 소개했다.

### `good-calories-bad-calories.zh-Hans.json`

- `chapters[27].keySentences[2]`：原文“末尾的电子版封面把书名、副题和作者又印了一回。”
  建议：陶布斯在致谢中提到了韦斯顿·普赖斯一九三九年的著作。

### `how-not-to-die.en.json`

- `chapters[32].keySentences[1]`：原文“The ebook keeps index entries and cross-references.”
  建议：The index connects related terms, directing readers from tofu to soy.
- `chapters[32].keywords[2]`：原文“ebook index”
  建议：related index entries

### `how-not-to-die.hi.json`

- `chapters[32].keySentences[1]`：原文“ईबुक में भी अनुक्रमणिका के शब्द और एक से दूसरे पर जाने के संकेत बचे हैं।”
  建议：अनुक्रमणिका संबंधित शब्दों को जोड़ती है और टोफू से सोया की ओर भेजती है।
- `chapters[32].keywords[2]`：原文“ईबुक की अनुक्रमणिका”
  建议：संबंधित अनुक्रमणिका शब्द

### `how-not-to-die.ja.json`

- `chapters[32].keySentences[1]`：原文“電子版にも索引の見出しと参照先が残る。”
  建议：索引は関連する項目を結び、豆腐から大豆へ案内する。
- `chapters[32].keywords[2]`：原文“電子版の索引”
  建议：索引の関連項目

### `how-not-to-die.ko.json`

- `chapters[32].keySentences[1]`：原文“전자책에도 찾아보기의 표제어와 다른 항목으로 가는 안내가 남아 있다.”
  建议：찾아보기는 관련 항목을 연결해 두부에서 콩으로 안내한다.
- `chapters[32].keywords[2]`：原文“전자책 찾아보기”
  建议：관련 찾아보기 항목

### `how-not-to-die.zh-Hans.json`

- `chapters[32].keySentences[1]`：原文“电子书保留了索引里的词目和相互参照。”
  建议：索引把相关词目连在一起，查豆腐会指向大豆。
- `chapters[32].keywords[2]`：原文“电子版索引”
  建议：索引关联词目
- `chapters[32].inspectionQuestions[1]`：原文“在电子版索引里查豆腐，接下来该找哪个词？”
  建议：在索引里查豆腐，接下来该找哪个词？

### `moby-dick.ja.json`

- `chapters[0].inspectionQuestions[0]`：原文“電子版が二つもあるのに、どうして紙の本まで要るのだろう？”
  建议：編者たちは異なる原本を、なぜ突き合わせたのだろう？
- `chapters[0].aiNarrative`：原文“ずいぶん長い目次をめくった先で、まず几帳面な人たちに出会う。出どころの違う二つの電子版を一つにまとめ、さらに紙の本と突き合わせたという。数行先ではもう別の人が言葉の世話を焼いている。手にしているのは、色とりどりの万国旗を染めたハンカチだ。  学校で助手をしていたこの人は、生前よくそれで古い文法書や辞書をはたいた。自分もいずれはちりに帰る。そのことをかすかに思い出せるのがよかったらしい。鯨の名が各国語で並ぶ頃には、先生の上着も心もすっかり擦り切れていたことをもう知っている。  次に控えるのは、図書館でも下の下の役回りの男。集めたものを真に受けるなと断っておいて、語り手は天国で彼に、打ち合わせても決して割れないグラスを持たせたがる。”
  建议：将「出どころの違う二つの電子版を一つにまとめ、さらに紙の本と突き合わせたという。」改为「編者たちは異なる資料を突き合わせ、本文を整えたという。」其余段落保留。
- `chapters[19].keySentences[2]`：原文“電子版の署名欄のバツ印は、すぐ上に記された形と異なる。”
  建议：確認した版の署名欄のバツ印は、すぐ上に記された形と異なる。

### `moby-dick.ko.json`

- `chapters[0].inspectionQuestions[0]`：原文“전자판이 두 벌이나 있는데 굳이 종이책까지 구한 까닭은 뭘까?”
  建议：편집자들은 왜 서로 다른 자료를 대조했을까?
- `chapters[0].aiNarrative`：原文“끝도 없이 이어질 듯한 목차를 넘기면 여간 꼼꼼한 사람들이 아니다. 출처가 서로 다른 두 전자판을 한데 합치고 종이책을 가져다 또 대조했다고 한다. 몇 줄만 더 내려가면 전혀 다른 사람이 낱말을 보살피고 있다. 손에 든 도구는 온 나라 깃발이 알록달록 그려진 손수건 한 장이다.  학교에서 선생 노릇을 돕던 이 사람은 살아생전 그걸로 낡은 문법책과 사전의 먼지를 자주 털었다. 자기도 언젠가 한 줌 먼지로 돌아가리라는 생각이 어렴풋이 드는 게 좋았단다. 여러 나라 말로 고래 이름이 나오기도 전에 벌써 선생의 옷과 마음이 얼마나 해졌는지 알게 됐다.  다음 차례는 도서관에서도 한참 아래로 내려가야 이름을 찾을 수 있는 사내다. 그가 모은 걸 다 믿지 말라던 화자는 천국에서만은 아무리 부딪쳐도 깨지지 않을 잔을 그에게 안겨 주고 싶어 한다.”
  建议：将「출처가 서로 다른 두 전자판을 한데 합치고 종이책을 가져다 또 대조했다고 한다.」改为「편집자들은 서로 다른 자료를 대조하며 본문을 다듬었다고 한다.」其余段落保留。
- `chapters[19].keySentences[2]`：原文“전자판 서명 칸의 가위표는 바로 위에 설명한 모양과 다르다.”
  建议：확인한 판본의 서명 칸 가위표는 바로 위에 설명한 모양과 다르다.

### `skunk-works.en.json`

- `chapters[0].keySentences[2]`：原文“The acknowledgments date from January 1994, the first electronic edition from December 2012.”
  建议：The acknowledgments are dated January 1994 and thank the people who helped the authors.

### `skunk-works.ja.json`

- `chapters[0].keySentences[2]`：原文“謝辞は1994年1月付で、電子版の初版は2012年12月に出た。”
  建议：1994年1月付の謝辞には、著者たちを支えた人々の名が並ぶ。

### `skunk-works.ko.json`

- `chapters[0].keySentences[2]`：原文“감사의 말은 1994년 1월에 썼고 전자책 초판은 2012년 12월에 나왔다.”
  建议：1994년 1월에 쓴 감사의 말에는 두 저자를 도운 사람들이 나온다.

### `venture-deals.ja.json`

- `chapters[21].keySentences[0]`：原文“この電子版では2011年の序が索引の後に収められている。”
  建议：コストロの回想は、売却代金が株式の場合にすぐ使えないことを示す。

### `venture-deals.ko.json`

- `chapters[21].keySentences[0]`：原文“이 전자판에서는 2011년에 쓴 서문이 찾아보기 뒤에 놓였다.”
  建议：코스톨로의 회상은 매각 대금이 주식일 때 바로 쓸 수 없었던 경험을 보여 준다.

### `venture-deals.zh-Hans.json`

- `chapters[21].keySentences[0]`：原文“二〇一一年写的这篇旧序，在这份电子版里排到了索引后面。”
  建议：科斯特洛的回忆写到，卖公司收到的股票并不能马上变现。

## 误报：作品情节、案例或专有名称

以下保留，不作为阅读者使用的电子书格式说明。路径精确到命中字段；多个字段属于同一作品情节时分别列出。
- `antifragile.hi.json` · `chapters[27].inspectionQuestions[0]`：ईबुक रीडर बेचते समय कब समानता और कब छोटे से छोटा अंतर दिखाना पड़ता है?
- `antifragile.hi.json` · `chapters[27].aiNarrative`：ईबुक रीडर का दुकानदार दिलचस्प काम करता है।
- `antifragile.ja.json` · `chapters[27].inspectionQuestions[0]`：電子書籍端末の売り手は、どんなときに似ている点を挙げ、どんなときに違いを売り込むか？
- `antifragile.ja.json` · `chapters[27].aiNarrative`：電子書籍端末の売り手がまた面白い。
- `antifragile.ko.json` · `chapters[27].inspectionQuestions[0]`：전자책 단말기 판매자는 언제 닮은 점을 말하고 언제 다른 점만 골라낼까?
- `antifragile.ko.json` · `chapters[27].aiNarrative`：전자책 단말기 장사는 더 재미있다.
- `ddia.hi.json` · `chapters[28].aiNarrative`：नतीजा बदलने वाली नई बुकिंग पर लॉक लगाया जा सकता है; कई मशीनों के बीच यह सहमति भी चाहिए कि फ़ैसला कौन करेगा।
- `guns-germs-and-steel.hi.json` · `chapters[29].aiNarrative`：खाद्य उत्पादन के सातों अध्यायों की सुझाई पुस्तकें साथ दी गई हैं।
- `peopleware.hi.json` · `chapters[31].keywords[0]`：ई-बुक उधार लेना
- `peopleware.hi.json` · `chapters[31].aiNarrative`：किताब का क़िस्सा है कि ई-बुक रीडर नुक बाज़ार में देर से आया था। / अगर उससे पुस्तकालय से ई-बुक उधार ले सकते हों तो?
- `peopleware.ja.json` · `chapters[31].keywords[0]`：電子書籍の貸し出し
- `peopleware.ja.json` · `chapters[31].aiNarrative`：本書の語るところでは、電子書籍端末のヌックは参入が遅く、技術は似たようなものでも買える本の数が見劣りした。 / 図書館から電子書籍を借りられたらどうか。
- `peopleware.ko.json` · `chapters[31].keywords[0]`：전자책 대출
- `peopleware.ko.json` · `chapters[31].aiNarrative`：책에 따르면 전자책 단말기 누크는 출발이 늦었다. / 도서관에서 전자책을 빌려 볼 수 있다면 어떨까.
- `peopleware.zh-Hans.json` · `chapters[31].aiNarrative`：照书里的讲法，Nook这款电子书阅读器入场晚，技术相差不多，能买的书却没人家多。 / 要是读者能拿它从图书馆借电子书，也许就愿意买了。
- `rainbows-end.en.json` · `chapters[26].chapterTitle`：pdf
- `rainbows-end.hi.json` · `chapters[26].chapterTitle`：pdf
- `rainbows-end.ja.json` · `chapters[26].chapterTitle`：pdf
- `rainbows-end.ko.json` · `chapters[26].chapterTitle`：pdf
- `rainbows-end.zh-Hans.json` · `chapters[26].chapterTitle`：pdf
- `ready-player-one.en.json` · `chapters[6].inspectionQuestions[0]`：Why go to the trouble of printing a perfectly good electronic book?
- `ready-player-one.ja.json` · `chapters[6].inspectionQuestions[0]`：電子書籍があるのに、わざわざ古いプリンターを直したのはなぜ？
- `ready-player-one.ja.json` · `chapters[6].aiNarrative`：電子版を拡大してみる。
- `ready-player-one.ja.json` · `chapters[17].aiNarrative`：電子版の証書は届いた。
- `ready-player-one.ko.json` · `chapters[6].inspectionQuestions[0]`：멀쩡한 전자책을 두고 왜 낡은 프린터를 손봐 가며 인쇄했을까?
- `ready-player-one.ko.json` · `chapters[6].aiNarrative`：전자책을 확대해 본다.
- `ready-player-one.zh-Hans.json` · `chapters[6].inspectionQuestions[0]`：手里明明有电子书，为什么还得费心修一台旧打印机？
- `ready-player-one.zh-Hans.json` · `chapters[6].aiNarrative`：电子版放大一瞧，也缺。
- `tao-te-ching.hi.json` · `chapters[80].aiNarrative`：नामों पर सवाल से शुरू हुई पुस्तक फिर रूप और अर्थ का अंतर दिखाती है।
- `the-goal.en.json` · `chapters[45].keywords[4]`：PDF
- `the-goal.en.json` · `chapters[45].inspectionQuestions[1]`：What happens to a conventional print job priced like a PDF job?
- `the-goal.en.json` · `chapters[45].aiNarrative`：Some wanted traditional work at the going price for jobs submitted as PDF files.
- `the-goal.ja.json` · `chapters[45].keywords[4]`：PDF
- `the-goal.ko.json` · `chapters[45].keywords[4]`：PDF
- `the-goal.ko.json` · `chapters[45].inspectionQuestions[1]`：예전처럼 손이 가는 책을 PDF 파일로 받은 값에 찍으면 어떻게 될까?
- `the-goal.ko.json` · `chapters[45].aiNarrative`：옛날 방식대로 해 달라면서 PDF 파일로 넘긴 원고 값을 치르려는 고객들이 있었다.
- `the-goal.zh-Hans.json` · `chapters[45].keywords[4]`：PDF
- `the-goal.zh-Hans.json` · `chapters[45].inspectionQuestions[1]`：顾客拿着老式稿件来，为什么只肯付 PDF 文件的价钱？
- `the-goal.zh-Hans.json` · `chapters[45].aiNarrative`：算下来才看清，有人要他们用传统办法做，却只肯付交 PDF 文件那样的价钱。
- `the-hitchhikers-guide-to-the-galaxy.ko.json` · `keyPoints[2]`：전자책 『안내서』에 기고할 때도 편집자 눈치를 보고 분량을 맞춰야 한다.
- `the-hitchhikers-guide-to-the-galaxy.zh-Hans.json` · `chapters[4].keywords[3]`：电子书
- `the-hitchhikers-guide-to-the-galaxy.zh-Hans.json` · `chapters[4].aiNarrative`：电子书用平静的嗓音劝旅客打消搭沃贡人便船的念头。

## 页码及翻页：需分清读者指令和书中事件

- `a-mathematicians-apology.zh-Hans.json` · `keyPoints[0]`：“馆员掂了掂手里那本书。换作你，会翻到哪一页再决定？”建议：“馆员掂了掂手里那本书。换作你，会凭什么决定它的去留？”它向读者提出翻页问题，改写后保留选择难题。
- `a-fire-upon-the-deep.zh-Hans.json` · `summary`：“翻到下一章。……先别急着往回翻。”建议：“接下来，山谷里有三个赶路的人。……先记住这个疑问。”这是对读者的翻阅动作，不是情节所需。
- `the-prince.en.json` · `keyPoints[3]`：“Turn the page and see how much he concedes to fortune.”建议：“How much power does he concede to fortune?”
- `venture-deals.en.json` · `keyPoints[3]`：“Turn to the signature page in the appendix.”建议：“Which commitments take effect upon signing, and which must wait?”

以下是应保留的例子：`cracking-the-coding-interview.zh-Hans.json` 的 `chapters[15].inspectionQuestions[0]` 与 `chapters[15].aiNarrative` 将页码作为多读者系统设计对象；`introduction-to-algorithms.ja.json` 的 `chapters[23]` 讨论磁盘页和 B 树；`the-goal.*` 的 PDF 是印刷工作报价案例；`rainbows-end.*` 的 `.pdf` 是小说中的文件名；`how-to-solve-it.*` 的 99 页是算术题条件。`a-mathematicians-apology.hi.json` 中馆员翻书、`the-great-gatsby.zh-Hans.json` 中父亲翻旧书均为情节，不能因出现翻页而删除。

宽扫描另捕获大量“翻到某章／图／附录”的导航说法；它们不等于 PDF 页数或具体页码。若产品希望连章节、图表导航中的“翻”也一并替换，需要作为独立更宽的文风规则逐条审读，不能把全部匹配都视为违规。
