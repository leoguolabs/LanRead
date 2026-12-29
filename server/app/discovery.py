"""The independently mountable LanRead Booklists site."""
from __future__ import annotations

from collections import Counter
from datetime import date
from functools import lru_cache
from html import escape
from itertools import islice
import json
import math
import re
from threading import Lock
from time import monotonic
from typing import Any, Dict, List, Optional, Tuple
from urllib.parse import quote, urlencode

from starlette.applications import Starlette
from starlette.middleware import Middleware
from starlette.middleware.gzip import GZipMiddleware
from starlette.requests import Request
from starlette.responses import FileResponse, HTMLResponse, Response
from starlette.routing import Mount, Route
from starlette.staticfiles import StaticFiles

from .weekly import OUTPUT as WEEKLY_OUTPUT
from .weekly_schedule import weekly_lifespan
from .discovery_api import ROOT, catalog, dataset, detail_shard, routes as native_routes

DEFAULT_LANGUAGE = "zh-Hans"
OFFICIAL_ORIGIN = "https://lanread.top"
OFFICIAL_HOSTS = {"isla-reader.top", "www.isla-reader.top", "lanread.top", "www.lanread.top"}
PUBLIC_HTML_CACHE = "public, max-age=3600, stale-while-revalidate=86400"
SITEMAP_CACHE = "public, max-age=3600"
TIER1_BOOK_SITEMAP_LIMIT = 2000

COPY_TEXT = re.compile(r'(<([a-z][a-z0-9]*)\b[^<>]*\bdata-copy="([\w.-]+)"[^<>]*>)[^<]*(</\2>)')
COPY_TAG = re.compile(r'<[a-z][a-z0-9]*\b[^<>]*\bdata-copy-(?:aria-label|title|content)="[^"]+"[^<>]*>')
OFFICIAL_LINK = re.compile(r'href="[^"]*" data-lanread-path="(/[^"]*)"')
VIEW_LINK = re.compile(r'href="\?view=([a-z]+)" data-view="\1"')
LOADING = re.compile(r'<p role="status" class="loading" data-copy="loading">[^<]*</p>')
META_DESCRIPTION = re.compile(r'<meta name="description"[^>]*>')
DIGEST = re.compile(r"[0-9a-f]{64}")

OG_LOCALES: Dict[str, str] = {
    "en": "en_US",
    "zh-Hans": "zh_CN",
    "zh-Hant": "zh_TW",
    "ja": "ja_JP",
    "ko": "ko_KR",
    "hi": "hi_IN",
}

