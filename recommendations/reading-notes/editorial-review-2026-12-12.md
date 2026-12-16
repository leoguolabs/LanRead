# 澜阅书单旧稿复查 · 2026 年 12 月 12 日

[八本中文选读](editorial-samples-2026-12-12.md)　·　[本地书单索引](../../server/app/static/discover/data/guides.json)　·　[榜单快照](../snapshots/full-text-top-2000-2026-12-11.json)

## 改了哪些内容

对照本轮开始时的本地索引，原有 55 本书均有文字调整。共改动 169 份语言版本，其中 129 份改了导读正文。改过的 2,083 份章节略读里，936 份改了概览，718 份改了阅读问题，1,779 份改了阅读要点。这几项有重叠。只调整全书导读的书目，章节改动数记为零。

全库查了内容结构、重复和本地页面。文字复查看过各书中文导读，并按章节和语种选取薄弱处重写。部分书做了五语逐章改写，部分只改几段。复查沿用了原书阅读笔记和既有稿件，本轮没有把所有原著从头再读一遍，也未逐句校完五种语言的全部稿件。

采用 ste80-humanizer 删除套话和机械重复的开头（§3、§4、§7），让人物自己说话、做事，长句按意思拆开（S1、S6、S8）。遇到假说和有争议的说法，保留作者原有的限定（S9）。复查前有 3,297 条要点逐字出现在同章概览里，复查后为零。这项检查只识别原句重复。原先有 100 份略读带有章节脉络，当前全部留空。

## 本地覆盖和核验

按 2026 年 12 月 7 日当周的快照，本周 52/120 本有五语稿，历史总榜前 2,000 本中有 57 本。本周全部书目已包含在总榜范围内。入库数量和通读数量分开记。

- 当前 57 本、285 份导读、4,885 份章节略读，包含 977 个跨语言对应的阅读单元。每份至少 4 个关键词、2 个阅读问题和 3 条阅读要点。
- 逐份核对 JSON、内容散列、静态文件、本地 App 接口和网页输出的导读、标题及概览。另用项目中的 Swift 解码器和阅读器转换代码核验全库，未运行模拟器。Ego Lite 对每本每语抽查至少一页，核对网页运行后显示的目标、要点、关键词、问题、概览，并检查未出现章节脉络。
- 《数据密集型应用系统设计》沿用 model 来源，《计算机程序的构造和解释》沿用未标注来源的旧笔记，均不算新通读。其余 55 本标记为 source，具体版本和缺页以阅读记录为准。《魔鬼出没的世界》的 OCR 文本覆盖 25 章，缺少纸书末尾索引。
- 《深度工作》和 The Mom Test 的 10 份旧模型稿移入 [旧稿目录](superseded/)，本地索引继续采用有全文依据的版本。旧预览核验记录保留。本轮没有线上部署，也没有改动 App 或提示词。
- 《程序员面试金典》已核验 712 页候选 PDF，读到第一部分末尾，尚未通读，不计入书单成品。

## 本轮新增五语书目

| 本周 | 总榜 | 书名 | 每语单元 |
| ---: | ---: | --- | ---: |
| 28 | 470 | [监视资本主义时代](../guides/surveillance-capitalism.zh-Hans.json) | 18 |
| — | 1475 | [一个温和的建议](../guides/a-modest-proposal.zh-Hans.json) | 1 |

