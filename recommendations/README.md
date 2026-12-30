# 澜阅书单

## 繁体中文

书单、章节导读及 App 使用 `zh-Hant`，官网使用 `/zh-hant/`。简体中文仍使用 `zh-Hans` 和 `/zh/`。导读按语言独立发布，书名、关键词和释义应采用台湾常用说法，保留原书的章节顺序、外文专名和来源链接。若有简体版，请核对同章关键词与释义的对应关系。不要覆盖已校订的繁体稿。

重建书目和内容简介前，需在构建环境安装 `OpenCC==1.4.2`，例如用 `uv run --with OpenCC==1.4.2` 运行原有构建命令。`traditional_chinese.py` 按书籍主题选词，生成 `zhHant`、`subtitleHant` 和 `summaryHant`。服务器直接读取生成的静态文件，不需要安装转换工具。

构建书目时，`build_catalog.py` 会读取站点 `data/guides.json` 指向的已发布繁体导读，用导读标题补齐缺失的繁体书名，并将不同译名加入搜索别名。[校订书名](catalog-titles.json)按作品编号保存本批核过的简体书名和其他语言的搜索别名。重建时先应用校订的简体书名，再补充导读译名，保留原有检索入口。请一并发布 `books.json`、`featured.json`、`records/` 及 `catalog.json`。`catalog.json` 中的 `booksSHA256` 随书目内容更新，让旧版 iOS App 在内置索引过期时从网站加载新书目。

从仓库根目录运行以下命令可为已有的简体导读生成繁体初稿。命令会检查原稿、重建授权说明、校验关键词和释义，遇到同名输出文件时停止。核对书名、专有名词和具体语境后，再按下文的发布流程处理。

```sh
uv run --with OpenCC==1.4.2 python recommendations/scripts/guide.py draft-zh-hant \
  recommendations/guides/atomic-habits.zh-Hans.json --output /tmp/atomic-habits.zh-Hant.json
```

**[30 本书，六语导读](reading-notes/guide-batch-30-2026-12-29.md)**　[15 组对读](reading-notes/guide-batch-30-samples-2026-12-29.md)里，洛克哈特留给读者的立方体，在《街斗数学》里拆成了六座棱锥。每本选一节，另附[底本和校读记录](reading-notes/guide-batch-30-crosschecks-2026-12-29.md)。

2026 年 12 月 30 日，本地新增 30 本、180 篇导读，每种语言各 1,038 节。合计 447 本、2,682 篇六语导读、77,796 节略读和 304,052 条关键词解读。以下各批保留当时的语言范围和发布状态。

**[每本读一节](reading-notes/guide-batch-100-samples-2026-12-29.md)**　从《德古拉》里早到一小时的驿车读到《八十天环游地球》里路路通的家传表。100 本新书各选一节，末尾再读 6 本旧书，共 107 节中文导读。

**[新增 100 本导读和全库关键词解读](reading-notes/guide-batch-100-2026-12-28.md)**　这批五语稿已写入本地书单，每种语言各 2,122 节。原有 317 本也补齐了关键词解读。当时本地共 417 本、2,085 篇导读、59,640 节略读，按章节和语言计有 237,750 条解读。下方各批数字和发布状态均为当时的记录。

**[七本试读与交接记录](reading-notes/handoff-seven-2026-12-14.md)**　总榜前 2,000 本中已有 204 本在本地书单提供五语稿。下次接手请按作品编号核对未完成项。

**本地阅读进度**　[2026 年 12 月 7 日这一周的 120 本书](reading-notes/weekly-120-2026-12-07.md)均已写入本地书单。点书名旁的语言可查看五语导读和章节略读，末栏列出阅读记录。下文中的线上发布情况按各批次当时的记录保留。

[首批 55 本的复校记录](reading-notes/editorial-review-55-2026-12-13.md)可查旧稿的改动范围。两本技术书随后按原书重读重写，《计算机程序的构造和解释》由每语 5 节扩到 30 节，《数据密集型应用系统设计》由 12 节扩到 29 节。[这一批的中文试读和五语全文](reading-notes/editorial-top-15-20-37-1934-2026-12-13.md)还收录了《沉思录》和《阅读的权利》。