SEO_COPY: Dict[str, Dict[str, str]] = {
    "en": {
        "guide_title_suffix": "Summary, Chapter Guide & Hacker News Reviews",
        "book_title_suffix": "Hacker News Reviews & Stats",
        "discussions_heading": "Hacker News Comment Excerpts",
        "related_heading": "Readers Also Mentioned",
        "keypoints_heading": "Key Points",
        "guides_heading": "Reading Guides",
        "topics_heading": "Browse by Topic",
        "cta_heading": "Read this book in LanRead",
        "cta_body": "Read this guide and your EPUBs offline on iPhone and iPad. Translate passages inline and sync highlights to Notion.",
        "cta_app": "Download LanRead on the App Store",
        "faq_q1": "What does Hacker News say about {title}?",
        "faq_a1": "On Hacker News, {readers:,} readers mentioned {title} by {authors} {mentions:,} times, and {recommendations:,} recommended it.",
        "faq_q2": "Is there a reading guide for {title}?",
        "faq_a2_yes": "Yes. You can read the book summary and {chapters}-chapter guide for {title} here or offline in the LanRead iOS app.",
        "faq_a2_no": "This page shows Hacker News comments, book details, and related titles for {title}. You can also import your own EPUB into LanRead to generate a guide.",
        "faq_q3": "What books are mentioned alongside {title}?",
        "faq_a3": "Readers who mention {title} often bring up {related}.",
        "desc_guide": "{title} by {authors}: book guide, {chapters} chapter overviews, and {recommendations:,} Hacker News recommendations. {snippet}",
        "desc_book": "{title} by {authors}: recommended by {recommendations:,} Hacker News readers ({mentions:,} mentions). {snippet}",
        "desc_topic": "{topic} books recommended on Hacker News. Browse {count:,} titles with reader comments and guides.",
        "desc_author": "{count} books by {author} discussed on Hacker News, with reader comments and guides.",
        "desc_view": "{heading} · {count:,} books from {mentions:,} Hacker News discussions, with rankings, reader comments, and guides in 6 languages.",
        "all_books_intro": "Compiled from {mentions:,} Hacker News discussions covering {count:,} books, with {guides} reading guides in 6 languages.",
    },
    "zh-Hans": {
        "guide_title_suffix": "全书导读、章节概览与 HN 书评",
        "book_title_suffix": "HN 书评与推荐数据",
        "discussions_heading": "Hacker News 读者评论摘录",
        "related_heading": "常被一起提到的书",
        "keypoints_heading": "阅读要点",
        "guides_heading": "已有导读的书",
        "topics_heading": "按话题找书",
        "cta_heading": "用 LanRead 读这本书",
        "cta_body": "在 iPhone 和 iPad 上用 LanRead 离线看这份导读和 EPUB 原书，支持划词翻译和同步笔记到 Notion。",
        "cta_app": "去 App Store 下载 LanRead",
        "faq_q1": "Hacker News 读者怎么评价《{title}》？",
        "faq_a1": "在 Hacker News 讨论里，{authors}的《{title}》一共被提到 {mentions:,} 次，来自 {readers:,} 位读者，其中 {recommendations:,} 人推荐读这本书。",
        "faq_q2": "《{title}》有导读和章节概览吗？",
        "faq_a2_yes": "有。澜阅书单提供《{title}》的全书导读和 {chapters} 章概览，可以直接在网页看，也能在 LanRead App 里离线阅读。",
        "faq_a2_no": "这一页整理了《{title}》的社区评论摘录、版本信息和相关书目。如果你有这本书的 EPUB，也可以导入 LanRead App 生成导读和章节概览。",
        "faq_q3": "和《{title}》常被一起提到的书有哪些？",
        "faq_a3": "聊到《{title}》的读者，常会一起提到：{related}。",
        "desc_guide": "《{title}》（{authors}）全书导读与 {chapters} 章概览，有 {recommendations:,} 位 Hacker News 读者推荐。{snippet}",
        "desc_book": "《{title}》（{authors}）有 {recommendations:,} 位 Hacker News 读者推荐，共被提到 {mentions:,} 次。{snippet}",
        "desc_topic": "Hacker News 读者讨论的「{topic}」书单，收录 {count:,} 本书，附读者评论摘录与导读。",
        "desc_author": "{author} 在 Hacker News 被提到的 {count} 本书，可查看推荐人数、评论摘录和导读。",
        "desc_view": "{heading} · 收录 {count:,} 本书、{mentions:,} 次 Hacker News 讨论，按推荐人数、话题和口碑挑书。",
        "all_books_intro": "整理自 {mentions:,} 次 Hacker News 讨论，共收录 {count:,} 本书，其中 {guides} 本已有导读。",
    },
    "zh-Hant": {
        "guide_title_suffix": "全書導讀、章節概覽與 HN 書評",
        "book_title_suffix": "HN 書評與推薦資料",
        "discussions_heading": "Hacker News 讀者評論摘錄",
        "related_heading": "常被一起提到的書",
        "keypoints_heading": "閱讀要點",
        "guides_heading": "已有導讀的書",
        "topics_heading": "按主題找書",
        "cta_heading": "用 LanRead 讀這本書",
        "cta_body": "在 iPhone 和 iPad 上用 LanRead 離線看這份導讀和 EPUB 原書，支援選取文字翻譯和同步筆記到 Notion。",
        "cta_app": "去 App Store 下載 LanRead",
        "faq_q1": "Hacker News 讀者怎麼評價《{title}》？",
        "faq_a1": "在 Hacker News 討論裡，{authors}的《{title}》一共被提到 {mentions:,} 次，來自 {readers:,} 位讀者，其中 {recommendations:,} 人推薦讀這本書。",
        "faq_q2": "《{title}》有導讀和章節概覽嗎？",
        "faq_a2_yes": "有。瀾閱書單提供《{title}》的全書導讀和 {chapters} 章概覽，可以直接在網頁看，也能在 LanRead App 裡離線閱讀。",
        "faq_a2_no": "這一頁整理了《{title}》的社群評論摘錄、版本資訊和相關書目。如果你有這本書的 EPUB，也可以匯入 LanRead App 產生導讀和章節概覽。",
        "faq_q3": "和《{title}》常被一起提到的書有哪些？",
        "faq_a3": "聊到《{title}》的讀者，常會一起提到：{related}。",
        "desc_guide": "《{title}》（{authors}）全書導讀與 {chapters} 章概覽，有 {recommendations:,} 位 Hacker News 讀者推薦。{snippet}",
        "desc_book": "《{title}》（{authors}）有 {recommendations:,} 位 Hacker News 讀者推薦，共被提到 {mentions:,} 次。{snippet}",
        "desc_topic": "Hacker News 讀者討論的「{topic}」書單，收錄 {count:,} 本書，附讀者評論摘錄與導讀。",
        "desc_author": "{author} 在 Hacker News 被提到的 {count} 本書，可檢視推薦人數、評論摘錄和導讀。",
        "desc_view": "{heading} · 收錄 {count:,} 本書、{mentions:,} 次 Hacker News 討論，按推薦人數、主題和口碑挑書。",
        "all_books_intro": "整理自 {mentions:,} 次 Hacker News 討論，共收錄 {count:,} 本書，其中 {guides} 本已有導讀。",
    },
    "ja": {
        "guide_title_suffix": "要約・章別ガイド・Hacker News 書評",
        "book_title_suffix": "Hacker News 書評・推薦データ",
        "discussions_heading": "Hacker News 読者のコメント抜粋",
        "related_heading": "一緒に言及される関連書籍",
        "keypoints_heading": "読書のポイント",
        "guides_heading": "公開中の読書ガイド",
        "topics_heading": "トピック別に探す",
        "cta_heading": "LanRead でこの本を読む",
        "cta_body": "iPhone・iPad 用 LanRead なら、このガイドと EPUB 本体をオフラインで読めます。選択翻訳や Notion 同期にも対応しています。",
        "cta_app": "App Store で LanRead をダウンロード",
        "faq_q1": "『{title}』は Hacker News でどのように評価されていますか？",
        "faq_a1": "{authors}著『{title}』は Hacker News で {mentions:,} 回言及され、{readers:,} 人の読者のうち {recommendations:,} 人が推薦しています。",
        "faq_q2": "『{title}』の章別読書ガイドはありますか？",
        "faq_a2_yes": "はい。全書ガイドと全 {chapters} 章の概要をウェブおよび LanRead アプリで読めます。",
        "faq_a2_no": "このページで書評抜粋や関連書籍を確認できます。手元の EPUB を LanRead に読み込めば、AI ガイドと章別概要も作成できます。",
        "faq_q3": "『{title}』と一緒に話題になる本は？",
        "faq_a3": "『{title}』の議論では {related} などがよく一緒に挙げられています。",
        "desc_guide": "『{title}』（{authors}）の読書ガイド・全 {chapters} 章の概要と Hacker News 推薦 {recommendations:,} 件。{snippet}",
        "desc_book": "『{title}』（{authors}）の Hacker News 書評・推薦 {recommendations:,} 件（言及 {mentions:,} 回）。{snippet}",
        "desc_topic": "Hacker News で話題の「{topic}」書籍 {count:,} 冊。読者のコメント抜粋と読書ガイドをまとめています。",
        "desc_author": "{author} の Hacker News 言及書籍（{count} 冊）。コメント抜粋と読書ガイドを掲載。",
        "desc_view": "{heading} · {mentions:,} 件の Hacker News 議論から集めた {count:,} 冊と 6 言語の読書ガイド。",
        "all_books_intro": "{mentions:,} 件の Hacker News 議論から {count:,} 冊を収録し、{guides} 冊の読書ガイドを公開しています。",
    },
    "ko": {
        "guide_title_suffix": "요약·장별 가이드·Hacker News 리뷰",
        "book_title_suffix": "Hacker News 리뷰 및 추천 통계",
        "discussions_heading": "Hacker News 독자 댓글 발췌",
        "related_heading": "함께 언급된 책",
        "keypoints_heading": "읽기의 핵심",
        "guides_heading": "공개된 독서 가이드",
        "topics_heading": "주제별 도서 찾기",
        "cta_heading": "LanRead에서 이 책 읽기",
        "cta_body": "iPhone·iPad용 LanRead에서 이 가이드와 EPUB 원서를 오프라인으로 읽으세요. 본문 번역과 Notion 동기화도 지원합니다.",
        "cta_app": "App Store에서 LanRead 다운로드",
        "faq_q1": "『{title}』은(는) Hacker News에서 어떤 평가를 받나요?",
        "faq_a1": "{authors}의 『{title}』은(는) Hacker News에서 {mentions:,}회 언급되었고, {readers:,}명의 독자 중 {recommendations:,}명이 추천했습니다.",
        "faq_q2": "『{title}』의 장별 독서 가이드가 있나요?",
        "faq_a2_yes": "네. 전체 요약과 {chapters}개 장별 가이드를 웹과 LanRead iOS 앱에서 바로 읽을 수 있습니다.",
        "faq_a2_no": "이 페이지에서 독자 댓글 발췌와 관련 도서를 볼 수 있습니다. 보유한 EPUB을 LanRead에 가져오면 AI 가이드와 장별 요약을 만들 수 있습니다.",
        "faq_q3": "『{title}』과 함께 자주 언급되는 책은 무엇인가요?",
        "faq_a3": "『{title}』을(를) 이야기하는 독자들은 {related} 등을 함께 언급합니다.",
        "desc_guide": "『{title}』({authors}) 전체 요약·{chapters}개 장별 가이드 및 Hacker News 추천 {recommendations:,}건. {snippet}",
        "desc_book": "『{title}』({authors}) Hacker News 독자 추천 {recommendations:,}건(언급 {mentions:,}회). {snippet}",
        "desc_topic": "Hacker News 독자들이 추천한 '{topic}' 분야 책 {count:,}권과 댓글 발췌, 독서 가이드.",
        "desc_author": "{author}의 Hacker News 언급 도서 {count}권 목록과 독자 리뷰, 가이드.",
        "desc_view": "{heading} · {mentions:,}건의 Hacker News 토론에서 모은 {count:,}권의 책과 6개 언어 독서 가이드.",
        "all_books_intro": "{mentions:,}건의 Hacker News 토론에서 {count:,}권을 정리했고, {guides}권의 독서 가이드를 제공합니다.",
    },
    "hi": {
        "guide_title_suffix": "सारांश, अध्याय गाइड और Hacker News समीक्षाएँ",
        "book_title_suffix": "Hacker News समीक्षाएँ और आँकड़े",
        "discussions_heading": "Hacker News पाठकों की टिप्पणियाँ",
        "related_heading": "साथ में चर्चित किताबें",
        "keypoints_heading": "मुख्य बिंदु",
        "guides_heading": "उपलब्ध पठन गाइड",
        "topics_heading": "विषय के अनुसार खोजें",
        "cta_heading": "LanRead में यह किताब पढ़ें",
        "cta_body": "iPhone और iPad के LanRead ऐप में यह गाइड और EPUB किताबें ऑफ़लाइन पढ़ें। साथ ही तुरंत अनुवाद करें और हाइलाइट Notion में सिंक करें।",
        "cta_app": "App Store से LanRead डाउनलोड करें",
        "faq_q1": "Hacker News पाठकों की {title} के बारे में क्या राय है?",
        "faq_a1": "Hacker News चर्चाओं में {authors} की किताब {title} का {mentions:,} बार ज़िक्र हुआ है और {readers:,} पाठकों में से {recommendations:,} ने इसे सुझाया है।",
        "faq_q2": "क्या {title} की अध्याय-वार पठन गाइड उपलब्ध है?",
        "faq_a2_yes": "हाँ। {title} की पूरी गाइड और {chapters} अध्यायों का सार वेब और LanRead iOS ऐप में उपलब्ध है।",
        "faq_a2_no": "आप यहाँ {title} पर पाठकों की टिप्पणियाँ और संबंधित किताबें देख सकते हैं। अपना EPUB LanRead ऐप में जोड़कर आप AI गाइड भी बना सकते हैं।",
        "faq_q3": "{title} के साथ और कौन-सी किताबों की चर्चा होती है?",
        "faq_a3": "{title} पर चर्चा करने वाले पाठक अक्सर {related} का भी ज़िक्र करते हैं।",
        "desc_guide": "{title} ({authors}): पूरी गाइड, {chapters} अध्यायों का सार और {recommendations:,} Hacker News सिफ़ारिशें। {snippet}",
        "desc_book": "{title} ({authors}): {recommendations:,} Hacker News पाठकों की सिफ़ारिश ({mentions:,} बार ज़िक्र)। {snippet}",
        "desc_topic": "Hacker News पाठकों की सुझाई {topic} की {count:,} किताबें, टिप्पणियाँ और पठन गाइड।",
        "desc_author": "{author} की Hacker News पर चर्चित {count} किताबें, पाठक टिप्पणियाँ और गाइड।",
        "desc_view": "{heading} · {mentions:,} Hacker News चर्चाओं से ली गई {count:,} किताबें और 6 भाषाओं में पठन गाइड।",
        "all_books_intro": "{mentions:,} Hacker News चर्चाओं से {count:,} किताबें संकलित हैं, जिनमें {guides} किताबों की पठन गाइड उपलब्ध हैं।",
    },
}


