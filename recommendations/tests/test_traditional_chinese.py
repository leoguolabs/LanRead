"""Regression checks for the optional OpenCC catalog build step."""
from importlib.util import find_spec
import json
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
from guide import free_guide_footer, traditional_draft
from traditional_chinese import add_guide_title, taiwan_text


class GuideTitleTest(unittest.TestCase):
    def test_adds_missing_translations_and_preserves_other_search_names(self):
        book = {"title": "The Time Machine"}
        add_guide_title(book, "時間機器")
        self.assertEqual(book, {"title": "The Time Machine", "zhHant": "時間機器"})

        book = {"title": "Nineteen Eighty-Four", "zhHant": "1984", "aliases": ["Orwell"]}
        for _ in range(2):
            add_guide_title(book, "一九八四")
        self.assertEqual(book["zhHant"], "1984")
        self.assertEqual(book["aliases"], ["Orwell", "一九八四"])

        book = {"title": "Effective Java"}
        add_guide_title(book, "Effective Java")
        self.assertEqual(book, {"title": "Effective Java"})

        book = {"title": "C++ Primer"}
        add_guide_title(book, "C++ Primer（第五版）")
        self.assertEqual(book, {"title": "C++ Primer", "aliases": ["C++ Primer（第五版）"]})


@unittest.skipUnless(find_spec("opencc"), "Install the catalog build dependency OpenCC==1.4.2")
class TraditionalChineseTest(unittest.TestCase):
    def test_preserves_prose_and_uses_taiwan_technical_terms(self):
        self.assertEqual(taiwan_text("法律程序、交往对象、黑洞质量、生活质量"),
                         "法律程序、交往對象、黑洞質量、生活品質")
        self.assertEqual(taiwan_text("写进程序、对象、接口、布尔值、内存、用户界面", ["programming"]),
                         "寫進程式、物件、介面、布林值、記憶體、使用者介面")
        self.assertEqual(taiwan_text("源代码、国家代码、股票代码、霍比特人、和平进程", ["programming"]),
                         "原始碼、國家代碼、股票代號、哈比人、和平進程")
        self.assertEqual(taiwan_text("带宽、数据包、消息队列、网络协议", ["systems"]),
                         "頻寬、封包、訊息佇列、網路協定")

    def test_word_boundaries_and_classifiers(self):
        self.assertEqual(taiwan_text("要是只看见一只猫，别只顾着跑。"),
                         "要是只看見一隻貓，別只顧著跑。")
        self.assertEqual(taiwan_text("外面包了一层，里面包含新鲜面包。"),
                         "外面包了一層，裡面包含新鮮麵包。")
        self.assertEqual(taiwan_text("回形针、土豆、出租车、十公里"),
                         "迴紋針、馬鈴薯、計程車、十公里")

    def test_draft_keeps_attribution_and_keyword_pairs(self):
        source = json.loads((ROOT / "guides/snow-crash.zh-Hans.json").read_bytes())
        draft = traditional_draft(source, ["fiction"])
        self.assertEqual((source["language"], draft["language"]), ("zh-Hans", "zh-Hant"))
        self.assertEqual(source["workID"], draft["workID"])
        for guide in (source, draft):
            footer = free_guide_footer(guide["workID"], guide["language"])
            self.assertTrue(guide["summary"].endswith("\n\n" + footer))
        self.assertEqual(len(source["chapters"]), len(draft["chapters"]))
        for original, localized in zip(source["chapters"], draft["chapters"]):
            self.assertEqual(original["estimatedMinutes"], localized["estimatedMinutes"])
            self.assertEqual(set(localized["keywords"]), set(localized["keywordExplanations"]))


if __name__ == "__main__":
    unittest.main()