想看文字怎么改，可以对读[《新机器的灵魂》怎么交班](reading-notes/editorial-soul-2026-12-13.md)、[《Lisp 之境》的加法](reading-notes/editorial-lisp-2026-12-13.md)、[车轮卸下时，路人看见时](reading-notes/editorial-revisit-6-28-2026-12-13.md)、[《监视资本主义时代》十二章](reading-notes/editorial-surveillance-2026-12-13.md)、[《人工智能》里的两块蛋糕和一块橡皮](reading-notes/editorial-aima-2026-12-13.md)、[《人工智能》的两只杯子](reading-notes/editorial-aima-14-16-2026-12-13.md)、[《经济学一课》毛衣的差价](reading-notes/editorial-eco-2026-12-13.md)、[《君主论》里的集市和桥](reading-notes/editorial-prince-2026-12-13.md)、[《On Lisp》的两种怪读法](reading-notes/editorial-on-lisp-2026-12-14.md)、[《点亮心灵》的两次鸟鸣](reading-notes/editorial-mind-2026-12-14.md)和[《国富论》里的秤和窗户](reading-notes/editorial-wealth-2026-12-13.md)。

[总榜第 2 至 5 本的中文试读和五语稿](reading-notes/editorial-top-2-5-2026-12-13.md)收录《哥德尔、艾舍尔、巴赫》《思考，快与慢》《雪崩》和《人性的弱点》，也记下了补核的章节分界和史料。

[总榜第 9、12、18 本的中文试读和五语稿](reading-notes/editorial-top-9-12-18-2026-12-13.md)收录《代码整洁之道》《美丽新世界》和《精益创业》。

[总榜第 23、140 本的中文试读和五语稿](reading-notes/editorial-top-23-140-2026-12-13.md)收录《程序员修炼之道》和《共产党宣言》。

[四怎么成了质数？](reading-notes/editorial-top-13-1178-1892-2026-12-13.md)收录《代码大全》《荒原》和《抄写员巴特比》的五语稿、试读和版本核对记录。

[钻石手镯和一卷糊照片](reading-notes/editorial-top-8-25-2026-12-13.md)把《阿特拉斯耸耸肩》第一部第六章和《三体》第六章放在一起读，附五语稿和版本说明。

[罐子、羊毛和一块黑面包](reading-notes/editorial-top-27-604-1843-2026-12-13.md)收录《禅与摩托车维修艺术》《道德手册》和《论公民不服从的义务》，可按语言打开全文。

[生日合影和后厨的点菜单](reading-notes/editorial-top-11-24-2026-12-14.md)收录《算法导论》和《Rust 程序设计语言》的五语稿与版本说明。

[一碗牛奶和两声钥匙响](reading-notes/editorial-top-612-2026-12-14.md)收录《变形记》的五语稿与版次。

[有半小时，尼克在树下避雨](reading-notes/editorial-top-114-2026-12-14.md)收录《了不起的盖茨比》五语稿和第五章试读。

[谁捡到了书，谁认得书里的字](reading-notes/editorial-top-21-29-2026-12-14.md)收录《钻石时代》和《笨办法学 Python》第三版的五语稿。

[想离家的人一夜没挪窝](reading-notes/editorial-top-135-2026-12-14.md)收录《悉达多》的五语稿和《儿子》一章的试读。

[一个空格装得下几次春耕](reading-notes/editorial-top-30-2026-12-14.md)收录《枪炮、病菌与钢铁》五语稿和第六章试读。

[图书馆员把书掂了一掂](reading-notes/editorial-top-650-2026-12-14.md)收录《一个数学家的辩白》五语稿、第十二节和两张素数表。

[隔着一英尺算五百年](reading-notes/editorial-top-33-2026-12-14.md)收录《基地》的五语稿和第一部试读。

[房门那边的另一个儿子](reading-notes/editorial-top-31-2026-12-14.md)收录《沙丘》五语稿和四十周年后记试读。

[三十秒，别让麦片泡软了](reading-notes/editorial-top-17-2026-12-14.md)收录《编码宝典》五语稿和第五十六章试读。

[一台电脑挪五米](reading-notes/editorial-top-34-2026-12-14.md)收录《毫无意义的工作》五语稿和三个容易算错的地方。

[让 150 排在 70 前面](reading-notes/editorial-top-35-2026-12-14.md)收录 1978 年第一版《C 程序设计语言》的五语稿、索引练习和附录校读。

[等到霍尔顿坐下来](reading-notes/editorial-top-120-2026-12-14.md)收录《麦田里的守望者》五语稿和第 25 章试读。

[安德为什么只读四行就去看落款](reading-notes/editorial-top-40-2026-12-14.md)收录《安德的游戏》的五语稿和第 9 章试读。

[把旧金山湾搬进仓库](reading-notes/editorial-top-46-2026-12-14.md)收录《从 0 到 1》的五语稿和第 6 章试读。

[午饭怎么只剩了番茄](reading-notes/editorial-top-39-47-72-2026-12-14.md)收录《The Little Schemer》《设计模式》和《娱乐至死》的五语稿与试读。

