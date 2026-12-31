# LanRead - AI-Powered EPUB Reader for iOS

[![Platform](https://img.shields.io/badge/platform-iOS%20%7C%20iPadOS-lightgrey.svg)](https://developer.apple.com/ios/)
[![Swift](https://img.shields.io/badge/Swift-5.9+-orange.svg)](https://swift.org)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

LanRead is an EPUB reader for iPhone and iPad, built with SwiftUI. Import books, highlight and annotate passages, track reading progress, and use AI summaries, translation, and explanations to explore what you read. Reading data is stored locally; AI features and optional Notion sync use the network.

**Platforms:** iOS and iPadOS (this repository) · [Android source](https://github.com/leoguolabs/LanRead-Android) · [App Store](https://apps.apple.com/us/app/lanread/id6759909721) · [Website](https://isla-reader.top)

## README Languages

- English: [README.md](README.md)
- [简体中文](README_CN.md)
- [繁體中文](README_TW.md)
- 日本語: [README_JA.md](README_JA.md)
- 한국어: [README_KO.md](README_KO.md)
- Español: [README_ES.md](README_ES.md)
- Deutsch: [README_DE.md](README_DE.md)
- Français: [README_FR.md](README_FR.md)

## Current Status (Code-Accurate)

- App target: iOS/iPadOS 16.0+
- Current marketing version in Xcode project: `1.0.5`
- Primary format support: `EPUB` import from Files app
- UI localizations in app bundle: English, Simplified Chinese, Traditional Chinese, Japanese, Korean, Hindi
- Script default simulator (when no argument is passed): `iPhone 15 Pro`

## What Is Implemented

### Reading and Library
- EPUB import (with duplicate detection by SHA-256 checksum)
- Search titles, authors, highlights, notes, annotations, and saved guides in the library. Choose **Search book text too** to include chapters from imported EPUBs.
- Favorites and reading status filters (`Want to Read`, `Reading`, `Paused`, `Finished`) apply to all search results.
- Book details panel (metadata, file info, progress)
- Highlight multi-select merge and share-image card export
- Reader with:
  - table of contents
  - tap/swipe page turning
  - per-chapter pagination state
  - reading theme/typography controls
  - a **Related highlights** shortcut in the footer when other books share keywords with the current page. Previewing another passage preserves your place.
  - bookmark add/delete and bookmark list
  - text highlights and notes
  - highlight jump-back navigation
  - offline read-aloud from the visible page or selected text, with sentence highlighting, voice and speed controls, background playback and lock-screen controls

### AI Features
- AI start-reading summary (cached to Core Data)
- Streaming-style summary rendering in UI
- Inline AI actions on selected text/highlights:
  - translate
  - explain
  - ask question
- AI output can be inserted into highlight notes
- Skimming mode:
  - chapter-by-chapter AI summaries
  - structure points, key sentences, keywords, guiding questions
  - jump from skimming directly into full reader location

### Journal

- Browse newsletters and blogs by topic, follow columns, save articles, and open the publisher's original page. Following a column never signs you up for email.
- Sort the catalog by disclosed subscriber counts or filter for articles on publishers' popular lists. [Selection criteria and source records](docs/journal-sources.md) distinguish subscribers, readers, and survey results.
- Explore [The Met's open-access works](docs/journal-gallery.md) offline in Gallery. Searches, follows, and bookmarks stay on the device.

### Progress, Reminder, and Live Activity
- Check today's reading goal in **Me**. Open **Progress** for weekly, monthly, and yearly stats.
- Review up to three highlights a day. **Revisit tomorrow** prioritizes a highlight the next day. **Got it** sets it aside for at least a week. Review history stays on the device.
- Reading time and goal achievement stats
- Daily reading reminder notifications
- Live Activity updates for daily reading progress (iOS 16.1+)

### Sync and Data Management
- Notion OAuth connection flow
- Notion library initialization (choose parent page, create database)
- Queue-based sync engine with retry/backoff for highlights/notes changes
- Data export/import for reading data (JSON, excluding book files)
- Cache usage inspection and cache cleanup
- Full local data reset (Core Data + imported book files + cached summaries)

### Security and Operations
- The app displays the provider returned by `GET /v2/ios/ai/provider`. After consent and Apple installation verification, it obtains a short-lived LanRead ticket from `POST /v2/ios/ai/ticket`. The app sends text only to LanRead.
- Set `ISLA_AI_PROVIDER_FILE` to a private JSON file outside the repository. The server reads it on each request. Change the model without renewing consent. A change of provider, endpoint or privacy disclosure requires fresh consent before forwarding. See [server setup](server/README.md).
- Older apps still need `ISLA_LEGACY_API_KEY`, `ISLA_LEGACY_API_ENDPOINT` and `ISLA_LEGACY_AI_MODEL` for DashScope temporary tokens.
- Search runs on the device. Usage statistics are off by default.
- App update prompt policy fetch (`/v1/app/update-policy`)
- Optional metrics reporting to backend (`POST /v2/ios/metrics`, `POST /v1/metrics`)

### Ads (Optional by Config)
- Google Mobile Ads integration
- Banner slots in summary/reader sheets
- Non-personalized banners and interstitials require a local opt-in and regional consent checks.
- Release builds skip missing or test ad units. Debug builds use Google demo units.

## Tech Stack

### iOS App
- SwiftUI + Core Data
- Swift 5.9+
- ActivityKit (Live Activity)
- UserNotifications
- GoogleMobileAds SDK

### Backend (`server/`)
- FastAPI (Python 3.11+)
- HTTPS + [StoreKit AppTransaction](https://developer.apple.com/documentation/storekit/apptransaction)
- Endpoints for AI key delivery, Notion OAuth finalize, metrics, and update policy

## Project Structure

```text
.
├── Isla Reader/                       # iOS app source
│   ├── Views/                         # SwiftUI screens
│   ├── Models/                        # Core Data entities/extensions
│   ├── Utils/                         # Services (AI, Notion, reminders, cache, etc.)
│   ├── Assets.xcassets/
│   ├── *.lproj/                       # app UI localizations (en/zh-Hans/zh-Hant/ja/ko/hi)
│   └── Isla_Reader.xcdatamodeld/
├── Isla ReaderTests/                  # unit tests (Swift Testing)
├── Isla ReaderUITests/                # UI smoke tests (XCTest)
├── scripts/                           # local dev/build/test scripts
├── server/                            # optional secure backend
├── README.md
└── README_CN.md
```

## Quick Start

### Requirements
- Xcode 15+
- iOS Simulator runtime (recommended device: `iPhone 16`; scripts default to `iPhone 15 Pro` when omitted)
- macOS with command line tools
- For offline speech, use an Apple silicon Mac with CMake 3.21+ and authorized read access to [NeuTTS Mini 1](https://huggingface.co/neuphonic/neutts-mini-1).
- Optional for backend: Python 3.11+

### 1) Clone and open

```bash
git clone https://github.com/leoguolabs/LanRead.git
cd LanRead
hf auth login
python3 scripts/prepare-neutts.py
open "Isla Reader.xcodeproj"
```

Accept the model terms on Hugging Face before the first build. If already signed in, skip `hf auth login`. The script checks the model files, builds the iOS and arm64 simulator runtime, and stages them in the gitignored `Vendor/NeuTTS` folder. Repeat after a version change or if the folder is missing. Xcode Cloud runs it in `ci_post_clone.sh` and needs a read-only `HF_TOKEN` secret with access to this model. Keep that token out of the app and its build settings.

In a book, tap the center and choose the headphones, or select text and choose **Speak**. The app includes 18 voices for Mandarin, English, French, German, Italian, Korean, Portuguese and Spanish. It uses available iOS voices for other languages, including Japanese and Hindi. Speech runs locally with NeuTTS usage reporting disabled. A manual page turn or leaving the reader ends playback.

### 2) Configure the app

Base config is already committed:
- `Config/Base.xcconfig`

Optional local override (gitignored):

```bash
cp Config/AISecrets.xcconfig.example Config/AISecrets.xcconfig
```

- Use HTTPS for the service. Keep permanent keys and shared secrets out of the app, including Xcode Cloud build settings. `SECURE_SERVER_BASE_URL`, `SECURE_SERVER_REQUIRE_TLS = YES`
- Use TestFlight or the App Store for signed installation checks. An ordinary simulator installation cannot request live AI access.
- AdMob · `ADMOB_BANNER_AD_UNIT_ID`, `ADMOB_INTERSTITIAL_AD_UNIT_ID`
- Notion · `NOTION_CLIENT_ID`, `NOTION_REDIRECT_URI`
- For regional consent testing, launch a Debug simulator build with `-LanReadConsentTestEEA`

### 3) Build and run

```bash
./scripts/dev.sh "iPhone 16"
```

## Development Commands

```bash
# build only
./scripts/build.sh debug
./scripts/build.sh release
./scripts/build.sh clean

# run built app on simulator + tail logs
./scripts/run.sh "iPhone 16"

# one-step build + run
./scripts/dev.sh "iPhone 16"

# preserve installed app data in simulator
./scripts/dev_preserve_data.sh "iPhone 16"

# unit + UI tests
xcodebuild test -project "Isla Reader.xcodeproj" -scheme "LanRead" -destination 'platform=iOS Simulator,name=iPhone 16'

# helper checks
./scripts/test-localization.sh
./scripts/test-epub-parser.sh
./scripts/test-scripts.sh

# app review preflight
./scripts/preflight-app-review.sh
./scripts/preflight-app-review.sh --full
```

## Optional Backend Quick Start

```bash
cd server
python -m venv .venv
source .venv/bin/activate
pip install -e .
cp .env.example .env
uvicorn app.main:app --host 0.0.0.0 --port 8443 --no-access-log --ssl-keyfile certs/server.key --ssl-certfile certs/server.crt
```

The server refreshes the [90-day and 365-day Hacker News rankings](recommendations/README.md#季度推荐与年度推荐) for the app and website automatically. Set `ISLA_WEEKLY_DIR` to a writable directory for runtime snapshots when the site files are read-only. Set the process environment variable `ISLA_WEEKLY_UPDATES=false` to disable the updater for offline or read-only installations.

See full server deployment/security details in [server/README.md](server/README.md).

## Privacy Notes

- Core reading data is stored locally on device (Core Data + local EPUB files).
- AI calls and Notion sync require network.
- Before any AI request is sent, LanRead asks for explicit consent and discloses the current third-party AI provider in-app.
- AI permission and provider details are always available in `Me > AI Data & Privacy`.
- No account is required for local reading features.
- Export, import, or reset your data in `Me > Data Management`.

## Feedback

Report bugs or request features in [GitHub Issues](https://github.com/leoguolabs/LanRead/issues). Include the device, OS version, steps to reproduce, and any relevant logs without private book content or credentials.

## Related Docs

- [Book discovery, local model generation, and guide publication](recommendations/README.md). The iOS and iPadOS recommendation tab uses the same quarterly and annual rankings, book map, and catalog as the discovery site. Set `LANREAD_DISCOVERY_SITE_URL` only when hosting it away from the default `/discover/` path. The optional `LANREAD_LOCAL_MODEL_KEY` authenticates the local guide generator.
- iOS docs: [Isla Reader/docs/requirements.md](Isla%20Reader/docs/requirements.md)
- Reading interaction design: [Isla Reader/docs/reading_interaction_design.md](Isla%20Reader/docs/reading_interaction_design.md)
- Prompt strategy: [Isla Reader/docs/prompt_strategy.md](Isla%20Reader/docs/prompt_strategy.md)
- Notion OAuth setup: [Isla Reader/docs/NOTION_OAUTH_SETUP.md](Isla%20Reader/docs/NOTION_OAUTH_SETUP.md)
- Scripts guide: [scripts/README.md](scripts/README.md)

## License

LanRead code is under [MIT](LICENSE). The bundled speech runtime and model have a separate [NeuTTS Open License 1.1](https://github.com/neuphonic/neutts/blob/dfd1c3c88297c190f69ca6b7f7b3431373a211fa/LICENSE) with a commercial revenue threshold. Review that license and the voice credits before distribution.
