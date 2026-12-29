from __future__ import annotations

from html import escape
import json
from typing import Dict, List, Optional, Tuple
from urllib.parse import urlencode

from .config import Settings

APP_STORE_BASE_URL = "https://apps.apple.com/us/app/lanread/id6759909721"
GITHUB_IOS_URL = "https://github.com/leoguolabs/LanRead"
GITHUB_ANDROID_URL = "https://github.com/leoguolabs/LanRead-Android"

LANGUAGES: Tuple[Tuple[str, str, str, str, str], ...] = (
    # (code, short_label, full_label, html_lang / hreflang, og_locale)
    ("en", "EN", "English", "en", "en_US"),
    ("zh", "简", "简体中文", "zh-Hans", "zh_CN"),
    ("zh-hant", "繁", "繁體中文", "zh-Hant", "zh_TW"),
    ("ja", "日", "日本語", "ja", "ja_JP"),
    ("ko", "한", "한국어", "ko", "ko_KR"),
    ("hi", "हि", "हिन्दी", "hi", "hi_IN"),
)

LANG_META: Dict[str, Dict[str, str]] = {
    code: {
        "code": code,
        "short": short,
        "full": full,
        "hreflang": hreflang,
        "og_locale": og_locale,
    }
    for code, short, full, hreflang, og_locale in LANGUAGES
}

DOCUMENT_CANONICAL_PATHS: Dict[str, str] = {
    "changelog": "/changelog.html",
    "support": "/support.html",
    "privacy": "/privacy",
    "terms": "/terms",
}