[机器人怎么还在邮局](reading-notes/editorial-top-71-2026-12-14.md)收录《JavaScript 编程精解》的五语稿和第 7 章试读。

[一张名单，一辆出租车，一杯牛奶](reading-notes/editorial-top-68-69-84-2026-12-14.md)收录《蝇王》《掌控习惯》《华氏451》的中文试读与五语稿。

[一枚没颁的勋章，一枚领回的顶针](reading-notes/editorial-top-88-1841-2026-12-14.md)收录《一九八四》和《爱丽丝漫游奇境》的五语全文、中文试读和版本说明。

[去干洗店接孩子排第几](reading-notes/editorial-top-61-2026-12-14.md)收录《Haskell 趣学指南》的五语稿、第九章试读和第十章的路线复算。

[一只甜甜圈和十五个鲍勃](reading-notes/editorial-top-52-980-2026-12-14.md)收录《手写解释器》《圣诞颂歌》的五语稿和两节试读。

[差评上了封套](reading-notes/editorial-top-73-2026-12-14.md)收录《随机漫步的傻瓜》五语稿，并复算了五年全胜和同生日的两个例子。

[认出来，还来得及吗](reading-notes/editorial-top-1689-2026-12-14.md)收录《诗学》五语稿和第十三、十四章对读。

[多出的两分和电话里的三秒](reading-notes/editorial-top-81-80-2026-12-14.md)收录《实用 Common Lisp》《盲视》的五语稿。

[车修好了，面试才有了下文](reading-notes/editorial-top-62-2026-12-14.md)收录《DOOM 启世录》五语稿和第二章试读。

[钢琴家弹错的那个地方](reading-notes/editorial-top-57-2026-12-14.md)收录《我们为什么要睡觉》的五语稿。第六章对读图和图注，第十一章对读书里的字谜和论文。

[迈克说了声“我们”](reading-notes/editorial-top-75-83-2026-12-14.md)收录《严厉的月亮》和《加速》的五语稿。

[客厅里明明有地方坐](reading-notes/editorial-top-86-2026-12-14.md)收录《头号玩家》的五语稿和第二十五章试读。

[为什么多送一个蛋也好](reading-notes/editorial-top-77-2026-12-14.md)收录《债》的五语导读、每语 42 节略读和第五章的故事出处。

[三副的黄油，谁的帽子](reading-notes/editorial-top-36-2026-12-14.md)收录《白鲸》五语全文、第三十四章试读和第九十九章的雪茄账。

[谁替孩子们留了四个座位](reading-notes/editorial-top-103-2026-12-14.md)收录《杀死一只知更鸟》五语稿和第十六章试读。

[一本舍不得撒手的旧书](reading-notes/editorial-top-350-2026-12-14.md)收录《黑暗的心》五语稿和第二部的试读。

[谁能让树林长得跟表格一样](reading-notes/editorial-top-100-2026-12-14.md)收录《国家的视角》五语稿和第一章试读。

[谁肯给包裹盖上第三枚章](reading-notes/editorial-top-89-2026-12-14.md)收录《反脆弱》五语稿、第十九章试读和数字复核。

[一颗氦原子算分子吗](reading-notes/editorial-top-133-2026-12-14.md)收录《科学革命的结构》的五语稿及错色纸牌一节。

[两个大人都接得上她的下半句](reading-notes/editorial-top-108-2026-12-14.md)收录《海伯利安》的五语稿与版本核对记录。

[一封信要读给多少人听](reading-notes/editorial-top-92-2026-12-14.md)收录《罪与罚》五语稿及第一部第三章试读。

[明知答案不对，为什么还填 fred](reading-notes/editorial-top-118-2026-12-14.md)收录《修改代码的艺术》五语稿与燃料费一节试读。

[两个男孩都不在场，谁在收钱](reading-notes/editorial-top-93-2026-12-14.md)收录《富爸爸穷爸爸》五语稿和漫画室一节。

[明迪的咖啡停在嘴边](reading-notes/editorial-top-142-2026-12-14.md)收录《火星救援》的五语稿和第六章试读。

[怎么连第三个停车场都租下来了](reading-notes/editorial-top-152-2026-12-14.md)收录《创业维艰》的五语稿、版本核对和第二章试读。

[轮胎这两个字，你今天看过几回了](reading-notes/editorial-top-151-2026-12-14.md)收录《搞定》的五语稿和第十二章试读。

[两顿没吃上的早饭](reading-notes/editorial-top-250-2026-12-14.md)收录《审判》的五语稿、译本细节和第九章试读。

[没人勾选的一行，删了会怎样](reading-notes/editorial-top-156-2026-12-14.md)收录《怪诞行为学》的五语稿、校读说明和试读。

