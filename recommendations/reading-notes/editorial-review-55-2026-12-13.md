# 澜阅书单 · 四本旧稿复校

2026 年 12 月 13 日 · [导读索引](../../server/app/static/discover/data/guides.json) · [六本旧稿对照](editorial-weekly-79-91-2026-12-13.md) · [本周新增三本和版本依据](editorial-weekly-84-2026-12-13.md)

[最早一批 55 本旧稿](editorial-review-2026-12-12.md)共 275 篇导读、4,790 节略读。继续返工后，按作品、语言和章节顺序比对，还剩 31 节概览与当时相同。这次分语种重读这 31 节，也回头核对了其他语种的对应章节和通读笔记。四本合计又改了 38 节，涉及 12 份语言稿。各书只计算改过的章节，五语分别计数。

| 书名与原有通读记录 | 修改节数 | 修改的语言稿 |
| --- | ---: | --- |
| [人工智能：一种现代的方法](aima-third-edition.progress.json) | 28 | [zh-Hans](../guides/aima-third-edition.zh-Hans.json) · [en](../guides/aima-third-edition.en.json) · [ja](../guides/aima-third-edition.ja.json) · [ko](../guides/aima-third-edition.ko.json) · [hi](../guides/aima-third-edition.hi.json) |
| [魔鬼出没的世界：科学，照亮黑暗的蜡烛](demon-haunted-world-1997.progress.json) | 1 | [zh-Hans](../guides/demon-haunted-world-1997.zh-Hans.json) |
| [新机器的灵魂](the-soul-of-a-new-machine.progress.json) | 3 | [zh-Hans](../guides/the-soul-of-a-new-machine.zh-Hans.json) · [en](../guides/the-soul-of-a-new-machine.en.json) |
| [国富论](wealth-of-nations.progress.json) | 6 | [zh-Hans](../guides/wealth-of-nations.zh-Hans.json) · [en](../guides/wealth-of-nations.en.json) · [ja](../guides/wealth-of-nations.ja.json) · [ko](../guides/wealth-of-nations.ko.json) |

从最早的索引到这次复校，275 篇导读正文、4,790 节概览与最初的文本有差异。这里统计文字变化，微调一个字与重写整段都只记一次。旧稿没有逐篇标明生成模型。统计不能用来判断哪些由 6.1 Terra 生成，也不意味着已经把全部原著重新通读了一遍。书单数量仍是本周 88 / 120 本，总榜 97 / 2,000 本。

## 中文对读

《人工智能》里，给刚走过的一步打分，眼下最看好的方向和实际选的方向可以不同。机器人那一章里，在手肘旁添一杯水，读者就能亲手试试固定手掌还剩多少种姿势。杯子和岔路是为导读设的例子。

### [第 21 章：奖励到了，才知道哪里值得走](../guides/aima-third-edition.zh-Hans.json)

**关键词**　强化学习 · 探索与利用 · 时序差分 · Q 学习与 SARSA · 奖励设计

**带着问题读**

- 到了岔路口，明明往左的估分更高，这回却想往右探探路。给刚才那一步打分，Q 学习和 SARSA 各会用哪边的估分？
- 触球次数暴涨，进球数却原地不动，足球机器人可能在忙什么？