HOME_SEO: Dict[str, Dict[str, object]] = {
    "en": {
        "title": "LanRead — AI EPUB Reader for iPhone & iPad with Notion Sync",
        "description": "Free local-first EPUB reader for iPhone and iPad. Get AI book summaries, chapter skimming, inline translation, highlights, reading stats, and automatic Notion sync.",
        "faq_kicker": "Frequently asked questions",
        "faq_title": "Everything you want to know before <em>reading</em>.",
        "faqs": [
            {
                "q": "What makes LanRead different from Apple Books or Readwise Reader?",
                "a": "LanRead is built natively for iPhone and iPad around local-first EPUB reading: your books and notes stay on your device, while AI start-reading summaries, chapter skimming, inline translation, and automatic Notion sync are available with one tap.",
            },
            {
                "q": "Can I sync my EPUB highlights and notes to Notion?",
                "a": "Yes. Connect your Notion workspace once via OAuth and choose a parent page. LanRead initializes a Notion database and uses a resilient offline-capable queue to sync highlights and notes automatically.",
            },
            {
                "q": "Does LanRead upload my EPUB library to the cloud?",
                "a": "LanRead stores imported EPUB files locally. If you allow AI sharing, it can send book details, text and questions to the provider. Notion sync can copy book details, reading progress, highlights and notes to the workspace you connect.",
            },
            {
                "q": "Is LanRead free and which platforms are supported?",
                "a": "LanRead is free to download on the iOS App Store for iPhone and iPad (iOS/iPadOS 16.0+), with open-source repositories available for both iOS and Android.",
            },
        ],
    },
    "zh": {
        "title": "LanRead 澜悦 — 支持 AI 导读、划词翻译与 Notion 同步的 iOS EPUB 阅读器",
        "description": "专为 iPhone 与 iPad 打造的本地优先 EPUB 阅读器。支持开读 AI 摘要、章节略读模式、划词翻译与解释、高亮分享卡片、阅读统计及 Notion 自动同步。",
        "faq_kicker": "常见问题",
        "faq_title": "开始<em>阅读</em>前，你可能想了解的。",
        "faqs": [
            {
                "q": "LanRead（澜悦）和 Apple Books、Readwise Reader 有什么区别？",
                "a": "LanRead 专为 iPhone 与 iPad 原生打造，坚持本地优先：电子书与笔记保存在你的设备上，同时内置开读 AI 摘要、逐章略读模式、划词翻译/解释，以及一键同步到 Notion 数据库。",
            },
            {
                "q": "如何将 EPUB 高亮和读书笔记自动同步到 Notion？",
                "a": "在应用内通过 Notion OAuth 授权连接一次并选择父页面，LanRead 会自动创建阅读数据库，并通过支持离线重试的同步队列将你的高亮与批注持续同步到 Notion。",
            },
            {
                "q": "导入的 EPUB 书籍会上传到云端服务器吗？",
                "a": "导入的 EPUB 文件保存在本机。允许 AI 数据共享后，应用会按功能需要向服务商发送书籍信息、文本和问题。连接 Notion 后，书籍信息、阅读进度、高亮和笔记可同步到你选择的工作区。",
            },
            {
                "q": "LanRead 是免费的吗？支持哪些设备？",
                "a": "LanRead 可在 App Store 免费下载，支持 iPhone 与 iPad（iOS/iPadOS 16.0+），并在 GitHub 开源了 iOS 与 Android 版本代码。注：iOS / iPadOS 版暂未在中国大陆 App Store 上架。",
            },
        ],
    },
    "zh-hant": {
        "title": "LanRead 瀾閱 — 支援 AI 導讀、選取文字翻譯與 Notion 同步的 iOS EPUB 閱讀器",
        "description": "專為 iPhone 與 iPad 打造的本機優先 EPUB 閱讀器。支援AI 全書摘要、章節略讀模式、選取文字翻譯與解釋、畫線分享卡片、閱讀統計及 Notion 自動同步。",
        "faq_kicker": "常見問題",
        "faq_title": "開始<em>閱讀</em>前，你可能想了解的。",
        "faqs": [
            {
                "q": "LanRead（瀾閱）和 Apple Books、Readwise Reader 有什麼區別？",
                "a": "LanRead 專為 iPhone 與 iPad 原生打造，堅持本機優先：電子書與筆記儲存在你的裝置上，同時內建AI 全書摘要、逐章略讀模式、選取文字翻譯/解釋，以及一鍵同步至 Notion 資料庫。",
            },
            {
                "q": "如何將 EPUB 畫線和讀書筆記自動同步至 Notion？",
                "a": "在 App 內透過 Notion OAuth 授權連線一次並選擇上層頁面，LanRead 會自動建立閱讀資料庫，並透過支援離線重試的同步佇列將你的畫線與註解持續同步至 Notion。",
            },
            {
                "q": "匯入的 EPUB 書籍會上傳到雲端伺服器嗎？",
                "a": "匯入的 EPUB 檔案儲存在本機。允許 AI 資料共享後，App 會按功能需要向服務商傳送書籍資訊、文字和問題。連線 Notion 後，書籍資訊、閱讀進度、畫線和筆記可同步至你選擇的工作區。",
            },
            {
                "q": "LanRead 是免費的嗎？支援哪些裝置？",
                "a": "LanRead 可在 App Store 免費下載，支援 iPhone 與 iPad（iOS/iPadOS 16.0+），並在 GitHub 公開了 iOS 和 Android 版的原始碼。注：iOS / iPadOS 版暫未在中國大陸 App Store 上架。",
            },
        ],
    },
    "ja": {
        "title": "LanRead — AI 要約・翻訳・Notion 連携対応の iPhone・iPad 用 EPUB リーダー",
        "description": "iPhone・iPad 向けのローカル優先 EPUB リーダー。AI 読書ガイド、章ごとの流し読み、インライン翻訳・解説、読書統計、Notion へのハイライト自動同期に対応。",
        "faq_kicker": "よくある質問",
        "faq_title": "読み始める前に知っておきたい<em>ポイント</em>。",
        "faqs": [
            {
                "q": "Apple Books や Readwise Reader との違いは何ですか？",
                "a": "LanRead は iPhone・iPad ネイティブのローカル優先 EPUB リーダーです。蔵書を端末内に保ちながら、AI 読書ガイド、章別流し読み、選択テキストの翻訳・解説、Notion 自動同期をシームレスに使えます。",
            },
            {
                "q": "EPUB のハイライトやメモを Notion に同期できますか？",
                "a": "はい。Notion OAuth で一度連携して親ページを選ぶだけで専用データベースが作成され、オフライン耐性のあるキューでハイライトとメモが自動同期されます。",
            },
            {
                "q": "EPUB ファイルはクラウドにアップロードされますか？",
                "a": "取り込んだ EPUB ファイルは端末に保存されます。AI との共有を許可すると、書籍情報、本文、質問が提供元に送信されることがあります。Notion との連携により、書籍情報、進捗、ハイライト、メモを接続先のワークスペースに同期できます。",
            },
            {
                "q": "LanRead は無料ですか？対応デバイスは？",
                "a": "iPhone・iPad（iOS/iPadOS 16.0 以降）向けに App Store で無料配信されており、iOS 版と Android 版のソースコードも GitHub で公開されています。",
            },
        ],
    },
    "ko": {
        "title": "LanRead — AI 요약·번역·Notion 동기화를 지원하는 iPhone·iPad EPUB 리더",
        "description": "iPhone과 iPad를 위한 로컬 우선 EPUB 리더. AI 책 요약, 챕터 훑어보기 모드, 문장 선택 번역·설명, 독서 통계, Notion 하이라이트 자동 동기화를 무료로 사용하세요.",
        "faq_kicker": "자주 묻는 질문",
        "faq_title": "읽기 전에 궁금한 <em>모든 것</em>.",
        "faqs": [
            {
                "q": "Apple Books나 Readwise Reader와 어떤 점이 다른가요?",
                "a": "LanRead는 iPhone·iPad 네이티브 로컬 우선 EPUB 리더입니다. 서재를 기기에 안전하게 보관하면서도 AI 독서 가이드, 챕터 훑어보기, 인라인 번역·설명, Notion 자동 동기화를 한 번의 탭으로 사용할 수 있습니다.",
            },
            {
                "q": "EPUB 하이라이트와 노트를 Notion에 자동으로 동기화할 수 있나요?",
                "a": "네. Notion OAuth로 한 번 연결하고 상위 페이지를 선택하면 데이터베이스가 자동 생성되며, 오프라인 재시도를 지원하는 큐로 하이라이트와 메모가 계속 동기화됩니다.",
            },
            {
                "q": "내 EPUB 책 파일이 클라우드에 업로드되나요?",
                "a": "가져온 EPUB 파일은 기기에 보관됩니다. AI 공유를 허용하면 도서 정보, 본문, 질문이 제공업체로 전송될 수 있습니다. Notion을 연결하면 도서 정보, 독서 진행 상황, 하이라이트와 메모를 해당 워크스페이스에 동기화할 수 있습니다.",
            },
            {
                "q": "무료인가요? 어떤 기기를 지원하나요?",
                "a": "iPhone과 iPad(iOS/iPadOS 16.0 이상)용 App Store에서 무료로 다운로드할 수 있으며, iOS 및 Android 소스 코드도 GitHub에 공개되어 있습니다.",
            },
        ],
    },
    "hi": {
        "title": "LanRead — iPhone और iPad के लिए AI EPUB रीडर",
        "description": "iPhone और iPad पर EPUB पढ़ें। AI से किताब का सार, अध्यायों की झलक और अनुवाद पाएँ। हाइलाइट, पठन आँकड़े और Notion सिंक भी उपलब्ध हैं।",
        "faq_kicker": "अक्सर पूछे जाने वाले सवाल",
        "faq_title": "पढ़ना शुरू करने से पहले <em>आपके सवाल</em>।",
        "faqs": [
            {
                "q": "LanRead, Apple Books और Readwise Reader से कैसे अलग है?",
                "a": "LanRead iPhone और iPad के लिए बना EPUB रीडर है। किताबें और नोट आपके डिवाइस पर रहते हैं। पढ़ने से पहले AI सार लें, अध्याय पर नज़र डालें, चुने हुए अंश का अनुवाद करें या हाइलाइट Notion के साथ सिंक करें।",
            },
            {
                "q": "क्या मैं EPUB के हाइलाइट और नोट Notion से सिंक कर सकता हूँ?",
                "a": "हाँ। एक बार Notion खाते को OAuth से जोड़ें और एक मूल पेज चुनें। LanRead वहाँ डेटाबेस बनाता है और आपके हाइलाइट और नोट अपने आप सिंक करता है। ऑफ़लाइन किए गए बदलाव कनेक्शन लौटने पर सिंक होते हैं।",
            },
            {
                "q": "क्या LanRead मेरी EPUB लाइब्रेरी क्लाउड पर अपलोड करता है?",
                "a": "आयात की गई EPUB फ़ाइलें आपके डिवाइस पर रहती हैं। AI से साझा करने की अनुमति देने पर किताब की जानकारी, पाठ और प्रश्न सेवा प्रदाता को भेजे जा सकते हैं। Notion जोड़ने पर किताब की जानकारी, प्रगति, हाइलाइट और नोट चुने हुए वर्कस्पेस से सिंक हो सकते हैं।",
            },
            {
                "q": "क्या LanRead मुफ़्त है और किन डिवाइस पर चलता है?",
                "a": "LanRead को iPhone और iPad (iOS या iPadOS 16.0 और बाद के संस्करण) के लिए App Store से मुफ़्त डाउनलोड करें। iOS और Android दोनों के स्रोत कोड GitHub पर उपलब्ध हैं।",
            },
        ],
    },
}