def _safe_settings():
    try:
        from .config import get_settings

        return get_settings()
    except Exception:
        return None


def _site_origin() -> str:
    settings = _safe_settings()
    if settings and getattr(settings, "site_base_url", None):
        return settings.site_base_url.rstrip("/")
    return OFFICIAL_ORIGIN


def _analytics_tags(host: str) -> str:
    settings = _safe_settings()
    if not settings:
        return ""
    try:
        from .seo_meta import build_analytics_head_tags

        return build_analytics_head_tags(settings, host)
    except Exception:
        return ""


def _record_discover_hit(request: Request, path: str, interface: str, status_code: int) -> None:
    if request.method != "GET":
        return
    try:
        from .seo_analytics import record_page_hit
        from .seo_meta import normalize_lang

        record_page_hit(request, path, normalize_lang(interface), status_code=status_code)
    except Exception:
        return


def _app_store_href(tag: str, interface: str) -> str:
    settings = _safe_settings()
    provider_token = getattr(settings, "app_store_provider_token", None) if settings else None
    try:
        from .seo_meta import app_store_url, normalize_lang

        return app_store_url(tag, normalize_lang(interface), provider_token)
    except Exception:
        return "https://apps.apple.com/us/app/lanread/id6759909721"


@lru_cache
def locales():
    return {
        path.stem: json.loads(path.read_bytes())
        for path in (ROOT / "locales").glob("*.json")
        if not path.name.startswith(".")
    }


def resource_name(file, language):
    if language == DEFAULT_LANGUAGE:
        return file
    name, ext = file.rsplit(".", 1)
    return f"{name}.{language}.{ext}"


def localize_markup(markup, copy, official_base):
    markup = COPY_TEXT.sub(lambda m: m[1] + escape(copy[m[3]]) + m[4], markup)

    def attributes(match):
        tag = match[0]
        for name in ("aria-label", "title", "content"):
            if key := re.search(rf' data-copy-{name}="([\w.-]+)"', tag):
                marker = re.compile(rf'( {name}=")[^"]*(")')
                tag = marker.sub(lambda m: m[1] + escape(copy[key[1]], quote=True) + m[2], tag)
        return tag

    markup = COPY_TAG.sub(attributes, markup)
    official_prefix = official_base + copy["officialPrefix"]
    return OFFICIAL_LINK.sub(
        lambda m: f'href="{escape(official_prefix + m[1], quote=True)}" data-lanread-path="{m[1]}"',
        markup,
    )


def render_footer(language, official_base="", download=None):
    markup = localize_markup((ROOT / "site-footer.html").read_text(encoding="utf-8"), locales()[language], official_base)
    markup = markup.replace('href="https://lanread.top/discover/?ui=zh-Hans" data-booklists-link',
                            f'href="{official_base}/discover/?ui={language}" data-booklists-link')
    markup = markup.replace('src="https://lanread.top/discover/icon.png" data-site-icon',
                            f'src="{official_base}/discover/icon.png" data-site-icon')
    markup = markup.replace('data-site-year>2026', f'data-site-year>{date.today().year}')
    if download:
        markup = markup.replace('href="https://apps.apple.com/us/app/lanread/id6759909721"',
                                f'href="{escape(download, quote=True)}"')
    return markup


def _trim_text(value: str, limit: int = 158) -> str:
    cleaned = re.sub(r"\s+", " ", (value or "").strip())
    if len(cleaned) <= limit:
        return cleaned
    cut = cleaned[: limit - 1].rsplit(" ", 1)[0]
    if len(cut) < limit // 2:
        cut = cleaned[: limit - 1]
    return cut.rstrip(" ,.;:，。；：") + "…"


def page_link(interface, /, **params):
    clean = {k: v for k, v in params.items() if v is not None and v != ""}
    return "?" + urlencode({"ui": interface, **clean})


def absolute_discover_url(origin: str, interface: str, /, **params) -> str:
    base = origin.rstrip("/") + "/discover/"
    clean = {k: v for k, v in params.items() if v is not None and v != ""}
    if interface == DEFAULT_LANGUAGE and not clean:
        return base
    return base + "?" + urlencode({"ui": interface, **clean})


def chinese_script(language):
    parts = (language or "").lower().replace("_", "-").split("-")
    if parts[0] != "zh":
        return language
    if "hans" in parts:
        return DEFAULT_LANGUAGE
    if "hant" in parts or any(region in parts for region in ("tw", "hk", "mo")):
        return "zh-Hant"
    return DEFAULT_LANGUAGE


def book_title(book, interface):
    key = {"zh-Hans": "zh", "zh-Hant": "zhHant"}.get(interface, "title")
    return book.get(key) or book["title"]


def book_summary(bibliography, interface):
    key = {"zh-Hans": "summaryZh", "zh-Hant": "summaryHant"}.get(interface, "summary")
    return bibliography.get(key) or bibliography.get("summary") or bibliography.get("summaryZh")


def _guides_manifest() -> Dict[str, Dict[str, str]]:
    return dataset("guides.json")


def _book_shard_name(work: str) -> str:
    return f"{int(work[2:-1]) % 100:02d}.json"


def _book_shard(directory: str, name: str) -> dict:
    shard_path = ROOT / "data" / directory / name
    if not shard_path.is_file():
        return {}
    return detail_shard(shard_path, shard_path.stat().st_mtime_ns)


def _book_context(work: str) -> dict:
    return _book_shard("context", _book_shard_name(work)).get(work, {})


def _book_excerpts(work: str) -> List[list]:
    return _book_shard("discussions", _book_shard_name(work)).get(work, [])


def _related_books(book: dict, books: Dict[str, dict], context: dict, limit: int = 6) -> List[dict]:
    work = book["id"]
    co_ids = [w for w in dataset("co-index.json").get(work, []) if w in books and w != work][:limit]
    if len(co_ids) < limit:
        for w in context.get("related", []):
            if w in books and w != work and w not in co_ids:
                co_ids.append(w)
                if len(co_ids) >= limit:
                    break
    return [books[w] for w in co_ids]


def is_book_indexable(book: dict, has_guide: bool, bibliography: dict, excerpts: List[list]) -> bool:
    """Tiered indexation gate to avoid thin-content crawl waste."""
    if has_guide:
        return True
    if book.get("recommendations", 0) >= 10:
        return True
    has_rich_text = bool(bibliography.get("summary") or bibliography.get("summaryZh") or excerpts)
    return book.get("mentions", 0) >= 5 and has_rich_text


@lru_cache(maxsize=4)
def _guide_edition(digest: str) -> dict:
    # Digests identify immutable files. Keep only a few recent editions,
    # separate from the much larger set of chapter counts used for sitemaps.
    return json.loads((ROOT / "data/guides" / (digest + ".json")).read_bytes())