| 复校前 | 复校后 |
| --- | --- |
| 想象你被带进一个陌生游戏，没有人逐步告诉你哪一步正确，结束时才知道输了。强化学习面对的正是这类反馈：行动带来经验和奖励，系统再用这些结果改进以后的行为。格子世界里，一次意外进入惩罚格，就可能迫使智能体重新估计附近路线的价值。<br><br>如果永远走目前看起来最好的路，智能体也许再也不会发现另一条更好的路。探索会花费机会，却可能换来未来决策所需的信息。作者比较基于模型的方法、时序差分、Q 学习和 SARSA。它们在如何利用转移经验及下一步行动上有所不同，理论收敛还依赖访问次数、学习率等条件。<br><br>奖励怎么写，往往与算法同样关键。书中举例说，若足球智能体只因碰球得分，它可能学会贴着球反复抖动。指标确实被提高了，却偏离了进球的目的。历史上的双陆棋和机器人控制案例展示了这些方法的应用，也需要放回当时的任务条件下理解。 | 一盘棋下完，有人告诉你，输了。你低头看看棋盘。要是能悔一步，悔哪一步呢？<br><br>先把棋盘换成书里那片方格。前几趟都走得好好的，今天一脚踩进了 −1 分的终点。用时序差分法，可以先回头改一改对前一格的估价。下回从更早一格走到这里，这次吃的亏就能再往前传一步。可要是从此只肯走熟路，也许永远都找不到近道。碰上岔路，左边估分高，你偏想往右探一探。这时回头给上一步打分，Q 学习参考左边，SARSA 参考你选的右边。<br><br>再去球场边看一眼。假如每碰一次球就得一分，你猜场上得分最高的那位在干什么？书里给出一种可能。它紧贴着球，一个劲儿地抖。计分器跳得飞快，守门员倒是闲得很。 |

### [第 25 章：让机器人在真实世界里行动](../guides/aima-third-edition.zh-Hans.json)

**关键词**　机器人定位 · SLAM · 构型空间 · 运动规划 · 反馈控制

**带着问题读**

- 手掌还在桌上原来的位置，胳膊肘却碰倒了杯子。给机械臂规划路线，要把哪些东西一起画进去？
- 车子最好离障碍物远一点，插销却要先靠上一侧。两种做法各自对付的是什么误差？

| 复校前 | 复校后 |
| --- | --- |
| 机器人要拧灯泡，不能只知道灯泡的位置：它还得感觉到受力，及时调整，避免把灯泡拧碎。现实世界里的感知有误差，动作有惯性，机器人的身体也有自己的限制。汽车能够到达许多位置，却不能像棋子一样直接横移。规划停车路线时必须考虑这种运动方式。<br><br>机器人还要知道自己在哪儿。用地图定位时，地图本身也可能需要靠机器人一路观察来建立，这就是同时定位与建图的难题。在对称走廊里，多个位置看起来可能一样。进入一个有明显特征的房间，才能帮助缩小猜测。<br><br>一条路径即使几何上可行，也可能几乎没有容错空间。书中那个两侧仅余一毫米的车位，说明短路线不一定是好路线。插销例子则利用接触表面减少位置误差，再沿边缘寻找孔位。它的保证依赖给定的误差范围和接触假设。控制器持续比较目标与实际位置，但若忽略惯性，简单的纠偏也可能造成来回振荡。 | 把手掌按在桌面上，胳膊肘往外转一转。再想象肘边搁了杯水。要告诉机械臂怎样才不会打翻它，光在桌上描个掌印可不够。把各个关节的角度都记下来，手掌没挪窝的这几种姿势，在构型空间里就各有各的位置。<br><br>换成一辆车，照着图纸开进去，两边各剩一毫米。你敢停吗？假如仪器把墙的位置量远了两毫米呢？有时候，宁肯多绕一段路，也得给这点误差腾个地方。<br><br>书里的插销偏要往一侧靠。悬在半空时，稍微偏一点就可能错过孔。先碰到表面，再贴着它滑过去，反倒少了一个方向要猜。要想有把握，得先知道插销最多会偏多远，碰上以后能不能贴着表面滑。要是连预定的那一侧都够不着，后半程就无从谈起了。 |

《国富论》从账簿上按时还款的一行字追到钱的来处。纸币可兑金银，故事发生在斯密谈论的十八世纪银行制度下。

### [第二卷第二章：银行、纸币与信用的承重](../guides/wealth-of-nations.zh-Hans.json)

**关键词**　纸币 · 银行信用 · 现金账户 · 兑现 · 期限错配