[电话响了，谁手里的表散了](reading-notes/editorial-top-195-2026-12-14.md)收录《系统之美》的五语稿、校读说明和试读。

[纸上那一笔，替谁省了口气](reading-notes/editorial-top-179-2026-12-14.md)收录《写作法宝》的五语稿、校读说明和试读。

[总榜前 2,000 本检索记录](reading-notes/top-2000-source-search-2026-12-13.json)按榜单顺序列出已入库的五语稿、待核版本和仍需寻找的书，开头附各项计数与检索范围。候选链接只供核查，不能据此认定已读完。

在独立网站按推荐人数、口碑、话题或年份找书，也可以在 LanRead 的「推荐」页签搜书。两端使用同一个作品编号和发布清单。点一本已经发布导读的书，App 会打开原有的章节速读界面，可以切换全书快速导读、章节目录和分页阅读。第一次打开会把这份导读存进书架，再次打开能接着读。

本次手动更新截至 2026-12-11 12:44（新加坡时间），收录 15,719 本有 Open Library 作品编号的书、285,353 次提及。已发布的《机器停转之日》含三个部分，《计算机程序的构造和解释》含五章，两本都提供简体中文、英语、日语、韩语和印地语导读。其余作品会在导读发布后自动显示阅读入口。读者可以在澜阅书单选书，再在网站或 LanRead 里打开导读。