def edition_for(book_id, requested, interface):
    manifest = _guides_manifest()
    versions = manifest.get(book_id, {})
    fallback = [DEFAULT_LANGUAGE, "en"] if interface == "zh-Hant" else ["en", DEFAULT_LANGUAGE]
    for language in dict.fromkeys([chinese_script(requested), interface, *fallback, *versions]):
        digest = versions.get(language)
        if isinstance(digest, str) and DIGEST.fullmatch(digest):
            try:
                return language, _guide_edition(digest)
            except (OSError, ValueError):
                continue
    return None, None


def _cover_url_for_og(origin: str, book: dict) -> str:
    work = book["id"]
    if (ROOT / "covers" / f"{work}.webp").is_file():
        return f"{origin.rstrip('/')}/discover/covers/{work}.webp"
    artwork = book.get("coverArtwork") or {}
    if artwork.get("image", "").startswith("https://"):
        return artwork["image"]
    return f"{origin.rstrip('/')}/assets/og-card.png"


def book_profile(book, name, interface, copy, bibliography, note=None):
    work = book["id"]
    local_cover = f"covers/{work}.webp"
    sources = ["./" + local_cover] if (ROOT / local_cover).is_file() else []
    artwork = book.get("coverArtwork") or {}
    if artwork.get("image", "").startswith("https://"):
        sources.append(artwork["image"])
    cover = book.get("openLibraryCover") or book.get("cover")
    if isinstance(cover, int) and cover > 0:
        library_cover = f"https://covers.openlibrary.org/b/id/{cover}-M.jpg?default=false"
        if not book.get("openLibraryCover"):
            sources.extend([f"https://covers.hackerbooks.org/p/{cover}.webp",
                            f"https://hackerbooks.qiaomu.ai/covers/{cover}.webp"])
        sources.append(library_cover)
    image = ""
    if sources:
        alternates = f' data-alternate-covers="{escape(" ".join(sources[1:]))}"' if len(sources) > 1 else ""
        image = f'<img src="{escape(sources[0])}"{alternates} alt="" fetchpriority="high" decoding="async">'
    authors = " · ".join(book["authors"])
    cover_label = escape(copy["bookCover"].format(title=name), quote=True)
    credit = ""
    if artwork.get("page", "").startswith("https://") and artwork.get("credit"):
        credit = (f'<a class="book-cover-credit" href="{escape(artwork["page"])}" target="_blank" rel="noopener noreferrer">'
                  f'{escape(artwork["credit"])}</a>')
    jacket = (f'<div class="book-jacket"><div class="card-art" role="img" aria-label="{cover_label}"><span class="type-cover">'
              f'<strong>{escape(name)}</strong><small>{escape(authors)}</small></span>{image}</div>{credit}</div>')
    subtitle_key = {"zh-Hans": "subtitle", "zh-Hant": "subtitleHant"}.get(interface)
    subtitle = book.get(subtitle_key) or bibliography.get("subtitle")
    edition = " · ".join(str(part) for part in (
        bibliography.get("publisher"), bibliography.get("editionYear"),
        copy["pageCount"].format(count=bibliography["pages"]) if bibliography.get("pages") else "",
    ) if part)
    facts = [("bookAuthor", authors), ("firstEdition", book.get("year")),
             ("topic", " · ".join(copy.get("topic." + topic, topic) for topic in book["topics"])),
             ("catalogEdition", edition), ("editionISBN", bibliography.get("isbn"))]
    rows = "".join(f'<dt>{escape(copy[key])}</dt><dd>{escape(str(value))}</dd>' for key, value in facts if value)
    original = f'<p class="catalog-title">{escape(book["title"])}</p>' if name != book["title"] else ""
    intro = (f'<header class="book-head">{jacket}<div class="book-identity"><div class="book-titles"><h1>{escape(name)}</h1>{original}'
             f'<p class="book-subtitle">{escape(subtitle or "")}</p></div><dl class="book-facts">{rows}</dl></div></header>')
    summary = book_summary(bibliography, interface)
    if note:
        intro += (
            f'<section class="synopsis"><h2>{escape(note["heading"])}</h2>'
            f'<p>{escape(note["summary"])}</p><p>{escape(note["note"])}</p>'
            f'<a class="source-note" href="{escape(note["url"], quote=True)}">{escape(note["source"])} ↗</a></section>'
        )
    elif summary:
        intro += f'<section class="synopsis"><h2>{escape(copy["bookIntro"])}</h2><p>{escape(summary)}</p></section>'
    return intro, summary or ""


def _render_book_cta(book_id: str, interface: str, seo: Dict[str, str]) -> str:
    app_href = _app_store_href(f"discover_book_{book_id}", interface)
    return (
        f'<section class="seo-app-cta">'
        f'<h2>{escape(seo["cta_heading"])}</h2>'
        f'<p>{escape(seo["cta_body"])}</p>'
        f'<p><a href="{escape(app_href, quote=True)}" rel="noopener noreferrer">{escape(seo["cta_app"])}</a></p>'
        f'</section>'
    )


@lru_cache(maxsize=1)
def free_guide_policy():
    return json.loads((ROOT / "locales/policies/free-guides.json").read_bytes())


def free_guide_notice(source, language):
    messages = free_guide_policy()["messages"]
    notice = messages.get(language, messages["en"])
    share = f'<p>{escape(notice["shareAlike"])}</p>' if "-SA " in source["license"] else ""
    return (
        f'<div class="guide-rights" lang="{escape(language)}" data-free-guide data-nosnippet>'
        f'<strong>{escape(notice["access"])}</strong>'
        f'<p>{escape(notice["changes"])} {escape(source["credit"])}</p>'
        f'<a href="{escape(source["sourceURL"])}">{escape(source["title"])}</a>'
        f'{share}<p><a rel="license" href="{escape(source["licenseURL"])}">{escape(source["license"])}</a></p>'
        '</div>'
    )