**带着问题读**

- 要是把运粮的车轮也算进这车粮食里，错在哪儿？换成纸币，怎么也会犯同样的错？
- 持票人今天就要把纸币兑成金银，银行贷出去的钱几年后才收得回，怎么办？

| 复校前 | 复校后 |
| --- | --- |
| 把一车粮食运到集市上，车轮子帮了大忙。清点这车粮食，可别把轮子也算进去。斯密把钱比作轮子。要是大家肯收信得过的纸币，原先用来周转的一部分金银就能腾出来，另派用场。<br><br>他花了很大篇幅讲苏格兰的现金账户、票据贴现、挤兑，以及爱丁堡与伦敦之间不断展期的汇票。眼前的账可以一次次续上，并不代表项目已经赚到足以偿还的钱。短期承诺遇上回收缓慢的投资，压力会在兑现时集中出现。<br><br>读到斯密把信用比作架在空中的路，想想脚下这条路靠什么托住。他赞成对银行立些规矩，连面额太小的纸币也主张限制。别忘了，路上跑的是十八世纪能拿去兑回金银的纸币。 | 把一车粮食运到集市上，车轮子帮了大忙。清点这车粮食，可别把轮子也算进去。斯密把钱比作轮子。要是大家肯收信得过的纸币，原先用来周转的一部分金银就能腾出来，另派用场。<br><br>跟一张汇票从爱丁堡走到伦敦。快到期了，伦敦那头又往回开了一张新票，贴现拿到钱，正好还上旧账。单看银行的账簿，回回都还得准时。可这一来一回，手续费又多了一笔。再去看看借钱做的那桩生意，兴许还没赚回一个便士。<br><br>读到斯密把信用比作架在空中的路，想想脚下这条路靠什么托住。他赞成对银行立些规矩，连面额太小的纸币也主张限制。别忘了，路上跑的是十八世纪能拿去兑回金银的纸币。 |

《新机器的灵魂》里，走迷宫的两个人刚从屏幕前站起来，自己也在地下室迷了路。讲微代码时也让读者跟着一条指令走，保留这台机器的年代和型号。

### [第五章：夜幕星光](../guides/the-soul-of-a-new-machine.zh-Hans.json)

**关键词**　《冒险》 · 地下室迷宫 · 微代码 · Eclipse · 终端上的骚扰

**带着问题读**

- 《冒险》里的岔道口能留下标记，轮到追查一条指令时，你想在哪一步停下来看看？
- 谁能在终端上把玩笑还回去，谁只能一次次看着不愿收到的消息？

| 复校前 | 复校后 |
| --- | --- |
| 深夜，埃森看着作者玩《冒险》。迷宫里的路看似一模一样，想找到方向，得画地图、留下标记。离开屏幕后，两人又在地下室的走廊里迷了路。<br><br>埃森回忆自己第一次接触计算机，以及后来为 Eclipse 编写微代码的经历。作者沿着程序和机器之间的层次，尝试解释一条指令怎样变成电路动作。这是一台特定年代机器的教学式说明。<br><br>有人隔着终端互相捉弄，下一回还能把玩笑还回去。另一位女员工却反复收到针对她的骚扰信息，连还手的机会都没有。埃森自己也分得清，两个人都乐意玩的游戏，到这里已经变了味。 | 深夜，埃森看着作者玩《冒险》。迷宫里的路看似一模一样，想找到方向，得画地图、留下标记。离开屏幕后，两人又在地下室的走廊里迷了路。<br><br>说起自己当年怎么迷上编程，埃森一路聊到给 Eclipse 写微代码的日子。基德尔也挑了一条指令，带你往机器里钻。一条指令送进来，底下那么多电路，谁先动，谁后动？在这台机器上，微代码就管着其中一部分次序。<br><br>有人隔着终端互相捉弄，下一回还能把玩笑还回去。另一位女员工却反复收到针对她的骚扰信息，连还手的机会都没有。埃森自己也分得清，两个人都乐意玩的游戏，到这里已经变了味。 |

