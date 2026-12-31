# LanRead 瀾閱 · 在 iPhone 和 iPad 上讀 EPUB

[English](README.md) · [简体中文](README_CN.md) · **繁體中文** · [日本語](README_JA.md) · [한국어](README_KO.md) · [Español](README_ES.md) · [Deutsch](README_DE.md) · [Français](README_FR.md)

從「檔案」App 選一本 EPUB，就能加入自己的書架。你可以直接翻開第一章，也可以先看全書導讀，挑幾個有興趣的章節細讀。閱讀時畫下的句子和筆記會留在裝置上。

[官方網站](https://lanread.top/) · [App Store](https://apps.apple.com/us/app/lanread/id6759909721) · [多語入門書](Isla%20Reader/SampleBooks/LanRead_Getting_Started_Multilingual.epub)

## 使用繁體中文

在「我的」裡開啟「語言」，選擇「繁體中文」。選擇「依照系統設定」時，瀾閱會依照系統偏好的語言顯示。臺灣、香港和澳門的繁體中文目前共用一套介面，採用臺灣常用詞彙。

- **閱讀外文書**　長按選取一段文字，點「翻譯」、「解釋」或「提問」。想讓譯文使用另一種語言，可以在「我的」裡調整「翻譯目標語言」。
- **找書**　書單支援以簡體、繁體或原文書名搜尋。例如，輸入「原子習慣」、「掌控习惯」或「Atomic Habits」都能找到同一本書。
- **切換導讀語言**　在書籍詳情選擇導讀版本。網站的介面和導讀可以各自選擇語言。切換介面語言會保留原書內容、讀者討論和你寫的筆記。
- **試讀**　開啟內附的入門書，在目錄中選擇「繁體中文」，跟著書中的步驟試試畫線、註解和分享。

## 閱讀與整理

| 想做的事 | 在瀾閱裡可以這樣做 |
|---|---|
| 找回上次讀到的地方 | 在書架搜尋書名或作者，開啟書籍後透過目錄、書籤或畫線回到原文。 |
| 調整書頁 | 選擇閱讀主題、字型和大小，調整行距和頁面邊距。點一下或滑動即可翻頁。 |
| 快速了解章節 | 在略讀模式中查看章節重點、關鍵句和閱讀提問，點選想細讀的章節。 |
| 整理摘錄 | 合併多段畫線，把 AI 回答加入註解，或將摘錄做成圖片分享。 |
| 閱讀專欄 | 在「精選」依主題找電子報和部落格，追蹤喜歡的專欄、收藏文章，點選標題即可到原站閱讀。 |
| 欣賞藝術作品 | 在「精選」的「圖庫」離線瀏覽大都會藝術博物館的開放館藏。 |
| 追蹤閱讀習慣 | 在「我的」設定每日目標和提醒，點選「閱讀統計」按週、月或年查看閱讀時間。iOS 16.1 以上可在鎖定畫面查看即時動態。 |
| 同步到 Notion | 授權後選擇上層頁面，瀾閱會建立書庫和筆記資料庫。離線時的變更會等到恢復連線後再同步。 |
| 備份閱讀資料 | 在「我的 > 資料管理」匯出或匯入 JSON。備份檔包含閱讀紀錄，EPUB 原始檔請另外保留。 |

## 資料與隱私權

閱讀已匯入的 EPUB 不必註冊帳號，也可以離線使用。查詢書單、下載封面和導讀、檢查更新、使用線上 AI 和同步 Notion 時需要網路連線。

啟用 AI 前，瀾閱會先顯示服務商資訊並徵求同意。依照你選擇的功能，瀾閱可能會將書名、作者、章節標題、摘錄、選取的文字和問題傳給服務商。你可以在「我的 > AI 資料與隱私權」中查看或變更授權。

使用統計預設關閉。App 提供廣告與地區隱私權選項。清除本機資料會移除裝置上的書籍、閱讀紀錄、設定和待同步的變更。已同步至 Notion 的內容仍會保留在 Notion。

## 開發環境

此專案使用 SwiftUI、Core Data、ActivityKit 和 UserNotifications。App 支援 iOS 和 iPadOS 16.0 以上。請在 macOS 使用可開啟此專案的 Xcode，並選擇 `LanRead` 方案。若要在模擬器執行，請先安裝對應的 iOS 執行環境。

```bash
git clone https://github.com/leoguolabs/LanRead.git
cd LanRead
open "Isla Reader.xcodeproj"
```

共用設定放在 `Config/Base.xcconfig`。若要覆寫本機設定，請在尚未建立設定檔時執行下列指令。

```bash
cp -n Config/AISecrets.xcconfig.example Config/AISecrets.xcconfig
```

- 伺服器位址由 `SECURE_SERVER_BASE_URL` 指定。使用 HTTPS，保留 `SECURE_SERVER_REQUIRE_TLS = YES`。長期金鑰留在伺服器端。
- 一般的模擬器安裝無法取得正式 AI 存取憑證。正式安裝驗證需使用 TestFlight 或 App Store 版本。
- Notion 使用 `NOTION_CLIENT_ID` 和 `NOTION_REDIRECT_URI`。詳細步驟請見 [Notion 授權設定](Isla%20Reader/docs/NOTION_OAUTH_SETUP.md)。
- AdMob 使用 `ADMOB_BANNER_AD_UNIT_ID` 和 `ADMOB_INTERSTITIAL_AD_UNIT_ID`。除錯版本使用測試廣告單元。

### 建置與檢查

```bash
# 只建置 App
./scripts/build.sh debug

# 在已安裝的模擬器上建置並執行
./scripts/dev.sh "iPhone 16"

# 檢查語言資源與 EPUB 解析
./scripts/test-localization.sh
./scripts/test-epub-parser.sh

# 執行單元測試和介面測試
xcodebuild test -project "Isla Reader.xcodeproj" -scheme LanRead \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

### 網站與導讀

`server/` 使用 FastAPI 和 Python 3.11 以上版本。部署與本機設定請見[伺服器說明](server/README.md)。啟動服務後，可在 `/zh-hant/` 查看繁體中文首頁，在 `/discover/?ui=zh-Hant` 瀏覽繁體書單。網址中的 `lang=zh-Hant` 指定導讀語言。

書目和導讀使用 `zh-Hant` 識別繁體中文。建立書目及繁體初稿時使用 OpenCC 和分主題的用詞表。製作導讀時，請對照原書核對書名、版次、章節順序和關鍵字釋義。詳見[書單與導讀製作說明](recommendations/README.md)。

```bash
uv run --with OpenCC==1.4.2 python recommendations/tests/test_traditional_chinese.py
node --test recommendations/tests/*.mjs
```

[閱讀互動設計](Isla%20Reader/docs/reading_interaction_design.md) · [AI 提示詞設計](Isla%20Reader/docs/prompt_strategy.md) · [開發指令](scripts/README.md) · [MIT 授權條款](LICENSE)