def normalize_lang(lang: Optional[str]) -> str:
    if not lang:
        return "en"
    code = lang.strip().lower().replace("_", "-")
    if code in LANG_META:
        return code
    parts = code.split("-")
    if parts[0] == "zh":
        if "hans" in parts:
            return "zh"
        if "hant" in parts or any(region in parts for region in ("tw", "hk", "mo")):
            return "zh-hant"
        return "zh"
    if code.startswith("ja"):
        return "ja"
    if code.startswith("ko"):
        return "ko"
    if code.startswith(("hi-", "hi_")):
        return "hi"
    return "en"


def localized_path(page_key: str, lang: str) -> str:
    code = normalize_lang(lang)
    if page_key == "home":
        return "/" if code == "en" else f"/{code}/"
    if page_key.startswith("/"):
        return page_key if code == "en" else f"/{code}{page_key}"
    base_path = DOCUMENT_CANONICAL_PATHS[page_key]
    return base_path if code == "en" else f"/{code}{base_path}"


def canonical_url(base_url: str, page_key: str, lang: str) -> str:
    origin = base_url.rstrip("/")
    return f"{origin}{localized_path(page_key, lang)}"


def hreflang_links(base_url: str, page_key: str) -> List[Tuple[str, str]]:
    links = [
        (hreflang, canonical_url(base_url, page_key, code))
        for code, _, _, hreflang, _ in LANGUAGES
    ]
    links.append(("x-default", canonical_url(base_url, page_key, "en")))
    return links