《魔鬼出没的世界》开头的两个问句是为读者拟的例子。书中讨论的是当时的一些个案，不能用来判定某个人的经历。

### [第 9 章：治疗](../guides/demon-haunted-world-1997.zh-Hans.json)

**关键词**　创伤 · 治疗关系 · 暗示 · 记忆 · 证据

**带着问题读**

- 听见一个人说自己怕极了，萨根愿意相信什么？要断定那晚有外星人来过，他还想知道什么？
- 把“他们把你带到了哪儿”换成“后来发生了什么”。第一种问法已经替对方回答了哪几个问题？

| 复校前 | 复校后 |
| --- | --- |
| 萨根与精神科医生约翰·麦克相识多年，两人对一些自述遭遇外星人的经历却有不同解释。萨根承认这些经历带来的痛苦十分强烈，但质疑仅凭情绪强度就确认外星人存在的推论。他尤其担心治疗者先有答案，再通过问题把来访者引向那个答案。<br><br>这一章也讨论童年性侵。萨根明确写道，性侵真实存在，受害者有权因自己的遭遇被轻视而愤怒。他同时援引关于暗示与记忆的讨论，提醒读者不要把一般原理直接套到某个人身上。支持、倾听和谨慎调查都很重要。<br><br>书中部分临床说法和个案叙述形成于 20 世纪 90 年代，研究与实践此后仍在发展。作者批评某些具体做法，并不能据此给所有创伤治疗贴同一个标签。读本章时，留意他怎样区分人的痛苦、记忆的细节和对事件的解释。 | 比较两种问法。“后来发生了什么？”再换一句，“他们把你带到了哪儿？”第二句话还没问完，你已经替对方认定有人来过，还把人带走了。是谁先把这些细节放进故事里的？<br><br>萨根和精神科医生约翰·麦克认识多年。有人说自己曾被外星人带走，麦克很看重他们讲起那段经历时流露的恐惧。萨根也相信那份恐惧是真的。可从一个人有多害怕，怎么就能断定那晚有外星人来过呢？<br><br>写到童年性侵，萨根又提醒读者，别把这番追问倒过来用。受过伤害的人说出遭遇却被轻视，当然有理由愤怒。知道提问可能影响记忆，凭这一点就能判定眼前这个孩子记错了吗？读书里那些上世纪八九十年代的个案时，也留神一下，自己有没有抢先给出答案。 |

## 五语抽读

《人工智能》第 16 章有一道题，阅读目标中赌一把平均能拿到更多钱，四种语言的提问却改成了两者平均收入相等。现在五种语言都沿用前一个条件。读者可以试着先给每种结果估个价，再决定要不要接着赌。用奖金还贷是帮助理解选择的假设。

### [Chapter 16: What is a choice worth?](../guides/aima-third-edition.en.json)

**关键词**　expected utility · risk preference · decision networks · value of information · sensitivity analysis

**带着问题读**

- What might make the guaranteed million attractive even when the gamble pays more on average?
- How can two questions be worth paying for together when neither is worth asking alone?