def book_page(book, params, interface, copy, books, origin):
    work = book["id"]
    seo = SEO_COPY.get(interface, SEO_COPY["en"])
    name = book_title(book, interface)
    authors_str = ", ".join(book["authors"]) if book["authors"] else ""
    subtitle = (book["title"], *book["authors"]) if name != book["title"] else book["authors"]
    counts = copy["recommendationCounts"].format(recommended=f'{book["recommendations"]:,}', readers=f'{book["readers"]:,}')

    context = _book_context(work)
    bibliography = context.get("bibliography", {})
    language, guide = edition_for(work, params.get("lang"), interface)
    free_source = free_guide_policy()["works"].get(work) if guide else None

    note = None
    note_path = ROOT / "reading-notes.json"
    if guide is None and "read" not in params and note_path.is_file():
        notes = detail_shard(note_path, note_path.stat().st_mtime_ns)
        note = notes.get(work, {}).get(interface)

    is_chapter_view = False
    chapter_obj = None
    if "read" in params:
        intro = f'<h1>{escape(name)}</h1><p>{escape(" · ".join(subtitle))}</p>'
        summary_text = book_summary(bibliography, interface) or ""
    else:
        intro, summary_text = book_profile(book, name, interface, copy, bibliography, note)
    intro += f'<p>{escape(counts)}</p>'

    if guide is not None:
        lang = escape(language, quote=True)
        summary = guide["summary"]
        if free_source:
            text, separator, tail = summary.rpartition("\n\n")
            if separator and free_source["sourceURL"] in tail:
                summary = text
        intro += f'<h2>{escape(copy["quickGuide"])}</h2><p lang="{lang}">{escape(summary)}</p>'
        if free_source:
            intro += free_guide_notice(free_source, language)
        key_points = guide.get("keyPoints") or []
        if key_points and "read" not in params:
            intro += f'<section class="guide-keypoints"><h3>{escape(seo["keypoints_heading"])}</h3><ul lang="{lang}">'
            intro += "".join(f"<li>{escape(pt)}</li>" for pt in key_points[:6])
            intro += "</ul></section>"
        intro += f'<ol lang="{lang}">'
        for n, chapter in enumerate(guide["chapters"], 1):
            href = page_link(interface, book=work, lang=language, read=n)
            intro += f'<li><a href="{escape(href)}">{escape(chapter["chapterTitle"])}</a></li>'
        intro += "</ol>"
        number = params.get("read", "")
        if number.isascii() and number.isdecimal() and len(number) < 6 and 1 <= int(number) <= len(guide["chapters"]):
            is_chapter_view = True
            chapter_obj = guide["chapters"][int(number) - 1]
            intro += f'<h2 lang="{lang}">{escape(chapter_obj["chapterTitle"])}</h2><p lang="{lang}">{escape(chapter_obj["aiNarrative"])}</p>'
            explanations = chapter_obj.get("keywordExplanations")
            if explanations:
                intro += f'<h3>{escape(copy["readerKeywords"])}</h3><dl lang="{lang}">'
                for term in chapter_obj["keywords"]:
                    intro += f'<dt>{escape(term)}</dt><dd>{escape(explanations[term])}</dd>'
                intro += "</dl>"

        read = number if is_chapter_view else ("overview" if "read" in params else None)
        page = absolute_discover_url(origin, interface, book=work, lang=language, read=read)
        subject = f'{copy["guideRightsReport"]} · {name}'.replace("\r", " ").replace("\n", " ")
        chapter_title = chapter_obj["chapterTitle"] if chapter_obj else None
        body = "\r\n".join(filter(None, (name, authors_str, chapter_title, page)))
        email = "support@isla-reader.top"
        query = urlencode({"subject": subject, "body": body}, quote_via=quote)
        intro += (
            '<div class="guide-rights" data-nosnippet>'
            f'<p>{escape(copy["guideRightsNotice"])} {escape(copy["guideRightsRequest"])}</p>'
            f'<a href="mailto:{email}?{escape(query)}">{escape(copy["guideRightsReport"])} · {email}</a></div>'
        )

    # Chapter pages are already indexable and do not show these sections.
    excerpts = [] if is_chapter_view else _book_excerpts(work)
    related = [] if is_chapter_view else _related_books(book, books, context, limit=6)
    if excerpts:
        intro += f'<section class="hn-excerpts"><h2>{escape(seo["discussions_heading"])}</h2><ul>'
        for row in excerpts[:4]:
            hn_id, hn_author, hn_date, hn_text = row[0], row[1], row[2], row[3]
            hn_url = f"https://news.ycombinator.com/item?id={hn_id}"
            intro += (
                f'<li><blockquote><p>{escape(hn_text)}</p>'
                f'<footer>— {escape(str(hn_author))} (<a href="{escape(hn_url)}" target="_blank" rel="noopener noreferrer nofollow">{escape(str(hn_date))}</a>)</footer>'
                f'</blockquote></li>'
            )
        intro += "</ul></section>"

    # Render related books internal links for crawler discovery & PageRank flow
    if related:
        intro += f'<section class="related-books"><h2>{escape(seo["related_heading"])}</h2><ul>'
        for rel in related:
            rel_href = page_link(interface, book=rel["id"])
            rel_title = book_title(rel, interface)
            rel_authors = " · ".join(rel.get("authors", []))
            intro += f'<li><a href="{escape(rel_href)}">{escape(rel_title)}</a> ({escape(rel_authors)})</li>'
        intro += "</ul></section>"

    intro += _render_book_cta(work, interface, seo)

    # Dynamic intent-driven title & description
    if is_chapter_view and chapter_obj is not None:
        page_title = f'{chapter_obj["chapterTitle"]} · {name} · {copy["siteName"]}'
        description = _trim_text(chapter_obj["aiNarrative"])
        og_type = "article"
    elif guide is not None:
        page_title = f'{name} — {seo["guide_title_suffix"]} · {copy["siteName"]}'
        description = _trim_text(
            seo["desc_guide"].format(
                title=name,
                authors=authors_str,
                chapters=len(guide["chapters"]),
                recommendations=book.get("recommendations", 0),
                snippet=guide["summary"],
            )
        )
        og_type = "book"
    elif note:
        page_title = note["title"]
        description = note["summary"]
        og_type = "book"
    else:
        title_core = f"{name} ({authors_str})" if authors_str else name
        page_title = f'{title_core} — {seo["book_title_suffix"]} · {copy["siteName"]}'
        snippet = summary_text or (excerpts[0][3] if excerpts else "")
        description = _trim_text(
            seo["desc_book"].format(
                title=name,
                authors=authors_str,
                recommendations=book.get("recommendations", 0),
                mentions=book.get("mentions", 0),
                snippet=snippet,
            )
        )
        og_type = "book"

    indexable = is_book_indexable(book, guide is not None, bibliography, excerpts)
    canonical_params: Dict[str, Any] = {"book": work}
    canonical_language = interface
    if guide is not None and language in locales():
        canonical_language = language
    if is_chapter_view:
        canonical_params["lang"] = language
        canonical_params["read"] = str(int(params["read"]))
    canon_url = absolute_discover_url(origin, canonical_language, **canonical_params)
    discover_home_url = absolute_discover_url(origin, interface)
    og_image = _cover_url_for_og(origin, book)

    # Build JSON-LD structured data
    ld_items: List[dict] = []
    if is_chapter_view and chapter_obj is not None:
        ld_items.append({
            "@context": "https://schema.org",
            "@type": "Article",
            "headline": f'{chapter_obj["chapterTitle"]} · {name}',
            "description": description,
            "url": canon_url,
            "inLanguage": language or interface,
            "image": og_image,
            "about": {"@type": "Book", "name": name, "author": [{"@type": "Person", "name": a} for a in book["authors"]]},
            "publisher": {"@type": "Organization", "name": "LanRead", "url": origin},
        })
        ld_items.append({
            "@context": "https://schema.org",
            "@type": "BreadcrumbList",
            "itemListElement": [
                {"@type": "ListItem", "position": 1, "name": copy["siteName"], "item": discover_home_url},
                {"@type": "ListItem", "position": 2, "name": name, "item": absolute_discover_url(origin, interface, book=work)},
                {"@type": "ListItem", "position": 3, "name": chapter_obj["chapterTitle"], "item": canon_url},
            ],
        })
    else:
        book_ld: Dict[str, Any] = {
            "@context": "https://schema.org",
            "@type": "Book",
            "name": name,
            "url": canon_url,
            "inLanguage": interface,
            "image": og_image,
            "description": description,
            "author": [{"@type": "Person", "name": a} for a in book["authors"]],
        }
        if name != book["title"]:
            book_ld["alternateName"] = book["title"]
        if bibliography.get("isbn"):
            book_ld["isbn"] = bibliography["isbn"]
        if book.get("year"):
            book_ld["datePublished"] = str(book["year"])
        if bibliography.get("pages"):
            book_ld["numberOfPages"] = bibliography["pages"]
        if bibliography.get("publisher"):
            book_ld["publisher"] = {"@type": "Organization", "name": bibliography["publisher"]}
        ld_items.append(book_ld)
        ld_items.append({
            "@context": "https://schema.org",
            "@type": "BreadcrumbList",
            "itemListElement": [
                {"@type": "ListItem", "position": 1, "name": copy["siteName"], "item": discover_home_url},
                {"@type": "ListItem", "position": 2, "name": name, "item": canon_url},
            ],
        })
        faq_entities = [
            {
                "@type": "Question",
                "name": seo["faq_q1"].format(title=name),
                "acceptedAnswer": {
                    "@type": "Answer",
                    "text": seo["faq_a1"].format(
                        title=name,
                        authors=authors_str,
                        mentions=book.get("mentions", 0),
                        readers=book.get("readers", 0),
                        recommendations=book.get("recommendations", 0),
                    ),
                },
            },
            {
                "@type": "Question",
                "name": seo["faq_q2"].format(title=name),
                "acceptedAnswer": {
                    "@type": "Answer",
                    "text": (
                        seo["faq_a2_yes"].format(title=name, chapters=len(guide["chapters"]))
                        if guide is not None
                        else seo["faq_a2_no"].format(title=name)
                    ),
                },
            },
        ]
        if related:
            related_names = ", ".join(book_title(r, interface) for r in related[:4])
            faq_entities.append({
                "@type": "Question",
                "name": seo["faq_q3"].format(title=name),
                "acceptedAnswer": {
                    "@type": "Answer",
                    "text": seo["faq_a3"].format(title=name, related=related_names),
                },
            })
        ld_items.append({
            "@context": "https://schema.org",
            "@type": "FAQPage",
            "inLanguage": interface,
            "mainEntity": faq_entities,
        })

    if free_source:
        if is_chapter_view:
            ld_items[0]["isAccessibleForFree"] = True
        else:
            # Access applies to the guide, not the underlying book.
            ld_items[0]["subjectOf"] = {
                "@type": "Article",
                "isAccessibleForFree": True,
                "inLanguage": language,
                "url": absolute_discover_url(origin, interface, book=work, lang=language, read="overview"),
            }

    analytics_path = f"/discover/guide/{work}/ch/{params['read']}" if is_chapter_view else f"/discover/book/{work}"
    return {
        "title": page_title,
        "description": description,
        "intro": intro,
        "canonical": canon_url,
        "canonical_params": canonical_params,
        "og_type": og_type,
        "og_image": og_image,
        "json_ld": ld_items,
        "indexable": indexable,
        "analytics_path": analytics_path,
    }