def app_store_url(page_key: str, lang: str, provider_token: Optional[str] = None) -> str:
    params = {
        "ct": f"seo_{page_key}_{normalize_lang(lang)}",
        "mt": "8",
    }
    if provider_token:
        params["pt"] = provider_token
    return f"{APP_STORE_BASE_URL}?{urlencode(params)}"


def build_home_json_ld(base_url: str, lang: str, app_url: str) -> str:
    code = normalize_lang(lang)
    seo = HOME_SEO[code]
    origin = base_url.rstrip("/")
    page_url = canonical_url(origin, "home", code)
    in_lang = LANG_META[code]["hreflang"]

    software = {
        "@context": "https://schema.org",
        "@type": "SoftwareApplication",
        "name": "LanRead",
        "alternateName": "澜悦",
        "operatingSystem": "iOS 16.0+, iPadOS 16.0+",
        "applicationCategory": "BooksApplication",
        "softwareVersion": "1.0.5",
        "inLanguage": [hreflang for _, _, _, hreflang, _ in LANGUAGES],
        "url": page_url,
        "downloadUrl": app_url,
        "image": f"{origin}/assets/og-card.png",
        "description": seo["description"],
        "offers": {
            "@type": "Offer",
            "price": "0",
            "priceCurrency": "USD",
        },
        "featureList": [
            "Local-first EPUB import and library management",
            "AI start-reading book summaries",
            "Chapter-by-chapter AI skimming mode",
            "Inline AI translation, explanation, and Q&A",
            "Automatic Notion database highlight and note sync",
            "Reading progress analytics and iOS Lock Screen Live Activity",
        ],
    }

    organization = {
        "@context": "https://schema.org",
        "@type": "Organization",
        "name": "LanRead",
        "url": origin,
        "logo": f"{origin}/assets/lanread-icon.png",
        "sameAs": [
            APP_STORE_BASE_URL,
            GITHUB_IOS_URL,
            GITHUB_ANDROID_URL,
        ],
    }

    website = {
        "@context": "https://schema.org",
        "@type": "WebSite",
        "name": "LanRead",
        "url": origin,
        "inLanguage": in_lang,
    }

    faq_page = {
        "@context": "https://schema.org",
        "@type": "FAQPage",
        "inLanguage": in_lang,
        "mainEntity": [
            {
                "@type": "Question",
                "name": item["q"],
                "acceptedAnswer": {
                    "@type": "Answer",
                    "text": item["a"],
                },
            }
            for item in seo["faqs"]
        ],
    }

    return json.dumps([software, organization, website, faq_page], ensure_ascii=False)


def build_document_json_ld(base_url: str, page_key: str, lang: str, title: str, description: str) -> str:
    code = normalize_lang(lang)
    origin = base_url.rstrip("/")
    page_url = canonical_url(origin, page_key, code)
    home_url = canonical_url(origin, "home", code)
    in_lang = LANG_META[code]["hreflang"]

    web_page = {
        "@context": "https://schema.org",
        "@type": "WebPage",
        "name": title,
        "description": description,
        "url": page_url,
        "inLanguage": in_lang,
        "isPartOf": {
            "@type": "WebSite",
            "name": "LanRead",
            "url": origin,
        },
    }

    breadcrumb = {
        "@context": "https://schema.org",
        "@type": "BreadcrumbList",
        "itemListElement": [
            {
                "@type": "ListItem",
                "position": 1,
                "name": "LanRead",
                "item": home_url,
            },
            {
                "@type": "ListItem",
                "position": 2,
                "name": title,
                "item": page_url,
            },
        ],
    }

    return json.dumps([web_page, breadcrumb], ensure_ascii=False)