| 复校前 | 复校后 |
| --- | --- |
| One route has a predictable travel time. Another may be quicker but could also bring a long delay. Probability describes how likely those outcomes are. It does not by itself say how much each outcome matters to the traveler. Utility represents preferences, and expected utility combines those values with probabilities.<br><br>Money and utility need not rise in lockstep. Someone who cannot afford a loss may prefer a sure amount over a gamble with the same average payout. The authors examine risk, decisions with multiple attributes and decision networks. They also discuss cases where real choices do not match the theory's rationality axioms.<br><br>Before paying for more information, list the possible answers and write the action you’d take beside each. If the whole column reads the same, that information can’t improve this choice. In a historical medical example, the authors nudge the probabilities and preferences to see when the recommendation changes. That’s sensitivity analysis. | You can walk away with a million dollars now. Play one more round and you’ll win more on average, but you could go home empty-handed. You take the money. A friend checks the odds and says you’ve made a mistake. What’s missing from that calculation?<br><br>Suppose the first million would clear your debts. What would a second million buy you? Is it worth risking the chance to be debt-free? To compare expected utilities, give each outcome a value that reflects what it means to you, multiply by its probability and add up the results for each choice. Two people can agree on the odds and still leave the table at different times.<br><br>Before paying for more information, list the possible answers and write the action you’d take beside each. If the whole column reads the same, that information can’t improve this choice. In a historical medical example, the authors nudge the probabilities and preferences to see when the recommendation changes. That’s sensitivity analysis. |

### [Prologue: A Good Man in a Storm](../guides/the-soul-of-a-new-machine.en.json)

**关键词**　storm · sailing · Tom West · observation

**带着问题读**

- Why does the psychologist aboard start wondering about West’s working day?
- Which detail aboard the boat would you never guess from West’s job title?

| 复校前 | 复校后 |
| --- | --- |
| A sailboat pitches through the dark. A case of beer slides across the floor while most of the crew struggles with seasickness. Tom West seems exhilarated. He steers, changes a sail and identifies unlit markers on the way into a harbor.<br><br>West says he builds computers, but he does not want to discuss work on vacation. One fellow sailor watches him go without sleep and wonders: if this is rest, what must his work be like? Kidder introduces a person through the puzzled memories of others, not a résumé.<br><br>Carry that question into the basement. The people who work with West will reveal other sides of him, and they will not always agree. | A sailboat pitches through the dark. A case of beer slides across the galley floor while most of the crew struggles with seasickness. Tom West seems exhilarated. He steers, changes a sail and picks out unlit markers on the way into a harbor. When someone asks how he learned to sail, West takes his time answering.<br><br>West says he builds computers, but he’d rather leave it at that. He’s on vacation. A psychologist aboard watches him get by on almost no sleep. If this is rest, the man wonders, what must West’s work be like?<br><br>Carry that question into the basement at Data General. Kidder has let us meet West through the eyes of his shipmates. The engineers who work alongside him every day have trouble agreeing on something as basic as how much help he gives them. |

### [第20章：袋の中の飴と不確実性](../guides/aima-third-edition.ja.json)

**关键词**　ベイズ学習 · 最尤推定 · 事前分布 · 隠れ変数 · EMアルゴリズム

**带着问题读**

- 中身の見えない袋からライム飴が続けて出ても、袋の中身を確定できないのはなぜだろう。
- 混ぜた飴がどの袋から来たか不明なとき、出所と各袋の割合をどう推定できるだろう。

| 复校前 | 复校后 |
| --- | --- |
| 中身の見えない複数の袋には、サクランボ飴とライム飴が異なる割合で入っている。どの袋を選んだか分からないまま、一つずつ取り出す。ライム飴が続けばライムの多い袋だと考えやすくなるが、ほかの可能性がすぐ消えるわけではない。ベイズ学習はこの更新を計算する。<br><br>最も可能性の高い仮説を一つ選ぶ方法も、複数の仮説の予測を合わせる方法もある。少ない例から一つに決めると、予測が過信になりやすい。著者は最尤推定と事前分布も比較する。見なかった結果が現実に不可能とは限らない。<br><br>飴を混ぜて出所が分からなくなれば、重要な情報が隠れた状態になる。EMは出所の推定とパラメータの調整を交互に繰り返す。便利な方法だが、初期値が結果に影響することがあり、大域的な最適解は一般に保証されない。 | 一粒目はライム。二粒目もライム。さて、次にサクランボ味が出る確率は？　この二粒の割合をそのまま使う最尤推定なら、答えはゼロだ。まだ二粒しか取り出していないのに、ずいぶん思い切った予測ではないか。<br><br>本書には、二つの味の配合が違う袋が何種類か登場する。サクランボ味だけの袋は一粒目で候補から消える。両方の味が入った袋はまだ残る。ベイズ流の予測では、この二粒を手がかりに、どの袋を選んだ可能性が高いかを計算する。可能性の高い袋ほど、次の味の予測に大きく反映させる。サクランボにもまだ出番がある。<br><br>今度は何袋かの飴を混ぜてしまおう。EMでは、手に取った一粒がそれぞれの袋から来た確率を見積もる。その見積もりで各袋の配合を計算し直し、新しい配合をもとに一粒ずつ出所を見直す。最初に仮定する配合を変えると、落ち着く先も変わりうる。 |

