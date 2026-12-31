# LanRead - 面向 iOS 的 AI EPUB 阅读器

[![Platform](https://img.shields.io/badge/platform-iOS%20%7C%20iPadOS-lightgrey.svg)](https://developer.apple.com/ios/)
[![Swift](https://img.shields.io/badge/Swift-5.9+-orange.svg)](https://swift.org)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

LanRead 是一款基于 SwiftUI 的阅读应用，聚焦 EPUB 阅读、AI 辅助理解与本地优先的数据体验。

**平台：** iOS 和 iPadOS（本仓库） · [Android 源码](https://github.com/leoguolabs/LanRead-Android) · [App Store](https://apps.apple.com/us/app/lanread/id6759909721) · [官网](https://isla-reader.top)

## README 语言版本

- English: [README.md](README.md)
- [简体中文](README_CN.md)
- [繁體中文](README_TW.md)
- 日本語: [README_JA.md](README_JA.md)
- 한국어: [README_KO.md](README_KO.md)
- Español: [README_ES.md](README_ES.md)
- Deutsch: [README_DE.md](README_DE.md)
- Français: [README_FR.md](README_FR.md)

## 当前状态（与代码实现一致）

- App 目标平台：iOS/iPadOS 16.0+
- Xcode 工程当前 Marketing Version：`1.0.5`
- 主要导入格式：通过“文件”App 导入 `EPUB`
- App 内置 UI 语言：英文、简体中文、繁体中文、日文、韩文、印地语
- 脚本默认模拟器（不传参数时）：`iPhone 15 Pro`

## 已实现功能

### 阅读与书库
- EPUB 导入（基于 SHA-256 校验和的重复导入检测）
- 在书架搜索书名、作者、划线、笔记、批注和缓存导读，点「也搜索书籍正文」可查找已导入 EPUB 的章节
- 收藏和阅读状态筛选（想读/在读/暂停/已读）也适用于跨书搜索
- 书籍详情面板（元数据、文件信息、阅读进度）
- 高亮支持多选合并与分享图片卡片导出
- 阅读器能力：
  - 目录导航
  - 点按/滑动翻页
  - 分章节分页状态
  - 阅读主题与排版设置
  - 当前页与其他书的划线有共同关键词时，点页脚的「相关划线」查看上下文，关闭后仍留在当前页
  - 书签增删与书签列表
  - 文本高亮与笔记
  - 从高亮列表跳转回原文位置
  - 从当前页或选段离线朗读，逐句高亮，支持切换音色、调节语速、后台播放与锁屏控制

### AI 功能
- AI 开始阅读导读摘要（缓存到 Core Data）
- 摘要流式风格显示
- 对选中文本/高亮执行 AI 动作：
  - 翻译
  - 解释
  - 提问
- AI 结果可直接插入高亮笔记
- 略读模式：
  - 按章节生成 AI 略读摘要
  - 结构要点、关键句、关键词、思考问题
  - 从略读章节一键进入全文阅读对应位置

### 精选

- 在「专栏」按领域浏览邮件通讯和博客，关注喜欢的专栏、收藏文章或前往原站阅读。关注专栏不会订阅邮件。
- 可以按公开订阅量排序，也可以只看入选原站热门榜的文章。[专栏来源与选文依据](docs/journal-sources.md)列出了订阅量、读者人数和问卷结果的区别。
- 在「图库」离线浏览[大都会艺术博物馆开放馆藏](docs/journal-gallery.md)。搜索、关注和收藏都保留在本机。

### 进度、提醒与 Live Activity
- 在「我的」查看今天的阅读目标，点按「阅读统计」查看本周、本月或今年的阅读情况
- 每日回顾最多三条划线，点「明天再看」会在次日优先安排，点「记住了」后至少隔七天再出现。回顾记录保存在本机
- 阅读时长与目标完成率统计
- 每日阅读提醒通知
- Live Activity 实时更新当天阅读进度（iOS 16.1+）

### 同步与数据管理
- Notion OAuth 连接流程
- Notion 书库初始化（选择父页面并创建数据库）
- 高亮/笔记变更的队列化同步（含重试与退避）
- 阅读数据导出/导入（JSON，不包含书籍文件）
- 缓存空间统计与缓存清理
- 本地数据一键清除（Core Data + 已导入书籍文件 + 摘要缓存）

### 安全与运维能力
- AI 在征求同意前显示当前服务商。安装来源验证通过后，服务端只提供临时凭据。 (`GET /v1/ai/provider`, `POST /v2/ios/ai`)
- 搜索在设备内完成，使用统计默认关闭。
- 版本更新策略拉取（`/v1/app/update-policy`）
- 可选指标上报（`POST /v2/ios/metrics`, `POST /v1/metrics`）

### 广告（可选配置）
- 集成 Google Mobile Ads
- 摘要页/阅读器弹层中的 Banner 广告位
- 非个性化横幅和插屏需用户同意，并通过地区隐私检查。
- 正式版会跳过空白或测试广告位。调试版使用 Google 官方测试广告位。

## 技术栈

### iOS 客户端
- SwiftUI + Core Data
- Swift 5.9+
- ActivityKit（Live Activity）
- UserNotifications
- GoogleMobileAds SDK

### 后端（`server/`）
- FastAPI（Python 3.11+）
- HTTPS + [StoreKit AppTransaction](https://developer.apple.com/documentation/storekit/apptransaction)
- 提供 AI Key 下发、Notion OAuth finalize、指标上报、更新策略等接口

## 项目结构

```text
.
├── Isla Reader/                       # iOS 应用源码
│   ├── Views/                         # SwiftUI 页面
│   ├── Models/                        # Core Data 实体/扩展
│   ├── Utils/                         # AI、Notion、提醒、缓存等服务
│   ├── Assets.xcassets/
│   ├── *.lproj/                       # 应用内多语言（en/zh-Hans/zh-Hant/ja/ko/hi）
│   └── Isla_Reader.xcdatamodeld/
├── Isla ReaderTests/                  # 单元测试（Swift Testing）
├── Isla ReaderUITests/                # UI 冒烟测试（XCTest）
├── scripts/                           # 本地开发/构建/测试脚本
├── server/                            # 可选安全后端
├── README.md
└── README_CN.md
```

## 快速开始

### 环境要求
- Xcode 15+
- iOS 模拟器运行时（推荐设备：`iPhone 16`；不传设备参数时脚本默认 `iPhone 15 Pro`）
- macOS 命令行工具
- 构建离线朗读需要 Apple 芯片的 Mac、CMake 3.21+ 和 [NeuTTS Mini 1](https://huggingface.co/neuphonic/neutts-mini-1) 的读取权限。
- 后端可选：Python 3.11+

### 1）克隆并打开工程

```bash
git clone https://github.com/leoguolabs/LanRead.git
cd LanRead
hf auth login
python3 scripts/prepare-neutts.py
open "Isla Reader.xcodeproj"
```

首次构建前，在 Hugging Face 模型页同意许可。已登录的本机可以跳过 `hf auth login`。准备脚本会校验模型文件、构建真机与 arm64 模拟器引擎，再将资源放到 Git 忽略的 `Vendor/NeuTTS`。更新模型版本或资源目录缺失时重新运行即可。Xcode Cloud 的 `ci_post_clone.sh` 会自动执行此脚本，需要配置有模型读取权限的只读密钥 `HF_TOKEN`。不要将令牌写进 App 或 Xcode 构建设置。

在阅读页轻点屏幕中央，点击耳机即可从当前页开始。长按选中文字后点「朗读选段」，读到选段末尾自动停止。普通话、英语、法语、德语、意大利语、韩语、葡萄牙语和西班牙语共内置 18 个音色。日语、印地语等其他语言使用设备上可用的 iOS 语音。朗读在本机完成，已关闭 NeuTTS 使用统计。手动翻页或退出阅读器会结束朗读。

### 2）配置应用

默认基础配置已提交：
- `Config/Base.xcconfig`

可选本地覆盖（已 gitignore）：

```bash
cp Config/AISecrets.xcconfig.example Config/AISecrets.xcconfig
```

- 服务地址必须使用 HTTPS。长期密钥和共享凭据仅存放在服务端，App 和 Xcode Cloud 均无需配置。 `SECURE_SERVER_BASE_URL`, `SECURE_SERVER_REQUIRE_TLS = YES`
- 通过 TestFlight 或 App Store 验证正式安装凭证。普通模拟器安装不能获取真实 AI 访问凭证。
- AdMob · `ADMOB_BANNER_AD_UNIT_ID`, `ADMOB_INTERSTITIAL_AD_UNIT_ID`
- Notion · `NOTION_CLIENT_ID`, `NOTION_REDIRECT_URI`
- 要测试欧洲地区同意弹窗，给模拟器的 Debug 构建添加启动参数 `-LanReadConsentTestEEA`

### 3）构建并运行

```bash
./scripts/dev.sh "iPhone 16"
```

## 开发命令

```bash
# 仅构建
./scripts/build.sh debug
./scripts/build.sh release
./scripts/build.sh clean

# 在模拟器运行已构建 app + 实时日志
./scripts/run.sh "iPhone 16"

# 一键构建 + 运行
./scripts/dev.sh "iPhone 16"

# 保留模拟器已安装应用数据
./scripts/dev_preserve_data.sh "iPhone 16"

# 单元 + UI 测试
xcodebuild test -project "Isla Reader.xcodeproj" -scheme "LanRead" -destination 'platform=iOS Simulator,name=iPhone 16'

# 辅助检查
./scripts/test-localization.sh
./scripts/test-epub-parser.sh
./scripts/test-scripts.sh

# 提审前预检
./scripts/preflight-app-review.sh
./scripts/preflight-app-review.sh --full
```

## 可选后端快速启动

```bash
cd server
python -m venv .venv
source .venv/bin/activate
pip install -e .
cp .env.example .env
uvicorn app.main:app --host 0.0.0.0 --port 8443 --no-access-log --ssl-keyfile certs/server.key --ssl-certfile certs/server.crt
```

完整部署与安全说明见：[server/README.md](server/README.md)

## 隐私说明

- 核心阅读数据默认保存在本地设备（Core Data + 本地 EPUB 文件）。
- AI 与 Notion 同步功能需要网络。
- 在发送任何 AI 请求前，LanRead 会先获取你的明确授权，并在应用内展示当前第三方 AI 提供方。
- 你可随时在 `我的 > AI 数据与隐私` 查看或修改 AI 数据权限，了解服务提供方。
- 本地阅读核心能力不需要账号。
- 在 `我的 > 数据管理` 中可以导出、导入或重置数据。

## 相关文档

- iOS 需求文档：[Isla Reader/docs/requirements.md](Isla%20Reader/docs/requirements.md)
- 阅读交互设计：[Isla Reader/docs/reading_interaction_design.md](Isla%20Reader/docs/reading_interaction_design.md)
- Prompt 策略：[Isla Reader/docs/prompt_strategy.md](Isla%20Reader/docs/prompt_strategy.md)
- Notion OAuth 配置：[Isla Reader/docs/NOTION_OAUTH_SETUP.md](Isla%20Reader/docs/NOTION_OAUTH_SETUP.md)
- 脚本说明：[scripts/README.md](scripts/README.md)

## 许可证

LanRead 代码遵循 [MIT 许可](LICENSE)。内置的朗读引擎和模型单独遵循 [NeuTTS Open License 1.1](https://github.com/neuphonic/neutts/blob/dfd1c3c88297c190f69ca6b7f7b3431373a211fa/LICENSE)，包含商业使用年收入限制。发布前请核对该许可及音色来源声明。