def build_seo_article_json_ld(
    base_url: str,
    path_key: str,
    lang: str,
    title: str,
    description: str,
    faqs: Optional[List[dict]] = None,
    is_web_tool: bool = False,
) -> str:
    code = normalize_lang(lang)
    origin = base_url.rstrip("/")
    page_url = canonical_url(origin, path_key, code)
    home_url = canonical_url(origin, "home", code)
    in_lang = LANG_META[code]["hreflang"]

    items: List[dict] = []
    if is_web_tool:
        items.append(
            {
                "@context": "https://schema.org",
                "@type": "WebApplication",
                "name": title,
                "description": description,
                "url": page_url,
                "inLanguage": in_lang,
                "applicationCategory": "UtilitiesApplication",
                "operatingSystem": "Any (Browser)",
                "browserRequirements": "Requires a modern web browser",
                "offers": {
                    "@type": "Offer",
                    "price": "0",
                    "priceCurrency": "USD",
                },
            }
        )
    else:
        items.append(
            {
                "@context": "https://schema.org",
                "@type": "WebPage",
                "name": title,
                "description": description,
                "url": page_url,
                "inLanguage": in_lang,
                "isPartOf": {"@type": "WebSite", "name": "LanRead", "url": origin},
            }
        )

    items.append(
        {
            "@context": "https://schema.org",
            "@type": "BreadcrumbList",
            "itemListElement": [
                {"@type": "ListItem", "position": 1, "name": "LanRead", "item": home_url},
                {"@type": "ListItem", "position": 2, "name": title, "item": page_url},
            ],
        }
    )

    if faqs:
        items.append(
            {
                "@context": "https://schema.org",
                "@type": "FAQPage",
                "inLanguage": in_lang,
                "mainEntity": [
                    {
                        "@type": "Question",
                        "name": faq["q"],
                        "acceptedAnswer": {"@type": "Answer", "text": faq["a"]},
                    }
                    for faq in faqs
                ],
            }
        )

    return json.dumps(items, ensure_ascii=False)


def build_analytics_head_tags(settings: Settings, host: str = "") -> str:
    tags: List[str] = []
    if settings.google_site_verification:
        tags.append(
            f'<meta name="google-site-verification" content="{escape(settings.google_site_verification, quote=True)}" />'
        )
    a7s_site_key = (settings.a7s_site_key or "").strip()
    if a7s_site_key and settings.a7s_origin(host):
        tags.append(
            "<script>window.a7s=window.a7s||function(){(a7s.q=a7s.q||[]).push(arguments)}</script>"
        )
        attrs: List[str] = ["defer"]
        if settings.a7s_cookieless:
            attrs.append("data-cookieless")
        attrs.append(f'data-site="{escape(a7s_site_key, quote=True)}"')
        privacy_mode = (settings.a7s_url_privacy or "").strip().lower()
        if privacy_mode in {"standard", "strict"}:
            attrs.append(f'data-url-privacy="{privacy_mode}"')
        if settings.a7s_outbound_links:
            attrs.append("data-outbound-links")
        if settings.a7s_scroll_depth:
            attrs.append("data-scroll-depth")
        data_api = (settings.a7s_data_api or "").strip()
        if data_api:
            attrs.append(f'data-api="{escape(data_api, quote=True)}"')
        attrs.append('referrerpolicy="no-referrer"')
        script_url = (settings.a7s_script_url or "https://a7s.ai/js/a7s-privacy.js").strip()
        attrs.append(f'src="{escape(script_url, quote=True)}"')
        tags.append(f"<script {' '.join(attrs)}></script>")
    if settings.plausible_domain:
        tags.append(
            f'<script defer data-domain="{settings.plausible_domain}" src="{settings.plausible_script_url}"></script>'
        )
    if settings.umami_website_id and settings.umami_script_url:
        tags.append(
            f'<script defer src="{settings.umami_script_url}" data-website-id="{settings.umami_website_id}"></script>'
        )
    if settings.ga4_measurement_id:
        mid = settings.ga4_measurement_id
        tags.append(
            f'<script async src="https://www.googletagmanager.com/gtag/js?id={mid}"></script>'
            f"<script>window.dataLayer=window.dataLayer||[];function gtag(){{dataLayer.push(arguments);}}"
            f"gtag('js',new Date());gtag('config','{mid}',{{anonymize_ip:true}});</script>"
        )
    return "\n  ".join(tags)