### [제2편 제2장: 은행과 신용을 받치는 것](../guides/wealth-of-nations.ko.json)

**关键词**　지폐 · 은행 신용 · 현금계정 · 태환 · 만기 불일치

**带着问题读**

- 지폐를 늘리는 것만으로 같은 양의 식량과 도구가 생기지 않는 이유는 무엇인가?
- 지폐를 금이나 은으로 바꾸려는 사람은 오늘 창구에 왔는데 은행이 빌려준 돈은 몇 년 뒤에야 돌아온다면 어떻게 될까?

| 复校前 | 复校后 |
| --- | --- |
| 스미스는 화폐를 물건이 움직이도록 돕는 바퀴에 비유한다. 바퀴는 중요하지만 그 위에 실린 식량과 옷 전부는 아니다. 신뢰할 수 있는 지폐와 은행 신용은 거래에 필요한 금속을 줄일 수 있다.<br><br>그는 스코틀랜드의 현금계정, 어음 할인, 인출 사태, 에든버러와 런던 사이에서 계속 갱신되는 어음을 자세히 다룬다. 장부에서 빚을 계속 연장할 수 있다고 해서 사업이 갚을 돈을 벌었다는 뜻은 아니다. 즉시 지급 약속과 느린 회수가 만날 때 취약성이 드러난다.<br><br>그는 소액 지폐 제한을 비롯한 일부 은행 규제도 지지했다. 신용을 ‘공중의 길’에 비유할 때 편리함과 튼튼한 지지대의 필요성은 함께 간다. 18세기 태환 지폐의 논의를 현대 화폐제도에 그대로 옮겨서는 안 된다. | 곡식을 수레에 싣고 장에 간다. 바퀴가 없으면 낭패지만 곡식이 얼마나 실렸는지 셀 때 바퀴까지 보태는 사람은 없다. 스미스는 화폐를 이 바퀴에 빗댄다. 사람들이 믿고 받는 지폐가 돌기 시작하면 거래에 쓰던 금과 은의 일부를 다른 데 쓸 수 있다.<br><br>스코틀랜드 상인들은 은행의 현금계정과 어음 할인을 이용했다. 그런데 에든버러와 런던 사이를 몇 번이고 오가는 어음을 따라가다 보면 이상한 대목이 나온다. 새 어음을 발행해 만기가 된 어음을 갚을 때마다 비용은 쌓이는데, 정작 사업으로는 빚을 갚을 만큼 돈을 벌지 못했다.<br><br>스미스가 말하는 18세기 태환 지폐는 받은 그날로 은행에 가서 금이나 은으로 바꿔 달라고 할 수 있었다. 은행이 빌려준 돈은 몇 년 뒤에나 돌아온다면 어떨까? 신용을 공중에 놓은 길에 빗댄 스미스는 지폐를 받아 쓰는 사람들을 보호하려고 소액 지폐 발행을 제한하는 데도 찬성했다. |

### [अध्याय 5: सामने वाला भी सोच रहा है](../guides/aima-third-edition.hi.json)

