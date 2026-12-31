# LanRead - iOS용 AI EPUB 리더

[![Platform](https://img.shields.io/badge/platform-iOS%20%7C%20iPadOS-lightgrey.svg)](https://developer.apple.com/ios/)
[![Swift](https://img.shields.io/badge/Swift-5.9+-orange.svg)](https://swift.org)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

LanRead는 SwiftUI 기반의 EPUB 리딩 앱으로, AI 기반 이해 보조와 로컬 우선 데이터 저장 방식을 중심으로 설계되었습니다.

**플랫폼:** iOS 및 iPadOS (이 저장소) · [Android 소스](https://github.com/leoguolabs/LanRead-Android) · [App Store](https://apps.apple.com/us/app/lanread/id6759909721)

## README 언어

- English: [README.md](README.md)
- [简体中文](README_CN.md)
- [繁體中文](README_TW.md)
- 日本語: [README_JA.md](README_JA.md)
- 한국어: [README_KO.md](README_KO.md)
- Español: [README_ES.md](README_ES.md)
- Deutsch: [README_DE.md](README_DE.md)
- Français: [README_FR.md](README_FR.md)

## 현재 상태 (코드 기준)

- 대상 플랫폼: iOS/iPadOS 16.0+
- Xcode 프로젝트 Marketing Version: `1.0.5`
- 가져오기 지원 포맷: Files 앱을 통한 `EPUB`
- 앱 UI 현지화: 영어, 중국어(간체), 중국어(번체), 일본어, 한국어, 힌디어
- 스크립트 기본 시뮬레이터(인자 생략 시): `iPhone 15 Pro`

## 구현된 기능

### 읽기/라이브러리
- EPUB 가져오기 (SHA-256 체크섬 기반 중복 감지)
- 라이브러리 검색, 즐겨찾기, 읽기 상태 필터
- 책 상세 패널(메타데이터, 파일 정보, 진행률)
- 하이라이트 다중 선택 병합 및 이미지 카드 공유
- 리더 기능:
  - 목차
  - 탭/스와이프 페이지 넘김
  - 챕터별 페이지 상태 유지
  - 테마/타이포그래피 설정
  - 북마크 추가/삭제 및 목록
  - 하이라이트와 노트
  - 하이라이트 원문 위치로 점프

### AI 기능
- 시작 읽기 AI 요약 (Core Data 캐시)
- 스트리밍 스타일 요약 표시
- 선택 텍스트/하이라이트 대상 AI 동작:
  - 번역
  - 설명
  - 질문
- AI 결과를 노트에 삽입
- 스키밍 모드:
  - 챕터 단위 AI 요약
  - 구조 포인트, 핵심 문장, 키워드, 점검 질문
  - 스키밍에서 본문 해당 위치로 바로 이동

### 저널
- ‘칼럼’에서 주제별로 뉴스레터와 블로그를 찾고, 관심 있는 칼럼을 팔로우하거나 글을 저장하고 원문을 열어 볼 수 있습니다.
- ‘갤러리’에서는 메트로폴리탄 미술관의 공개 소장품을 오프라인으로 감상할 수 있습니다. 검색, 팔로우, 저장은 기기에서 처리합니다.

### 진행률/알림/Live Activity
- 마이에서 오늘의 목표를 확인하고 읽기 통계에서 주간, 월간, 연간 독서 시간을 확인할 수 있습니다.
- 읽기 시간 및 목표 달성률 통계
- 일일 읽기 리마인더 알림
- 당일 읽기 진행 Live Activity 업데이트 (iOS 16.1+)

### 동기화/데이터 관리
- Notion OAuth 연결 플로우
- Notion 라이브러리 초기화(상위 페이지 선택, DB 생성)
- 하이라이트/노트 변경 큐 동기화(재시도/백오프)
- 읽기 데이터 내보내기/가져오기(JSON, 책 파일 제외)
- 캐시 사용량 조회 및 캐시 정리
- 로컬 데이터 전체 초기화(Core Data + EPUB 파일 + 요약 캐시)

### 보안/운영
- 동의 전에 AI 제공업체를 표시합니다. 설치를 검증한 후 임시 인증 정보를 발급합니다. (`GET /v1/ai/provider`, `POST /v2/ios/ai`)
- 검색은 기기 안에서 처리하며 사용 통계는 기본적으로 꺼져 있습니다.
- 업데이트 정책 조회 (`/v1/app/update-policy`)
- 선택형 메트릭 전송 (`POST /v2/ios/metrics`, `POST /v1/metrics`)

### 광고 (옵션)
- Google Mobile Ads 통합
- 요약/리더 시트의 배너 슬롯
- 비개인 맞춤 배너 및 전면 광고는 앱 내 동의와 지역별 확인이 필요합니다.
- 릴리스 빌드는 비어 있거나 테스트용인 ID를 무시합니다. 디버그 빌드는 Google 테스트 광고를 사용합니다.

## 기술 스택

### iOS 앱
- SwiftUI + Core Data
- Swift 5.9+
- ActivityKit (Live Activity)
- UserNotifications
- GoogleMobileAds SDK

### 백엔드 (`server/`)
- FastAPI (Python 3.11+)
- HTTPS + [StoreKit AppTransaction](https://developer.apple.com/documentation/storekit/apptransaction)
- AI 키 전달, Notion OAuth finalize, 메트릭, 업데이트 정책 API

## 프로젝트 구조

```text
.
├── Isla Reader/                       # iOS 앱 소스
│   ├── Views/
│   ├── Models/
│   ├── Utils/
│   ├── Assets.xcassets/
│   ├── *.lproj/                       # en/zh-Hans/zh-Hant/ja/ko/hi
│   └── Isla_Reader.xcdatamodeld/
├── Isla ReaderTests/                  # 단위 테스트 (Swift Testing)
├── Isla ReaderUITests/                # UI 테스트 (XCTest)
├── scripts/                           # 개발/빌드/테스트 스크립트
├── server/                            # 선택형 보안 백엔드
├── README.md
└── README_CN.md
```

## 빠른 시작

### 요구 사항
- Xcode 15+
- iOS Simulator 런타임 (권장: `iPhone 16`; 기기 인자를 생략하면 기본값은 `iPhone 15 Pro`)
- macOS 커맨드라인 도구
- 백엔드 사용 시: Python 3.11+

### 1) 클론 및 열기

```bash
git clone https://github.com/leoguolabs/LanRead.git
cd LanRead
open "Isla Reader.xcodeproj"
```

### 2) 앱 설정

기본 설정은 이미 커밋됨:
- `Config/Base.xcconfig`

로컬 오버라이드( gitignore ):

```bash
cp Config/AISecrets.xcconfig.example Config/AISecrets.xcconfig
```

- HTTPS를 사용하고 장기 키와 공유 비밀은 서버에만 보관합니다. `SECURE_SERVER_BASE_URL`, `SECURE_SERVER_REQUIRE_TLS = YES`
- 설치 검증에는 TestFlight 또는 App Store를 사용합니다. 일반 시뮬레이터에서는 실제 AI에 접근할 수 없습니다.
- AdMob · `ADMOB_BANNER_AD_UNIT_ID`, `ADMOB_INTERSTITIAL_AD_UNIT_ID`
- Notion · `NOTION_CLIENT_ID`, `NOTION_REDIRECT_URI`
- 유럽 동의 화면을 테스트할 때는 시뮬레이터의 Debug 빌드에 다음 실행 인수를 추가합니다. `-LanReadConsentTestEEA`

### 3) 빌드 및 실행

```bash
./scripts/dev.sh "iPhone 16"
```

## 개발 명령어

```bash
# build
./scripts/build.sh debug
./scripts/build.sh release
./scripts/build.sh clean

# run + logs
./scripts/run.sh "iPhone 16"

# one-step dev
./scripts/dev.sh "iPhone 16"

# 시뮬레이터 앱 데이터 유지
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

## 선택형 백엔드 최소 실행

```bash
cd server
python -m venv .venv
source .venv/bin/activate
pip install -e .
cp .env.example .env
uvicorn app.main:app --host 0.0.0.0 --port 8443 --no-access-log --ssl-keyfile certs/server.key --ssl-certfile certs/server.crt
```

자세한 내용은 [server/README.md](server/README.md) 참고.

## 개인정보

- 핵심 읽기 데이터는 기본적으로 기기 로컬에 저장됩니다(Core Data + EPUB 파일).
- AI/Notion 동기화에는 네트워크가 필요합니다.
- 로컬 읽기 기능은 계정이 필요 없습니다.
- 마이 > 데이터 관리에서 데이터를 내보내거나 가져오거나 초기화할 수 있습니다.

## 관련 문서

- 요구사항: [Isla Reader/docs/requirements.md](Isla%20Reader/docs/requirements.md)
- 읽기 상호작용 설계: [Isla Reader/docs/reading_interaction_design.md](Isla%20Reader/docs/reading_interaction_design.md)
- 프롬프트 전략: [Isla Reader/docs/prompt_strategy.md](Isla%20Reader/docs/prompt_strategy.md)
- Notion OAuth 설정: [Isla Reader/docs/NOTION_OAUTH_SETUP.md](Isla%20Reader/docs/NOTION_OAUTH_SETUP.md)
- 스크립트 가이드: [scripts/README.md](scripts/README.md)

## 라이선스

MIT. 자세한 내용은 [LICENSE](LICENSE).