def _select_listing_books(books_list: List[dict], view: str, topic: Optional[str], manifest: dict) -> List[dict]:
    items = books_list
    if topic:
        items = [b for b in items if topic in b.get("topics", ())]
    if view == "ready":
        return [b for b in items if manifest.get(b["id"])]
    if view == "rising":
        return sorted(
            (b for b in items if b.get("mentions", 0) >= 5 and b.get("rise", 0) > 0),
            key=lambda b: (-b["rise"] * math.log(max(b["mentions"], 2)), b["id"]),
        )
    if view == "best":
        return sorted(items, key=lambda b: (-(b.get("score") or 0), -b.get("recommendations", 0), b["id"]))
    if view == "debated":
        return sorted(items, key=lambda b: (-b.get("critics", 0), -b.get("mentions", 0), b["id"]))
    return items


def listing_page(params, interface, copy, books, origin):
    seo = SEO_COPY.get(interface, SEO_COPY["en"])
    meta = dataset("catalog.json")
    manifest = _guides_manifest()
    books_list = list(books.values())
    raw_view = params.get("view") or ""
    view = "quarterly" if raw_view in {"daily", "weekly"} else raw_view
    topic = params.get("topic") or ""
    query_str = (params.get("q") or "").strip()

    topic_map = {t["slug"]: t for t in meta.get("topics", [])}
    valid_topic = topic if topic in topic_map else ""

    if valid_topic:
        t_info = topic_map[valid_topic]
        heading = copy.get("topic." + valid_topic) or (t_info["name"] if interface == DEFAULT_LANGUAGE else t_info["en"])
        selected = _select_listing_books(books_list, view, valid_topic, manifest)
        canonical_params = {"topic": valid_topic}
        description = _trim_text(seo["desc_topic"].format(topic=heading, count=len(selected)))
        analytics_path = f"/discover/topic/{valid_topic}"
    elif view:
        heading = copy.get("view." + view) or copy["siteName"]
        selected = _select_listing_books(books_list, view, None, manifest)
        canonical_params = {"view": view}
        description = _trim_text(seo["desc_view"].format(heading=heading, count=meta["count"], mentions=meta["mentions"]))
        analytics_path = f"/discover/view/{view}"
    else:
        heading = copy["siteName"]
        selected = books_list
        canonical_params = {}
        description = _trim_text(seo["desc_view"].format(heading=heading, count=meta["count"], mentions=meta["mentions"]))
        analytics_path = "/discover/"

    page_title = f'{heading} · {copy["siteName"]}' if heading != copy["siteName"] else copy["siteName"]
    period = view or "quarterly"
    if not valid_topic and period in {"quarterly", "annual"}:
        selected = json.loads(ranking_path().read_bytes())[period]["books"]
    top_slice = selected[:30]

    intro = f'<h1>{escape(heading)}</h1>'
    intro += f'<p>{escape(seo["all_books_intro"].format(mentions=meta["mentions"], count=meta["count"], guides=len(manifest)))}</p>'

    # On home/rankings/ready, highlight all published reading guides directly (1-hop discovery for crawlers)
    if not valid_topic and view in {"", "quarterly", "annual", "ready"} and manifest:
        guide_books = [books[w] for w in manifest if w in books]
        if guide_books:
            intro += f'<section class="ssr-guides"><h2>{escape(seo["guides_heading"])}</h2><ul>'
            for gb in guide_books:
                href = page_link(interface, book=gb["id"])
                intro += f'<li><a href="{escape(href)}">{escape(book_title(gb, interface))}</a> — {escape(" · ".join(gb["authors"]))}</li>'
            intro += "</ul></section>"

    if top_slice:
        intro += '<ol class="ssr-book-list">'
        for b in top_slice:
            href = page_link(interface, book=b["id"])
            bname = book_title(b, interface)
            bauthors = " · ".join(b.get("authors", []))
            bcounts = copy["recommendationCounts"].format(recommended=f'{b["recommendations"]:,}', readers=f'{b["readers"]:,}')
            if "periodCount" in b:
                bcounts = copy[period + "Count"].format(count=f'{b["periodCount"]:,}')
            intro += f'<li><a href="{escape(href)}">{escape(bname)}</a> · {escape(bauthors)} · {escape(bcounts)}</li>'
        intro += "</ol>"

    # Topic hub links for crawler navigation
    if meta.get("topics"):
        intro += f'<nav class="ssr-topics" aria-label="{escape(seo["topics_heading"], quote=True)}"><h2>{escape(seo["topics_heading"])}</h2><ul>'
        for t in meta["topics"]:
            t_label = copy.get("topic." + t["slug"]) or (t["name"] if interface == DEFAULT_LANGUAGE else t["en"])
            t_href = page_link(interface, topic=t["slug"])
            intro += f'<li><a href="{escape(t_href)}">{escape(t_label)} ({t["n"]})</a></li>'
        intro += "</ul></nav>"

    canon_url = absolute_discover_url(origin, interface, **canonical_params)
    discover_home_url = absolute_discover_url(origin, interface)
    indexable = not bool(query_str) and view != "shelf"

    item_list_elements = [
        {
            "@type": "ListItem",
            "position": idx,
            "name": book_title(b, interface),
            "url": absolute_discover_url(origin, interface, book=b["id"]),
        }
        for idx, b in enumerate(top_slice[:20], 1)
    ]
    ld_items: List[dict] = [
        {
            "@context": "https://schema.org",
            "@type": "CollectionPage",
            "name": page_title,
            "description": description,
            "url": canon_url,
            "inLanguage": interface,
            "mainEntity": {
                "@type": "ItemList",
                "numberOfItems": len(selected),
                "itemListElement": item_list_elements,
            },
        },
        {
            "@context": "https://schema.org",
            "@type": "BreadcrumbList",
            "itemListElement": (
                [{"@type": "ListItem", "position": 1, "name": copy["siteName"], "item": discover_home_url}]
                if canon_url == discover_home_url
                else [
                    {"@type": "ListItem", "position": 1, "name": copy["siteName"], "item": discover_home_url},
                    {"@type": "ListItem", "position": 2, "name": heading, "item": canon_url},
                ]
            ),
        },
    ]

    return {
        "title": page_title,
        "description": description,
        "intro": intro,
        "canonical": canon_url,
        "canonical_params": canonical_params,
        "og_type": "website",
        "og_image": f"{origin.rstrip('/')}/assets/og-card.png",
        "json_ld": ld_items,
        "indexable": indexable,
        "analytics_path": analytics_path,
    }