全文阅读工作以历史总榜前 2,000 本及本周书单为范围，名单依照网站现行选书与排序逻辑固定在[工作快照](snapshots/full-text-top-2000-2026-12-11.json)。2026 年 12 月 7 日这一周的 120 本书均在前 2,000 本之内。已通读并在本地和线上书单发布五种语言导读的作品包括：安迪·威尔《蛋》的[作者网站英文全文](https://www.galactanet.com/oneoff/theegg_mod.html)、斯梅德利·巴特勒《战争是个骗局》的[1935 年初版电子全文](https://www.fadedpage.com/books/20160538/html.php)，马基雅维利《君主论》的 [W. K. Marriott 英译全文](https://www.gutenberg.org/cache/epub/1232/pg1232-images.html)，埃里克·雷蒙德《大教堂与市集》的 [2001 年修订版全文](https://monoskop.org/images/e/e0/Raymond_Eric_S_The_Cathedral_and_the_Bazaar_rev_ed.pdf)，乔治·奥威尔《动物农场》的[英文全文](https://gutenberg.net.au/ebooks01/0100011h.html)，以及威廉·斯特伦克《风格的要素》的[早期英文版](https://www.gutenberg.org/cache/epub/37134/pg37134-images.html)。《蛋》原作没有章节，因此作为一个阅读单元；《战争是个骗局》和《君主论》分别按所读版本的五章和 26 章整理；《大教堂与市集》按五篇论文、后记及两篇附录整理成八个单元，观点和预测保留其时代背景；《动物农场》按十章整理；《风格的要素》按早期版的七章整理，明确区分怀特后来修订、增写的版本，并标注英语用法建议的时代背景。《君主论》电子书还附有译者导言及两篇独立作品，这份导读覆盖《君主论》献辞和正文。书的原文未存入项目。前述两本起步导读是既有的按指定版本编写的阅读笔记，不计入这次通读成果。

另外，已通读 Ross Anderson《Security Engineering》[第三版正文](https://www.cl.cam.ac.uk/archive/rja14/book.html)的 29 章，并按五种语言生成全书导读与逐章略读，写入本地书单和 AWS 预览。书中部分事实与法规经过独立核对，详见[逐章阅读笔记](reading-notes/security-engineering-v3.progress.json)。原书临时文件未保留。

以上六部返工作品及《Security Engineering》的五种语言版本，均按生动、贴近原文的要求编写，重点放在关键词、阅读问题和章节概览；为兼容现有数据格式，其章节脉络字段保留为空。字段数量核对不能替代内容质量复核。App 内的生成提示词和界面调整另行处理。

已通读 Stephen Boyd 与 Lieven Vandenberghe《Convex Optimization》的 [作者网站全文](https://stanford.edu/~boyd/cvxbook/)，包括 11 章正文、习题题目、三个附录和书末资料；习题没有逐题求解。五种语言的导读和逐章略读已写入本地书单及当前 GCP 预览，并通过 App 接口与内容校验。阅读笔记见[凸优化阅读记录](reading-notes/convex-optimization.progress.json)，临时书籍文件已删除。

已通读柏拉图《理想国》[乔伊特英译本](https://www.gutenberg.org/ebooks/55201)的十卷对话，并部分参考译者导论。简体中文、英语、日语、韩语和印地语的全书导读与十卷略读已写入本地书单和当前 GCP 预览；五种语言的书籍索引与接口内容均已校验。各卷包含关键词、阅读问题和章节概览，兼容字段 `structure` 为空。阅读范围、版本及发布记录见[《理想国》阅读记录](reading-notes/republic.progress.json)。原书临时文件已删除；其他未完成书目仍在处理。

已通读 Gerald Jay Sussman、Jack Wisdom 与 Meinhard E. Mayer 的《Structure and Interpretation of Classical Mechanics》[第一版全文](https://groups.csail.mit.edu/mac/users/gjs/6946/sicm-html/book.html)，包括六章正文、两篇附录及习题题目；习题未逐题求解，程序未运行。五种语言的导读与六章、两篇附录略读已写入本地书单及当前 GCP 预览，并通过接口和内容哈希校验。阅读范围与版本说明见[阅读记录](reading-notes/sicm.progress.json)。

已通读 Paul Graham《On Lisp》[作者公开电子版](https://paulgraham.com/onlisptext.html)的二十五章、附录与注释，并使用 [David Drysdale 根据纸书扫描重建的图示](https://www.lurklurk.org/onlisp/onlisp.html)补核九处缺图或缺失箭头。作者勘误与现行 Common Lisp 规范中的相关差异也已核对。五种语言的全书导读和逐章略读已写入本地书单与当前 GCP 预览，并通过接口校验；详见[《On Lisp》阅读记录](reading-notes/on-lisp.progress.json)。原书临时文件与补图截图已删除。

书单封面优先使用服务器上的缩略图，其余从相应书库加载。二次核对了上轮剩下的 686 本，补到 474 张真实版本的封面，其中 53 张来自出版社或作者。15,719 本现行书目中，已有 15,507 本配有版本封面来源。剩余 212 本按各自的书名和作者排版，网络图片加载失败时也使用同一排版。[逐本封面核对记录](snapshots/cover-audit-2026-12-11.jsonl)

## 打开网站

在仓库根目录运行以下命令，浏览器打开本地独立站。独立站可以单独运行，也可随现有 LanRead 服务一起部署到 `/discover/`。

```sh
cd server
uv sync --frozen
uv run --frozen uvicorn app.discovery:site --host 127.0.0.1 --port 8762
```

本地独立站为 <http://127.0.0.1:8762/>。静态托管也可以直接使用 `server/app/static/discover/` 下的全部文件。独立 Python 服务会为书目、作者和章节生成可抓取的 HTML，并提供传输压缩。网站随包附有 RSS、站点地图、移动布局、明暗主题和离线缓存。已经打开过的导读整本可以离线阅读。

顶部的语言选择器会记住界面语言，缺省为简体中文。分享地址用 `ui` 记录界面语言，用 `lang` 记录当前导读语言。打开书时优先使用有对应译文的界面语言，导读页可以另选语言。书目显示索引中的书名，Hacker News 摘录保留原文。

在仓库根目录运行 `python3 recommendations/scripts/package_site.py` 即可生成可独立解压运行的 `build/LanRead-Discover.tar.gz`。包内含网站、发布工具和逐文件校验清单。

App 的「推荐」页默认显示季度推荐。季度和年度榜都读取网页的 `/discover/data/rankings.json`，按 `periodCount` 展示推荐人数，按 `asOf` 显示更新时间。搜索默认查全部图书，选择「可读导读」后只查有导读的书。

从「推荐」页或书籍详情可打开「书籍星图」。点星图右上角的双箭头切换全屏。全屏下可拖动、缩放、点选星点，再点中心星点打开书籍详情。退出全屏会保留选中的书和当前视野。

网页和 App 共用 `data/map.json`。全图包含 `data/books.json` 中的所有作品，按首个主题分区。每本书的位置固定。总览优先显示推荐人数较多的书，放大到 2、4、8 倍会逐级显示更多星点，8 倍起可看到视野内的所有书，最大可放大到 16 倍。顶部统计对应整张图或所选主题，缩放时保持不变。

在星图里输入书名、作者、别名或已收录的拼音，可以跨主题搜索全库。选中结果后，星图会回到全库视图，放大到 8 倍并将这本书居中。选中的书和与它相连的书会在缩小时保留。关联列表包含视野外的书。连线取自 `data/co-index.json` 的共同讨论记录，双向记录合并为一条线。没有记录的书也可定位。

`build_catalog.py` 会自动生成星图。只更新坐标和连线时，在仓库根目录运行 `python3 recommendations/scripts/build_book_map.py`。每个节点按顺序保存作品编号、横坐标、纵坐标和显示所需的最低缩放倍数，连线用两个节点的数组下标表示。Xcode 构建时用 `scripts/build-book-map-index.py` 核对全库作品编号并打包星图和搜索索引。App 优先使用线上星图。线上 `data/catalog.json` 的校验值和星图作品编号集合都匹配时复用内置书目，否则下载新书目。若旧服务器只提供部分星图且书目校验值匹配，App 使用内置全图。

App 通过 LanRead 服务的 `/discover/api/v1/` 搜索和浏览完整书库。列表接口 `books` 支持 `q`、`ready`、`offset` 和 `limit`，默认每页 60 本。`books/{作品编号}` 返回这本书的简介、讨论和相关书目。浏览数据和网络封面仅保存在内存。只有选择概览或章节阅读时，App 才通过 `guides/{SHA-256}` 获取导读，校验后存入书库。读者可以从书库离线打开已保存的导读，继续阅读和做笔记。为 App 提供接口需运行 Python 服务。若另用域名托管独立站，在 Xcode 的 `LANREAD_DISCOVERY_SITE_URL` 构建设置中填入该站的 HTTPS 根地址。站点域名也用于 RSS 和站点地图，重建时通过 `build_catalog.py --base-url` 指定。书页的「在 LanRead 中阅读」使用已注册的 `lanread://recommendation/` 链接，可携带语言和当前章节。未安装 App 的读者可以直接在网页读完。

## 永久免费、无广告的导读

[免费导读清单](../server/app/static/discover/locales/policies/free-guides.json)按作品编号记录 29 本书的来源和许可。网站和 iOS 共用这份清单。全书导读、核心观点、全部章节和离线阅读均免费，不需要登录、订阅、购买去广告权益或观看广告。后续增加付费或广告入口时，须继续按作品编号豁免这些导读，不受内容更新或缓存版本影响。

导读末段保留五语说明、署名、来源标题、原文和许可链接。发布器会用 `free_guide_footer(work_id, language)` 核对末段。修订时请保留这一段，如来源变更请先更新清单并核实许可。

2026 年 12 月 24 日更新了 50 本书的五语全书导读，其中包含上述 29 本。新版采用英文维基百科的作品条目或专题资料，固定版本见[逐本来源记录](reading-notes/guide-remediation-queue.csv)的 `whole_book_source` 字段。改编部分使用 [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.zh-hans)，保留署名、修改说明与相同方式共享条件。此许可仅适用于相应改编内容，不涵盖原书、第三方封面或讨论摘录。

iOS 1.1.0（98）的安装包内仍有 29 本书的旧版来源提示。当前下载的导读正文注明新来源，书目编号和免费规则保持不变。后续构建请核对应用内的来源提示与新旧离线版本是否对应。

网站更新时需一并发布 `locales/policies/`、阅读器、服务工作线程、导读清单及对应内容。iOS 通过项目内的 `locales` 资源目录打包清单。在投放广告的旧版 App 上，单独更新导读文件无法关闭客户端广告。

## 制作一本书的导读

1. 在独立站找到书，在网址的 `book=` 后复制作品编号。例如《计算机程序的构造和解释》是 `OL3267304W`。
2. 确定要解读的版本，阅读完整书稿，并按章准备 EPUB 或 JSON。另从网络查找与作品、版本对应且可以使用的现成全书导读；核对内容和使用条件。找不到对应语言时，可忠实翻译现有导读。可做必要的小幅措辞和事实修正，并按使用条件标明来源及修改。
3. 启动兼容 OpenAI Chat Completions 协议的本地服务。把命令中的模型名和版本替换为实际值。默认端点为 `http://127.0.0.1:11434/v1`，也可通过 `--endpoint` 指定局域网模型。如果模型服务启用了鉴权，使用环境变量 `LANREAD_LOCAL_MODEL_KEY`。

```sh
python3 recommendations/scripts/guide.py generate \
  --work OL3267304W --language zh-Hans \
  --edition 'MIT Press 第二版，Scheme 版' \
  --source /path/to/full-book.epub \
  --overview /path/to/sourced-overview.json \
  --model YOUR_LOCAL_MODEL \
  --output build/guides/OL3267304W.zh-Hans.json
```

`--source` 也支持含 `{"chapters":[{"title":"章名","text":"本章正文"}]}` 的 JSON。`--overview` 是现成导读的 JSON，包含 `summary`、`keyPoints`（字符串数组）、`sourceURL` 和 `attribution`；署名及许可信息放在导读末尾。它必须来自已核实、可使用的网络来源，不由生成器编写。长章节会分段处理，生成后仍需对照原书审校，避免遗漏重要细节。

选择来源时，应核对是否允许翻译，并遵守署名、许可及相同方式共享等条件；未经允许改编的来源不能直接用于译文。对外部内容做小幅修改不会自动转移原作者的权利。

将书源的下载或在线阅读链接、作品与版本、阅读状态及已知授权情况记录在 `recommendations/book-source-links.csv`。链接不可用或版本、授权未确认时如实标记。书稿读完并核验后删除临时文件，保留链接和阅读记录。

使用 `reading-notes/assemble-current-books.py` 组装新导读或更换全书导读时，还需在对应草稿目录的 `overview-sources.json` 中按语言记录 `sourceURL` 和 `attribution`，并将链接及署名放在该语言的导读末尾。只修订已入库书目的章节、且全书导读与当前版本完全相同时，可以沿用现有内容；这不表示该旧导读已完成来源替换。

输出包含现成全书导读、核心观点及各章概览、关键词、关键词解读和思考题。章节内容应直接讲述本章，不要求读者跳转章节或页面。模型直接连接选定的本地端点。发布器只接受导读字段，发送至 AWS 的内容限于这份导读。

每节的 `keywords` 保留原来的短词和顺序，供目录和旧客户端使用。新稿在同一节的 `keywordExplanations` 中为每个词单独写一两句，键名与词逐字相同。先说清这个词在本节指什么，再选一个能看见的动作、例子或后果。例如《思考，快与慢》里，先给球贴上十美分的价签，再算球棒该卖多少钱，读者就知道“认知反思”在查哪一步。同一个词换了章节，解释也应跟着语境走。生成时缺少解读会报错，旧版文件缺少该字段时仍可按原样阅读。

章节写作和翻译复审使用 `ste80-humanizer`：先核对人物、事实、条件和不确定性，再检查生硬套话及句子结构。小说要交代本单元的重要事件和结果；非虚构内容要解释观点、例子和必要的因果关系。

## 季度推荐与年度推荐

首页默认展示近 90 天的季度推荐，年度推荐统计近 365 天。旧的周榜链接会打开季度推荐。榜首封面、书名和人数取自同一份榜单。有导读时可以直接打开导读，其他书可查看图书详情。全库参与，每个 HN 账号对同一作品仅计一次。按人数降序排列，同票时最近一次推荐较新的在前，时间也相同则按作品编号排序。最多展示 120 本，不随机补位。

服务通过 HN Search 按时间段读取评论，用英文推荐措辞、作品链接、书名及作者匹配候选，再从 Hacker News 官方接口复核原文、账号和时间。自动判断可能漏掉简称、含蓄或其他语言的推荐，也可能误解反讽。两个榜单分别按时间窗口去重，不改写历史累计数据、讨论摘录或导读。下文的 2026 年 12 月 7 日书单记录沿用旧规则。

运行 `app.main:app` 或独立的 `app.discovery:site` 时，服务每 5 分钟检查一次，距上次数据截止满 1 小时后增量更新，重查前 2 小时并复核近 7 天的已有推荐。每日 UTC 跨日后首次更新重扫 7 天。截止时间预留 2 分钟给索引。更新失败保留上次完整结果，页面标明截止时间。默认写入 `server/app/static/discover/data/`。生产服务可用进程环境变量 `ISLA_WEEKLY_DIR` 指向单独的可写目录，首次更新前展示随包快照。服务需能访问 `hn.algolia.com` 和 `hacker-news.firebaseio.com`。

在 server 目录运行 `python -m app.weekly` 可执行一次到期检查。只读或离线环境可设置进程环境变量 `ISLA_WEEKLY_UPDATES=false`。纯静态托管展示随包发布的 `data/rankings.json`，需由外部定时调用上述命令更新。部署时保留较新的线上 `ranking-history.json`、`rankings.json` 和兼容旧客户端的 `weekly.json`。历史文件保留近 365 天的候选评论，包括未进入前 120 名的作品。

首次构建使用与 `data/discussions/source.json` 中 `manualRefresh.baselineSHA256` 匹配的 Hacker Books 历史记录、仓库内已复核的 HN 增量和最近一周的官方评论。运行 `python recommendations/scripts/build_period_rankings.py build/recommendation-corpus/manual-20261211/mentions.csv.gz` 可在仓库根目录重建初始快照。该命令需要 httpx 和网络访问，会覆盖本地榜单历史。旧记录沿用当时的推荐判定，部分评论仅提供原帖链接。

## 发布与更新

确认章名、顺序和文本后，发布到仓库内的独立站。

```sh
python3 recommendations/scripts/guide.py publish build/guides/OL3267304W.zh-Hans.json
```

也可以从本地发布到已安装这份项目的 SSH 主机。将项目路径替换为实际部署根目录。

```sh
python3 recommendations/scripts/guide.py publish build/guides/OL3267304W.zh-Hans.json \
  --ssh lanread-prod --remote-project /absolute/path/to/deployed-project
```

发布器核对书号、语言和章节，先写入按 SHA-256 命名的内容文件，再原子更新 `data/guides.json`。不同语言可以独立发布，同一本书修订后沿用已有书架条目。重新打开网页，或在 App 的「推荐」中下拉刷新，即可读到新导读。已缓存的旧版在刷新失败时仍可阅读。

部署后请保留 `data/guides.json` 和整个 `data/guides/` 目录。刷新书目只需要替换书目、统计及讨论分片。更新站点代码时，先备份在线发布清单和导读目录，再把现有发布内容带入新版本。单本导读可以用同一个发布命令恢复到此前保存的 JSON。

## 数据来源和重建

- 2026-12-11 使用 Hacker Books 原站 11 月 16 日的逐条数据作为底本，按作品、HN 原帖编号去重，再对同一本书的提及者、推荐者和批评者分别按账号去重。原站有 18 条缺少 Open Library 作品编号的书目，未计入本站总数。历史作品仍可通过原链接访问。[Hacker Books 数据说明](https://hackerbooks.org/about) · [逐条提及记录](https://hackerbooks.org/data/mentions.csv.gz)
- 本次从 HN Search 按时间窗口读取 11 月 16 日起的 265,375 条索引评论，通过 Hacker News 官方 API 逐条核对候选内容，并复核标题歧义及作者立场。补入既有作品的 487 次提及，来自 422 条原帖，涉及 372 本书。缺少可辨认书名或作品编号的讨论可能漏收。检查时间、底本校验值写在 `data/discussions/source.json`。[本次逐条补录清单](snapshots/hn-2026-12-11.jsonl)
- 中文书名、别名、值得读指数、推荐率降幅和已有阅读路线沿用 11 月 2 日中文快照。上升系数和常青书、浪潮书来自 11 月 16 日原站快照。作品提及和推荐人数、逐年记录、年度读者榜、话题热度和书目共现使用本次合并的数据。[Hacker Books 中文版](https://hackerbooks.qiaomu.ai/)
- 评论摘录使用 Open Index 的 Hacker News 月档及实时更新。增量部分按 HN 编号去重，仅补入月档之后的新记录。每条摘录保留原作者、日期和 HN 评论链接，按作品链接或书名上下文自动匹配。原始月档和近期补录分别记录出处。[Hacker News 数据集与 ODC-By 许可](https://huggingface.co/datasets/open-index/hacker-news/tree/c54ced5973b95d80cd934b8921f44ec8d87c3cd1)
- 两本起步导读均为按指定版本编写的阅读笔记。章节顺序分别依据福斯特的三个部分和 SICP 第二版的五章。[福斯特原文章节](https://standardebooks.org/ebooks/e-m-forster/short-fiction/text/the-machine-stops) · [SICP 第二版目录](https://mitp-content-server.mit.edu/books/content/sectbyfn/books_pres_0/6515/sicp.zip/full-text/book/book-Z-H-4.html)
- 补录封面时，把作品编号、书名、作者或 ISBN 与书目来源交叉核对。列表和详情使用同一封面数据。[HackerBooks](https://hackerbooks.org/) · [Open Library 封面资料](https://openlibrary.org/dev/docs/api/covers) · [《精通 Emacs》](https://www.masteringemacs.org/book) · [《显微镜下的 Ruby》](https://patshaughnessy.net/2013/6/4/coming-this-fall-ruby-under-a-microscope-updated-and-in-print) · [《500 Lines or Less》](https://aosabook.org/en/index.html)

以下命令可重建旧的中文版和归档基线。请在独立副本中运行；直接覆盖已合并的数据会丢失后续手动补录。下次更新先核对原站底本和上次补录清单，再人工确定截止时间。更新快照时选一个新的源缓存目录。月档提取在本地进行，校验每个 Parquet 文件的大小和 SHA-256，处理后保留月度检查点并回收原文件。中断后使用原缓存目录继续。

```sh
python3 recommendations/scripts/build_catalog.py --cache build/hackerbooks-snapshot
uv run --with httpx python recommendations/scripts/build_book_context.py --cache build/hackerbooks-details
uv run recommendations/scripts/cache_covers.py
uv run --with pyarrow --with pyahocorasick python recommendations/scripts/index_discussions.py \
  --cache build/hn-months
```

导读发布后即可从 App 获取，更新书单或导读只需更新服务器上的文件。[AWS 部署与容量实测](AWS-sizing.md)
