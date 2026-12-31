# LanRead - iOS向け AI EPUB リーダー

[![Platform](https://img.shields.io/badge/platform-iOS%20%7C%20iPadOS-lightgrey.svg)](https://developer.apple.com/ios/)
[![Swift](https://img.shields.io/badge/Swift-5.9+-orange.svg)](https://swift.org)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

LanRead は SwiftUI ベースの EPUB リーディングアプリです。AI による理解支援と、ローカル優先のデータ管理を重視しています。

**プラットフォーム：** iOS / iPadOS（このリポジトリ） · [Android ソース](https://github.com/leoguolabs/LanRead-Android) · [App Store](https://apps.apple.com/us/app/lanread/id6759909721)

## README 言語

- English: [README.md](README.md)
- [简体中文](README_CN.md)
- [繁體中文](README_TW.md)
- 日本語: [README_JA.md](README_JA.md)
- 한국어: [README_KO.md](README_KO.md)
- Español: [README_ES.md](README_ES.md)
- Deutsch: [README_DE.md](README_DE.md)
- Français: [README_FR.md](README_FR.md)

## 現在の状態（実装準拠）

- 対応プラットフォーム: iOS/iPadOS 16.0+
- Xcode プロジェクトの Marketing Version: `1.0.5`
- インポート対応形式: `EPUB`（Files アプリ経由）
- アプリ内 UI 言語: 英語、簡体字中国語、繁体字中国語、日本語、韓国語、ヒンディー語
- スクリプトのデフォルトシミュレータ（引数なし）: `iPhone 15 Pro`

## 実装済み機能

### 読書とライブラリ
- EPUB インポート（SHA-256 による重複検出）
- ライブラリ検索、お気に入り、読書ステータス絞り込み
- 書籍詳細（メタデータ、ファイル情報、進捗）
- ハイライトの複数選択マージと画像カード共有
- リーダー機能:
  - 目次
  - タップ/スワイプでページ送り
  - 章ごとのページ状態管理
  - テーマ/文字組み設定
  - しおり追加・削除、しおり一覧
  - ハイライトとノート
  - ハイライト位置へのジャンプ

### AI 機能
- 読み始め時の AI サマリー（Core Data キャッシュ）
- ストリーミング風サマリー表示
- 選択テキスト/ハイライトへの AI 操作:
  - 翻訳
  - 解説
  - 質問
- AI 出力をノートへ挿入
- スキミングモード:
  - 章単位 AI 要約
  - 構造ポイント、重要文、キーワード、確認質問
  - スキミングから本文の該当位置へ遷移

### ジャーナル
- 「コラム」では分野別にニュースレターやブログを探せます。気になる連載をフォローしたり、記事を保存して配信元で読んだりできます。
- 「ギャラリー」ではメトロポリタン美術館の公開作品をオフラインで鑑賞できます。検索、フォロー、保存は端末内で完結します。

### 進捗、通知、Live Activity
- 「マイページ」で今日の目標を確認し、「読書統計」で週・月・年ごとの読書時間を確認できます。
- 読書時間と目標達成率
- 毎日の読書リマインダー通知
- 当日読書進捗の Live Activity 更新（iOS 16.1+）

### 同期とデータ管理
- Notion OAuth 連携
- Notion ライブラリ初期化（親ページ選択・DB作成）
- ハイライト/ノート変更のキュー同期（リトライ/バックオフ）
- 読書データのエクスポート/インポート（JSON、書籍ファイル除く）
- キャッシュ使用量表示とキャッシュ削除
- ローカルデータ全削除（Core Data + EPUB ファイル + AI キャッシュ）

### セキュリティ/運用
- 同意の前に現在の AI 提供元を表示します。インストールを検証した後、一時的な認証情報を取得します。 (`GET /v1/ai/provider`, `POST /v2/ios/ai`)
- 検索は端末内で実行します。利用統計の送信は初期状態ではオフです。
- 更新ポリシー取得（`/v1/app/update-policy`）
- 任意のメトリクス送信（`POST /v2/ios/metrics`, `POST /v1/metrics`）

### 広告（任意設定）
- Google Mobile Ads 統合
- サマリー画面/リーダー内シートのバナー枠
- 非パーソナライズ広告のバナーとインタースティシャルは、アプリ内の同意と地域別の確認が必要です。
- リリース版は空の ID とテスト ID を除外します。デバッグ版では Google のテスト広告を使用します。

## 技術スタック

### iOS アプリ
- SwiftUI + Core Data
- Swift 5.9+
- ActivityKit（Live Activity）
- UserNotifications
- GoogleMobileAds SDK

### バックエンド（`server/`）
- FastAPI（Python 3.11+）
- HTTPS + [StoreKit AppTransaction](https://developer.apple.com/documentation/storekit/apptransaction)
- AI Key 配布、Notion OAuth finalize、メトリクス、更新ポリシー API

## プロジェクト構成

```text
.
├── Isla Reader/                       # iOS アプリ本体
│   ├── Views/
│   ├── Models/
│   ├── Utils/
│   ├── Assets.xcassets/
│   ├── *.lproj/                       # en/zh-Hans/zh-Hant/ja/ko/hi
│   └── Isla_Reader.xcdatamodeld/
├── Isla ReaderTests/                  # 単体テスト（Swift Testing）
├── Isla ReaderUITests/                # UI テスト（XCTest）
├── scripts/                           # 開発/ビルド/テストスクリプト
├── server/                            # 任意の安全バックエンド
├── README.md
└── README_CN.md
```

## クイックスタート

### 前提条件
- Xcode 15+
- iOS Simulator（推奨: `iPhone 16`。デバイス指定を省略した場合は `iPhone 15 Pro` が既定）
- macOS Command Line Tools
- バックエンド利用時: Python 3.11+

### 1) クローンして開く

```bash
git clone https://github.com/leoguolabs/LanRead.git
cd LanRead
open "Isla Reader.xcodeproj"
```

### 2) アプリの設定

基本設定はコミット済み:
- `Config/Base.xcconfig`

ローカル上書き（gitignore）:

```bash
cp Config/AISecrets.xcconfig.example Config/AISecrets.xcconfig
```

- HTTPS を使い、長期キーや共有シークレットはサーバーだけに保存します。 `SECURE_SERVER_BASE_URL`, `SECURE_SERVER_REQUIRE_TLS = YES`
- インストールの検証には TestFlight または App Store を使用します。通常のシミュレータでは本番の AI を利用できません。
- AdMob · `ADMOB_BANNER_AD_UNIT_ID`, `ADMOB_INTERSTITIAL_AD_UNIT_ID`
- Notion · `NOTION_CLIENT_ID`, `NOTION_REDIRECT_URI`
- 欧州向けの同意画面を確認する場合は、シミュレータの Debug 版に次の起動引数を指定します。 `-LanReadConsentTestEEA`

### 3) ビルドと実行

```bash
./scripts/dev.sh "iPhone 16"
```

## 開発コマンド

```bash
# build
./scripts/build.sh debug
./scripts/build.sh release
./scripts/build.sh clean

# run + logs
./scripts/run.sh "iPhone 16"

# one-step dev
./scripts/dev.sh "iPhone 16"

# keep simulator app data
./scripts/dev_preserve_data.sh "iPhone 16"

# tests
xcodebuild test -project "Isla Reader.xcodeproj" -scheme "LanRead" -destination 'platform=iOS Simulator,name=iPhone 16'

# checks
./scripts/test-localization.sh
./scripts/test-epub-parser.sh
./scripts/test-scripts.sh

# app-review preflight
./scripts/preflight-app-review.sh
./scripts/preflight-app-review.sh --full
```

## 任意バックエンドの起動（最小）

```bash
cd server
python -m venv .venv
source .venv/bin/activate
pip install -e .
cp .env.example .env
uvicorn app.main:app --host 0.0.0.0 --port 8443 --no-access-log --ssl-keyfile certs/server.key --ssl-certfile certs/server.crt
```

詳細は [server/README.md](server/README.md) を参照してください。

## プライバシー

- 読書データは基本的に端末ローカル保存（Core Data + EPUB ファイル）。
- AI / Notion 同期にはネットワークが必要。
- ローカル読書機能にアカウントは不要。
- 「マイページ > データ管理」でデータをエクスポート、インポート、リセットできます。

## 関連ドキュメント

- 要件: [Isla Reader/docs/requirements.md](Isla%20Reader/docs/requirements.md)
- 読書 UX: [Isla Reader/docs/reading_interaction_design.md](Isla%20Reader/docs/reading_interaction_design.md)
- Prompt 戦略: [Isla Reader/docs/prompt_strategy.md](Isla%20Reader/docs/prompt_strategy.md)
- Notion OAuth 設定: [Isla Reader/docs/NOTION_OAUTH_SETUP.md](Isla%20Reader/docs/NOTION_OAUTH_SETUP.md)
- スクリプトガイド: [scripts/README.md](scripts/README.md)

## ライセンス

MIT。詳細は [LICENSE](LICENSE)。