def shell(
    language,
    copy,
    title,
    description,
    intro,
    official_base,
    params,
    *,
    canonical_url: str,
    og_type: str,
    og_image: str,
    robots_content: str,
    json_ld: Optional[List[dict]] = None,
    alternatives_html: str = "",
    host: str = "",
):
    page = localize_markup((ROOT / "index.html").read_text(encoding="utf-8"), copy, official_base)
    page = page.replace('<html lang="zh-Hans">', f'<html lang="{language}">')
    page = page.replace(f'data-official-base="{OFFICIAL_ORIGIN}"', f'data-official-base="{official_base}"')
    page = page.replace('class="brand" href="./"', f'class="brand" href="{escape(page_link(language), quote=True)}"')
    page = VIEW_LINK.sub(
        lambda m: f'href="{escape(page_link(language, view=m[1]), quote=True)}" data-view="{m[1]}"',
        page,
    )
    for interface in locales():
        href = escape(page_link(interface, **params), quote=True)
        active = ' aria-current="true"' if interface == language else ""
        page = page.replace(f'href="?ui={interface}" data-site-language',
                            f'href="{href}"{active} data-site-language')
    page = page.replace('<div id="site-footer-slot"></div>', render_footer(language, official_base))
    for file in ("feed.xml", "manifest.webmanifest"):
        page = page.replace(f'./{file}"', f'./{resource_name(file, language)}"')
    if intro:
        article = f'<article class="detail">{intro}</article>'
        if params.get("book"):
            page = LOADING.sub(lambda _: article, page)
        else:
            # Keep the localized loading message alongside the static listing.
            page = LOADING.sub(
                lambda match: f'<div class="listing-start">{match.group()}{article}</div>',
                page,
            )

    if description:
        page = META_DESCRIPTION.sub(
            lambda _: f'<meta name="description" data-copy-content="siteDescription" content="{escape(description, quote=True)}">',
            page,
            count=1,
        )

    og_locale = OG_LOCALES.get(language, "en_US")
    seo_head_parts = [
        f'<meta name="robots" content="{escape(robots_content, quote=True)}">',
        f'<link rel="canonical" href="{escape(canonical_url, quote=True)}">',
        f'<meta property="og:type" content="{escape(og_type, quote=True)}">',
        f'<meta property="og:site_name" content="{escape(copy["siteName"], quote=True)}">',
        f'<meta property="og:title" content="{escape(title, quote=True)}">',
        f'<meta property="og:description" content="{escape(description, quote=True)}">',
        f'<meta property="og:url" content="{escape(canonical_url, quote=True)}">',
        f'<meta property="og:locale" content="{escape(og_locale, quote=True)}">',
        f'<meta property="og:image" content="{escape(og_image, quote=True)}">',
        f'<meta name="twitter:card" content="summary_large_image">',
        f'<meta name="twitter:title" content="{escape(title, quote=True)}">',
        f'<meta name="twitter:description" content="{escape(description, quote=True)}">',
        f'<meta name="twitter:image" content="{escape(og_image, quote=True)}">',
    ]
    if alternatives_html:
        seo_head_parts.append(alternatives_html)
    if json_ld:
        serialized = json.dumps(json_ld, ensure_ascii=False).replace("</", "<\\/")
        seo_head_parts.append(f'<script type="application/ld+json">{serialized}</script>')
    analytics = _analytics_tags(host)
    if analytics:
        seo_head_parts.append(analytics)

    page = page.replace(
        f'<title data-copy="siteName">{escape(copy["siteName"])}</title>',
        f'<title data-copy="siteName">{escape(title)}</title>',
    )
    return page.replace("</head>", "\n".join(seo_head_parts) + "\n</head>")


@lru_cache(maxsize=4096)
def _chapter_count(digest: str) -> int:
    # Guide content is immutable for a given SHA-256. Cache counts, not entire books.
    path = ROOT / "data/guides" / f"{digest}.json"
    return len(json.loads(path.read_bytes())["chapters"])


def published_chapters(digest: str) -> int:
    if not isinstance(digest, str) or not DIGEST.fullmatch(digest):
        return 0
    try:
        return _chapter_count(digest)
    except (OSError, ValueError, KeyError, TypeError):
        return 0


def localized_discover_urls(origin, params):
    """Point each chapter alternate at that edition's text, independent of UI choice."""
    urls = {}
    if "read" in params:
        editions = _guides_manifest().get(params["book"], {})
        chapter = int(params["read"])
        for language, digest in sorted(editions.items()):
            if language in locales() and published_chapters(digest) >= chapter:
                urls[language] = absolute_discover_url(
                    origin, language, book=params["book"], lang=language, read=chapter
                )
    else:
        for language in sorted(locales()):
            urls[language] = absolute_discover_url(origin, language, **params)
    if "en" in urls:
        urls["x-default"] = urls["en"]
    return urls


def index(request: Request):
    params = request.query_params
    available = locales()
    interface = chinese_script(params.get("ui"))
    if interface not in available:
        interface = DEFAULT_LANGUAGE
    copy = available[interface]
    origin = _site_origin()
    book_id, author = params.get("book"), params.get("author")
    books = catalog((ROOT / "data/books.json").stat().st_mtime_ns)
    status = 200

    book = None
    if book_id:
        book = books.get(book_id)
        if book is None:
            archive = ROOT / "data/archived-books.json"
            if archive.is_file():
                book = detail_shard(archive, archive.stat().st_mtime_ns).get(book_id)
        if not book:
            status = 404

    headers = {
        "Content-Language": interface,
        "Cache-Control": PUBLIC_HTML_CACHE if status == 200 else "no-store",
        "Vary": "Accept-Encoding",
    }
    if request.method == "HEAD":
        return Response(headers=headers, media_type="text/html", status_code=status)

    if book_id:
        if book:
            page_meta = book_page(book, params, interface, copy, books, origin)
        else:
            page_meta = {
                "title": f'{copy["notFound"]} · {copy["siteName"]}',
                "description": copy["siteDescription"],
                "intro": f'<h1>{escape(copy["notFound"])}</h1><p><a href="{escape(page_link(interface))}">{escape(copy["backToBooks"])}</a></p>',
                "canonical": absolute_discover_url(origin, interface),
                "canonical_params": {},
                "og_type": "website",
                "og_image": f"{origin}/assets/og-card.png",
                "json_ld": [],
                "indexable": False,
                "analytics_path": "/discover/404",
            }
    elif author:
        seo = SEO_COPY.get(interface, SEO_COPY["en"])
        author_books = [b for b in books.values() if author in b["authors"]]
        intro = f'<h1>{escape(author)}</h1><ul>' + "".join(
            f'<li><a href="{escape(page_link(interface, book=b["id"]))}">{escape(book_title(b, interface))}</a></li>'
            for b in author_books
        ) + "</ul>"
        canon_url = absolute_discover_url(origin, interface, author=author)
        discover_home_url = absolute_discover_url(origin, interface)
        description = _trim_text(seo["desc_author"].format(author=author, count=len(author_books)))
        page_meta = {
            "title": f'{author} · {copy["siteName"]}',
            "description": description,
            "intro": intro,
            "canonical": canon_url,
            "canonical_params": {"author": author},
            "og_type": "profile",
            "og_image": f"{origin}/assets/og-card.png",
            "json_ld": [
                {
                    "@context": "https://schema.org",
                    "@type": "CollectionPage",
                    "name": f'{author} · {copy["siteName"]}',
                    "description": description,
                    "url": canon_url,
                    "inLanguage": interface,
                },
                {
                    "@context": "https://schema.org",
                    "@type": "BreadcrumbList",
                    "itemListElement": [
                        {"@type": "ListItem", "position": 1, "name": copy["siteName"], "item": discover_home_url},
                        {"@type": "ListItem", "position": 2, "name": author, "item": canon_url},
                    ],
                },
            ],
            "indexable": len(author_books) >= 2,
            "analytics_path": f"/discover/author/{author[:64]}",
        }
    else:
        page_meta = listing_page(params, interface, copy, books, origin)

    _record_discover_hit(request, page_meta["analytics_path"], interface, status_code=status)

    remaining = {key: value for key, value in params.items() if key != "ui"}
    on_official_site = request.url.hostname in OFFICIAL_HOSTS or "app_root_path" in request.scope

    alt_urls = localized_discover_urls(origin, page_meta["canonical_params"])
    alt_links = [
        f'<link rel="alternate" hreflang="{escape(language)}" href="{escape(url, quote=True)}">'
        for language, url in alt_urls.items()
    ]
    robots_content = (
        "index, follow, max-image-preview:large"
        if status == 200 and page_meta["indexable"]
        else "noindex, follow"
    )

    page = shell(
        interface,
        copy,
        page_meta["title"],
        page_meta["description"],
        page_meta["intro"],
        "" if on_official_site else OFFICIAL_ORIGIN,
        remaining,
        host=request.headers.get("host", ""),
        canonical_url=page_meta["canonical"],
        og_type=page_meta["og_type"],
        og_image=page_meta["og_image"],
        robots_content=robots_content,
        json_ld=page_meta["json_ld"] if status == 200 else [],
        alternatives_html="".join(alt_links),
    )
    return HTMLResponse(page, headers=headers, status_code=status)