**关键词**　मिनिमैक्स · अल्फा-बीटा प्रूनिंग · मूल्यांकन फलन · क्षितिज प्रभाव · छिपी जानकारी

**带着问题读**

- खेल वृक्ष की एक शाखा में 14 अंक दिखें तो भी वे अंक मिलना तय क्यों नहीं है?
- अगर खेल के नियमों के मुताबिक़ आप एक ही चाल चल सकते हैं, तो दस मिनट और सोचने से वह चाल बदलेगी क्या?

| 复校前 | 复校后 |
| --- | --- |
| खेल वृक्ष की एक शाखा में 14 अंक का आकर्षक परिणाम है। लेकिन अगला चुनाव प्रतिद्वंद्वी का है। यदि वह परिणाम दो अंक तक घटा सकता है, तो आप 14 अंक पर भरोसा नहीं कर सकते। मिनिमैक्स प्रतिद्वंद्वी की प्रतिक्रिया देखकर अपना सबसे अच्छा सुनिश्चित परिणाम चुनता है।<br><br>मानिए एक चाल कम से कम तीन अंक देती है और दूसरी में प्रतिद्वंद्वी दो अंक पर रोक सकता है। दूसरी चाल की कुछ बाकी शाखाएँ चुनाव नहीं बदलेंगी, इसलिए उन्हें गिनने की जरूरत नहीं है। अल्फा-बीटा प्रूनिंग यही काम करती है। पहले किस चाल को देखें, इससे बची हुई गणना बदलती है।<br><br>वास्तविक खेल वृक्ष अक्सर अंत तक खोजने के लिए बहुत बड़े होते हैं। प्रोग्राम तय गहराई पर रुककर अधूरी स्थिति का अनुमान लगाता है। कभी चाल नुकसान को सीमा के पार टाल देती है और समस्या हल हुई लगती है। इसे क्षितिज प्रभाव कहते हैं। पासे और छिपी गोटियाँ निर्णय की जरूरतें और बदल देती हैं। | खेल वृक्ष की एक शाखा के सिरे पर 14 अंक लिखे हैं। वहाँ तक कौन जाने देगा? अगली चाल सामने वाले की है और वह आपको 2 अंकों पर रोक सकता है। यहाँ दोनों खिलाड़ियों को पूरा बोर्ड दिखता है और संयोग की कोई भूमिका नहीं है। आपका हर फ़ायदा दूसरे का उतना ही नुकसान है। मिनिमैक्स में अपनी हर चाल के लिए देखिए कि सामने वाले के सबसे अच्छे जवाब के बाद भी आपके कितने अंक पक्के हैं। जहाँ यह गिनती सबसे अधिक है, वही चाल चुनिए।<br><br>मान लीजिए कि पहली चाल से कम से कम 3 अंक मिलेंगे। दूसरी चाल का एक जवाब आपको 2 अंकों पर रोक देगा। अब सामने वाले के बाकी जवाबों की जाँच क्यों करें? अल्फा-बीटा प्रूनिंग में कितना काम बचता है, यह इस पर भी निर्भर है कि कौन सी चाल पहले जाँची।<br><br>पूरी बाज़ी का हिसाब लगाना मुश्किल हो तो प्रोग्राम कुछ चालें आगे तक देखकर उस वक़्त की स्थिति को अंक देता है। कोई चाल नुकसान को बस इस सीमा से आगे खिसका दे तो ख़तरा टला हुआ लगता है। इसे क्षितिज प्रभाव कहते हैं। पासे वाले खेल में हर अंक की प्रायिकता भी गिननी पड़ती है। कुछ मोहरे छिपे हों तो अभी तक मिले सुराग भी काम आते हैं। |

## 验收

本地核对 97 本、485 篇导读、8,865 节略读的接口、文件散列、章节页面及 Swift 解码与阅读器转换。服务端 14 项、网页 6 项测试通过。章节脉络保持为空。本次未改 App 或部署。