《监视资本主义时代》沿用此前的完整阅读记录，补齐并重写五语稿。《一个温和的建议》依据[古登堡计划英文全文](https://www.gutenberg.org/ebooks/1080)通读，原作没有分章。返工中重新通读了[《机器停转之日》](https://standardebooks.org/ebooks/e-m-forster/short-fiction/text/the-machine-stops)和[《蛋》](https://www.galactanet.com/oneoff/theegg.html)，也核对了[《君主论》英译本](https://www.gutenberg.org/ebooks/1232)及[《风格的要素》早期版](https://www.gutenberg.org/ebooks/37134)的具体段落。

## 逐书改动

点击语种打开修订稿。导读、略读、概览三列均按语种分别计数。略读栏包括单独改过关键词、问题、阅读目标或重点句的章节，概览栏只数正文有变化的章节。

| 本周 | 总榜 | 书名 | 有改动的语种 | 导读 | 略读 | 概览 |
| ---: | ---: | --- | --- | ---: | ---: | ---: |
| 1 | 58 | 新机器的灵魂 | [中](../guides/the-soul-of-a-new-machine.zh-Hans.json)、[英](../guides/the-soul-of-a-new-machine.en.json)、[日](../guides/the-soul-of-a-new-machine.ja.json)、[韩](../guides/the-soul-of-a-new-machine.ko.json)、[印地](../guides/the-soul-of-a-new-machine.hi.json) | 3 | 90 | 63 |
| 2 | 150 | Lisp 之境：用游戏学编程 | [中](../guides/land-of-lisp.zh-Hans.json)、[英](../guides/land-of-lisp.en.json)、[日](../guides/land-of-lisp.ja.json)、[韩](../guides/land-of-lisp.ko.json)、[印地](../guides/land-of-lisp.hi.json) | 5 | 64 | 64 |
| 3 | 813 | 安全工程：构建可靠分布式系统指南 | [中](../guides/security-engineering-v3.zh-Hans.json)、[英](../guides/security-engineering-v3.en.json)、[日](../guides/security-engineering-v3.ja.json)、[韩](../guides/security-engineering-v3.ko.json)、[印地](../guides/security-engineering-v3.hi.json) | 5 | 60 | 60 |
| 4 | 79 | 异类：不一样的成功启示录 | [中](../guides/outliers.zh-Hans.json)、[英](../guides/outliers.en.json)、[日](../guides/outliers.ja.json)、[韩](../guides/outliers.ko.json)、[印地](../guides/outliers.hi.json) | 5 | 55 | 55 |
| 5 | 303 | 哲学研究 | [中](../guides/philosophical-investigations.zh-Hans.json)、[英](../guides/philosophical-investigations.en.json)、[日](../guides/philosophical-investigations.ja.json)、[韩](../guides/philosophical-investigations.ko.json)、[印地](../guides/philosophical-investigations.hi.json) | 5 | 56 | 41 |
| 6 | 95 | 人工智能：一种现代的方法 | [中](../guides/aima-third-edition.zh-Hans.json) | 1 | 2 | 2 |
| 7 | 304 | 皇帝新脑 | [中](../guides/emperors-new-mind-1999.zh-Hans.json)、[英](../guides/emperors-new-mind-1999.en.json)、[日](../guides/emperors-new-mind-1999.ja.json)、[韩](../guides/emperors-new-mind-1999.ko.json)、[印地](../guides/emperors-new-mind-1999.hi.json) | 5 | 6 | 6 |
| 8 | 170 | 优秀到不能被忽视 | [中](../guides/so-good-they-cant-ignore-you.zh-Hans.json) | 1 | 2 | 2 |
| 9 | 460 | 自由™ | [中](../guides/freedom-tm.zh-Hans.json)、[英](../guides/freedom-tm.en.json)、[日](../guides/freedom-tm.ja.json)、[韩](../guides/freedom-tm.ko.json)、[印地](../guides/freedom-tm.hi.json) | 5 | 72 | 72 |
| 10 | 196 | 魔鬼出没的世界：科学，照亮黑暗的蜡烛 | [中](../guides/demon-haunted-world-1997.zh-Hans.json) | 1 | 1 | 1 |
| 11 | 169 | 黑暗的左手 | [中](../guides/the-left-hand-of-darkness.zh-Hans.json)、[英](../guides/the-left-hand-of-darkness.en.json)、[日](../guides/the-left-hand-of-darkness.ja.json)、[韩](../guides/the-left-hand-of-darkness.ko.json)、[印地](../guides/the-left-hand-of-darkness.hi.json) | 5 | 45 | 45 |
| 12 | 149 | 清单革命 | [中](../guides/the-checklist-manifesto.zh-Hans.json) | 1 | 3 | 3 |
| 14 | 657 | JavaScript 忍者秘籍 | [日](../guides/secrets-javascript-ninja.ja.json)、[韩](../guides/secrets-javascript-ninja.ko.json)、[印地](../guides/secrets-javascript-ninja.hi.json) | 0 | 42 | 0 |
| 15 | 505 | 白板：现代思想对人性的否认 | [中](../guides/the-blank-slate.zh-Hans.json) | 1 | 0 | 0 |
| 16 | 270 | 统计数字会撒谎 | [中](../guides/how-to-lie-with-statistics-1954.zh-Hans.json)、[英](../guides/how-to-lie-with-statistics-1954.en.json)、[日](../guides/how-to-lie-with-statistics-1954.ja.json)、[韩](../guides/how-to-lie-with-statistics-1954.ko.json)、[印地](../guides/how-to-lie-with-statistics-1954.hi.json) | 5 | 50 | 50 |
| 18 | 225 | 算法心得 | [中](../guides/hackers-delight.zh-Hans.json)、[英](../guides/hackers-delight.en.json)、[日](../guides/hackers-delight.ja.json)、[韩](../guides/hackers-delight.ko.json)、[印地](../guides/hackers-delight.hi.json) | 1 | 5 | 5 |
| 19 | 145 | 我是个怪圈 | [中](../guides/i-am-a-strange-loop.zh-Hans.json) | 0 | 1 | 1 |
| 20 | 312 | 点亮心灵 | [中](../guides/the-mind-illuminated.zh-Hans.json) | 1 | 0 | 0 |
| 21 | 482 | AWK 程序设计语言 | [中](../guides/awk-1988.zh-Hans.json) | 1 | 0 | 0 |
| 22 | 704 | 凸优化 | [中](../guides/convex-optimization.zh-Hans.json) | 1 | 0 | 0 |
| 23 | 96 | 大教堂与市集 | [中](../guides/cathedral-and-bazaar.zh-Hans.json) | 0 | 1 | 1 |
| 24 | 147 | 理想国 | [中](../guides/republic.zh-Hans.json) | 1 | 0 | 0 |
| 25 | 171 | 超级智能 | [中](../guides/superintelligence.zh-Hans.json) | 1 | 0 | 0 |
| 26 | 16 | 编译原理 | [中](../guides/compilers-second-edition.zh-Hans.json) | 1 | 0 | 0 |
| 27 | 409 | 经典力学的结构与解释 | [中](../guides/sicm.zh-Hans.json) | 1 | 0 | 0 |
| 29 | 74 | 计算系统要素：从零开始构建现代计算机 | [中](../guides/elements-of-computing-systems-second-edition.zh-Hans.json)、[英](../guides/elements-of-computing-systems-second-edition.en.json)、[日](../guides/elements-of-computing-systems-second-edition.ja.json)、[韩](../guides/elements-of-computing-systems-second-edition.ko.json)、[印地](../guides/elements-of-computing-systems-second-edition.hi.json) | 1 | 65 | 4 |
| 30 | 161 | 习惯的力量 | [中](../guides/the-power-of-habit.zh-Hans.json) | 1 | 0 | 0 |
| 32 | 66 | On Lisp：Lisp 高级编程技术 | [中](../guides/on-lisp.zh-Hans.json) | 1 | 0 | 0 |
| 33 | 32 | 深度工作：如何有效使用每一点脑力 | [中](../guides/deep-work-fulltext-2016.zh-Hans.json) | 0 | 1 | 1 |
| 34 | 421 | 一无所有 | [中](../guides/the-dispossessed.zh-Hans.json)、[英](../guides/the-dispossessed.en.json)、[日](../guides/the-dispossessed.ja.json)、[韩](../guides/the-dispossessed.ko.json)、[印地](../guides/the-dispossessed.hi.json) | 5 | 29 | 29 |
| 36 | 194 | 从优秀到卓越 | [中](../guides/good-to-great.zh-Hans.json) | 0 | 1 | 1 |
| 37 | 390 | C++ 语言导览 | [中](../guides/a-tour-of-cpp-first-edition.zh-Hans.json) | 1 | 0 | 0 |
| 38 | 434 | 增长之道 | [中](../guides/traction-weinberg-mares.zh-Hans.json) | 1 | 0 | 0 |
| 39 | 216 | 战争是个骗局 | [中](../guides/war-is-a-racket.zh-Hans.json) | 1 | 0 | 0 |
| 40 | 44 | 动物农场 | [中](../guides/animal-farm.zh-Hans.json)、[英](../guides/animal-farm.en.json)、[日](../guides/animal-farm.ja.json)、[韩](../guides/animal-farm.ko.json)、[印地](../guides/animal-farm.hi.json) | 5 | 50 | 50 |
| 41 | 335 | 模式识别与机器学习 | [中](../guides/pattern-recognition-and-machine-learning.zh-Hans.json)、[英](../guides/pattern-recognition-and-machine-learning.en.json)、[日](../guides/pattern-recognition-and-machine-learning.ja.json)、[韩](../guides/pattern-recognition-and-machine-learning.ko.json)、[印地](../guides/pattern-recognition-and-machine-learning.hi.json) | 0 | 70 | 4 |
| 42 | 280 | 向加泰罗尼亚致敬 | [中](../guides/homage-to-catalonia.zh-Hans.json)、[英](../guides/homage-to-catalonia.en.json)、[日](../guides/homage-to-catalonia.ja.json)、[韩](../guides/homage-to-catalonia.ko.json)、[印地](../guides/homage-to-catalonia.hi.json) | 5 | 70 | 4 |
| 43 | 367 | Real World OCaml：OCaml 实战 | [中](../guides/real-world-ocaml-second-edition.zh-Hans.json) | 1 | 0 | 0 |
| 45 | 687 | 低谷 | [中](../guides/the-dip.zh-Hans.json) | 0 | 1 | 1 |
| 49 | 65 | 点石成金 | [中](../guides/dont-make-me-think-revisited.zh-Hans.json) | 1 | 0 | 0 |
| 52 | 105 | 妈妈测试 | [中](../guides/the-mom-test-fulltext-2013.zh-Hans.json) | 0 | 1 | 1 |
| 56 | 128 | 几何原本 | [中](../guides/euclids-elements.zh-Hans.json)、[英](../guides/euclids-elements.en.json)、[日](../guides/euclids-elements.ja.json)、[韩](../guides/euclids-elements.ko.json)、[印地](../guides/euclids-elements.hi.json) | 0 | 65 | 3 |
| 61 | 26 | 风格的要素 | [中](../guides/elements-of-style-1920.zh-Hans.json)、[英](../guides/elements-of-style-1920.en.json)、[日](../guides/elements-of-style-1920.ja.json)、[韩](../guides/elements-of-style-1920.ko.json)、[印地](../guides/elements-of-style-1920.hi.json) | 5 | 35 | 35 |
| 63 | 591 | 高性能浏览器网络 | [中](../guides/high-performance-browser-networking.zh-Hans.json)、[英](../guides/high-performance-browser-networking.en.json)、[日](../guides/high-performance-browser-networking.ja.json)、[韩](../guides/high-performance-browser-networking.ko.json)、[印地](../guides/high-performance-browser-networking.hi.json) | 0 | 90 | 0 |
| 67 | 511 | 进步与贫困 | [中](../guides/progress-and-poverty.zh-Hans.json)、[英](../guides/progress-and-poverty.en.json)、[日](../guides/progress-and-poverty.ja.json)、[韩](../guides/progress-and-poverty.ko.json)、[印地](../guides/progress-and-poverty.hi.json) | 3 | 225 | 34 |
| 68 | 213 | 经济学一课（1946 年初版） | [中](../guides/economics-in-one-lesson-1946.zh-Hans.json)、[英](../guides/economics-in-one-lesson-1946.en.json)、[日](../guides/economics-in-one-lesson-1946.ja.json)、[韩](../guides/economics-in-one-lesson-1946.ko.json)、[印地](../guides/economics-in-one-lesson-1946.hi.json) | 5 | 120 | 4 |
| 71 | 245 | 游戏编程模式 | [中](../guides/game-programming-patterns.zh-Hans.json)、[英](../guides/game-programming-patterns.en.json)、[日](../guides/game-programming-patterns.ja.json)、[韩](../guides/game-programming-patterns.ko.json)、[印地](../guides/game-programming-patterns.hi.json) | 1 | 105 | 0 |
| 81 | 495 | 程序员的范畴论 | [中](../guides/category-theory-for-programmers.zh-Hans.json)、[英](../guides/category-theory-for-programmers.en.json)、[日](../guides/category-theory-for-programmers.ja.json)、[韩](../guides/category-theory-for-programmers.ko.json)、[印地](../guides/category-theory-for-programmers.hi.json) | 5 | 155 | 36 |
| 112 | 50 | 国富论 | [中](../guides/wealth-of-nations.zh-Hans.json) | 1 | 0 | 0 |
| 119 | 38 | 程序设计方法（第二版） | [中](../guides/how-to-design-programs-second-edition.zh-Hans.json)、[英](../guides/how-to-design-programs-second-edition.en.json)、[日](../guides/how-to-design-programs-second-edition.ja.json)、[韩](../guides/how-to-design-programs-second-edition.ko.json)、[印地](../guides/how-to-design-programs-second-edition.hi.json) | 5 | 210 | 23 |
| 120 | 157 | 君主论 | [中](../guides/the-prince.zh-Hans.json)、[英](../guides/the-prince.en.json)、[日](../guides/the-prince.ja.json)、[韩](../guides/the-prince.ko.json)、[印地](../guides/the-prince.hi.json) | 5 | 130 | 130 |
| — | 15 | 数据密集型应用系统设计 | [中](../guides/ddia.zh-Hans.json)、[英](../guides/ddia.en.json)、[日](../guides/ddia.ja.json)、[韩](../guides/ddia.ko.json)、[印地](../guides/ddia.hi.json) | 5 | 60 | 60 |
| — | 20 | 计算机程序的构造和解释 | [中](../guides/sicp.zh-Hans.json)、[英](../guides/sicp.en.json)、[日](../guides/sicp.ja.json)、[韩](../guides/sicp.ko.json)、[印地](../guides/sicp.hi.json) | 5 | 25 | 25 |
| — | 228 | 机器停转之日 | [中](../guides/the-machine-stops.zh-Hans.json)、[英](../guides/the-machine-stops.en.json)、[日](../guides/the-machine-stops.ja.json)、[韩](../guides/the-machine-stops.ko.json)、[印地](../guides/the-machine-stops.hi.json) | 5 | 15 | 15 |
| — | 1291 | 蛋 | [中](../guides/the-egg.zh-Hans.json)、[英](../guides/the-egg.en.json)、[日](../guides/the-egg.ja.json)、[韩](../guides/the-egg.ko.json)、[印地](../guides/the-egg.hi.json) | 5 | 5 | 5 |