def _xml_response(request: Request, xml: str | bytes) -> Response:
    headers = {"Cache-Control": SITEMAP_CACHE}
    if request.method == "HEAD":
        return Response(status_code=200, headers={**headers, "Content-Type": "application/xml; charset=utf-8"})
    return Response(content=xml, media_type="application/xml; charset=utf-8", headers=headers)


# Neither the catalog snapshot date nor a deployment time is a page revision date.
def sitemap_index(request: Request) -> Response:
    origin = _site_origin()
    children = (
        f"{origin}/discover/sitemap-guides.xml",
        f"{origin}/discover/sitemap-guides-2.xml",
        f"{origin}/discover/sitemap-hubs.xml",
        f"{origin}/discover/sitemap-books.xml",
    )
    entries = "\n".join(
        f"  <sitemap>\n    <loc>{escape(loc)}</loc>\n  </sitemap>"
        for loc in children
    )
    xml = (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<sitemapindex xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        f"{entries}\n"
        "</sitemapindex>\n"
    )
    return _xml_response(request, xml)


_sitemap_lock = Lock()


@lru_cache(maxsize=4)
def _sitemap_body(build, origin, revision, interval) -> bytes:
    return build(origin).encode("utf-8")


def _cached_sitemap(request: Request, build, *sources: str) -> Response:
    if request.method == "HEAD":
        return _xml_response(request, "")
    # Build at most one large XML document at a time. Refresh on publication
    # and every five minutes for changes to individual metadata shards.
    with _sitemap_lock:
        revision = tuple((ROOT / "data" / name).stat().st_mtime_ns for name in sources)
        body = _sitemap_body(build, _site_origin(), revision, int(monotonic() // 300))
    return _xml_response(request, body)


def sitemap_guides(request: Request) -> Response:
    build = _other_guide_xml if request.url.path.endswith("-2.xml") else _guide_xml
    return _cached_sitemap(request, build, "guides.json")


def _other_guide_xml(origin: str) -> str:
    return _guide_xml(origin, second=True)


def _guide_xml(origin: str, second: bool = False) -> str:
    """Split the six editions across two files to stay below 50,000 URLs per sitemap."""
    manifest = _guides_manifest()
    blocks: List[str] = []
    for work, versions in sorted(manifest.items()):
        for lang, digest in sorted(versions.items()):
            if (lang in {"ja", "ko", "hi"}) != second:
                continue
            count = published_chapters(digest)
            if lang not in locales() or not count:
                continue
            loc = absolute_discover_url(origin, lang, book=work)
            blocks.append(
                f"  <url>\n    <loc>{escape(loc)}</loc>\n    <priority>0.95</priority>\n  </url>"
            )
            for idx in range(1, count + 1):
                ch_loc = absolute_discover_url(origin, lang, book=work, lang=lang, read=idx)
                blocks.append(
                    f"  <url>\n    <loc>{escape(ch_loc)}</loc>\n    <priority>0.85</priority>\n  </url>"
                )
    xml = (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        + "\n".join(blocks)
        + "\n</urlset>\n"
    )
    return xml


def sitemap_hubs(request: Request) -> Response:
    return _cached_sitemap(request, _hub_xml, "catalog.json", "books.json")


def _hub_xml(origin: str) -> str:
    """Hub pages sitemap: rankings, 29 topics, and top 300 authors across languages."""
    langs = sorted(locales().keys())
    meta = dataset("catalog.json")
    books = catalog((ROOT / "data/books.json").stat().st_mtime_ns)
    views = ("quarterly", "annual", "ready", "best", "recommended", "rising", "trends", "map")

    urls: List[Tuple[str, str]] = []
    for lang in langs:
        urls.append((absolute_discover_url(origin, lang), "0.9"))
        for view in views:
            urls.append((absolute_discover_url(origin, lang, view=view), "0.8"))
        for topic in meta.get("topics", []):
            urls.append((absolute_discover_url(origin, lang, topic=topic["slug"]), "0.8"))

    author_counts: Counter[str] = Counter()
    for b in books.values():
        for a in b.get("authors", ()):
            author_counts[a] += 1
    for author, count in author_counts.most_common(300):
        if count < 2:
            break
        for lang in ("en", DEFAULT_LANGUAGE, "zh-Hant"):
            urls.append((absolute_discover_url(origin, lang, author=author), "0.65"))

    blocks = [
        f"  <url>\n    <loc>{escape(loc)}</loc>\n    <priority>{prio}</priority>\n  </url>"
        for loc, prio in urls
    ]
    xml = (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        + "\n".join(blocks)
        + "\n</urlset>\n"
    )
    return xml


def sitemap_books(request: Request) -> Response:
    return _cached_sitemap(request, _book_xml, "books.json", "guides.json")


def _book_xml(origin: str) -> str:
    """Tier-1 rich book pages sitemap (focused crawl budget, excluding thin tail books)."""
    books = catalog((ROOT / "data/books.json").stat().st_mtime_ns)
    manifest = _guides_manifest()

    works_by_shard: Dict[str, List[str]] = {}
    for work in books:
        if work not in manifest:
            works_by_shard.setdefault(_book_shard_name(work), []).append(work)

    # Read each shard once, then select eligible works in catalog order.
    indexable_works: set[str] = set()
    for shard, works in works_by_shard.items():
        contexts = _book_shard("context", shard)
        discussions = _book_shard("discussions", shard)
        for work in works:
            bibliography = contexts.get(work, {}).get("bibliography", {})
            if is_book_indexable(books[work], False, bibliography, discussions.get(work, [])):
                indexable_works.add(work)

    selected_ids = islice((work for work in books if work in indexable_works), TIER1_BOOK_SITEMAP_LIMIT)
    blocks: List[str] = []
    for work in selected_ids:
        for lang in ("en", DEFAULT_LANGUAGE, "zh-Hant"):
            loc = absolute_discover_url(origin, lang, book=work)
            blocks.append(
                f"  <url>\n    <loc>{escape(loc)}</loc>\n    <priority>0.7</priority>\n  </url>"
            )
    xml = (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        + "\n".join(blocks)
        + "\n</urlset>\n"
    )
    return xml


def ranking_path():
    path = WEEKLY_OUTPUT.with_name("rankings.json")
    return path if path.is_file() else ROOT / "data/rankings.json"


async def ranking_snapshot(request: Request) -> Response:
    return FileResponse(ranking_path(), headers={"Cache-Control": "no-cache"})


async def weekly_snapshot(request: Request) -> Response:
    path = WEEKLY_OUTPUT if WEEKLY_OUTPUT.is_file() else ROOT / "data/weekly.json"
    return FileResponse(path, headers={"Cache-Control": "no-cache"})


site = Starlette(lifespan=weekly_lifespan, middleware=[Middleware(GZipMiddleware, minimum_size=1024, compresslevel=5)], routes=[
    *native_routes,
    Route("/data/rankings.json", ranking_snapshot, methods=["GET", "HEAD"]),
    Route("/data/weekly.json", weekly_snapshot, methods=["GET", "HEAD"]),
    Route("/sitemap.xml", sitemap_index, methods=["GET", "HEAD"]),
    Route("/sitemap-guides.xml", sitemap_guides, methods=["GET", "HEAD"]),
    Route("/sitemap-guides-2.xml", sitemap_guides, methods=["GET", "HEAD"]),
    Route("/sitemap-hubs.xml", sitemap_hubs, methods=["GET", "HEAD"]),
    Route("/sitemap-books.xml", sitemap_books, methods=["GET", "HEAD"]),
    Route("/", index, methods=["GET", "HEAD"]),
    Mount("/", StaticFiles(directory=ROOT, html=True)),
])
