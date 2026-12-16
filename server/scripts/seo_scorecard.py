"""Compare English Search Console Web performance CSV ZIP exports, one per property."""

import argparse
import csv
from collections import Counter
from datetime import date, datetime, timedelta
from zoneinfo import ZoneInfo
from io import TextIOWrapper
from pathlib import Path
from urllib.parse import parse_qs, urlsplit
from zipfile import ZipFile


def read_table(archive, filename):
    with archive.open(filename + ".csv") as stream:
        return list(csv.DictReader(TextIOWrapper(stream, encoding="utf-8-sig", newline="")))


def group(url):
    page = urlsplit(url)
    params = parse_qs(page.query)
    for key in ("read", "book", "author", "topic"):
        if key in params:
            return key
    if "/tools/" in page.path:
        return "tools"
    return "other"


def metrics(rows):
    clicks = sum(int(row["Clicks"]) for row in rows)
    impressions = sum(int(row["Impressions"]) for row in rows)
    ctr = f"{clicks / impressions:.2%}" if impressions else "—"
    return f"{clicks:,} 点击 / {impressions:,} 展示 / CTR {ctr}"


def report_cohorts(pages, cohort):
    """Keep each locale separate and never impute missing URLs as zero clicks."""
    with cohort.open(encoding="utf-8-sig", newline="") as stream:
        members = list(csv.DictReader(stream))
    by_url = {row["Top pages"]: row for row in pages}
    print(f"\n### {cohort.stem} · 本次导出覆盖的页面")
    if len(pages) >= 1000:
        print("页面表可能被截断，不能据缺失行判断零展示")
    for language in sorted({row["language"] for row in members}):
        for group_name in ("pilot", "control"):
            urls = {row["url"] for row in members
                    if row["group"] == group_name and row["language"] == language}
            subset = [by_url[url] for url in sorted(urls) if url in by_url]
            count = sum(int(row["Impressions"]) for row in subset)
            weight = sum(float(row["Position"]) * int(row["Impressions"]) for row in subset)
            position = f"{weight / count:.2f}" if count else "—"
            print(f"- {language} {group_name} · {len(subset)}/{len(urls)} 页有记录 · "
                  f"{metrics(subset)} · 加权排名 {position}")
    print("仅作描述性比较，需核对观察期、展示量和排名变化")


def report(path, cohort=None):
    with ZipFile(path) as archive:
        if "Table.csv" in archive.namelist() and "Pages.csv" not in archive.namelist():
            rows = read_table(archive, "Table")
            urls = {row["URL"] for row in rows}
            print(f"\n## {path.stem} · 索引问题导出样本 {len(urls)} 个网址")
            for name, count in Counter(group(url) for url in urls).most_common():
                print(f"- {name} · {count}")
            return
        days = sorted(read_table(archive, "Chart"), key=lambda row: row["Date"])
        pages = read_table(archive, "Pages")
        queries = read_table(archive, "Queries")
        filters = read_table(archive, "Filters")
    print(f"\n## {path.stem}")
    print(" · ".join(row["Filter"] + " " + row["Value"] for row in filters))
    if not days:
        print("没有日数据")
        return
    dates = [date.fromisoformat(row["Date"]) for row in days]
    if any(b - a != timedelta(days=1) for a, b in zip(dates, dates[1:])):
        raise ValueError("日期重复或不连续，请检查导出范围")
    print(f"{dates[0]} 至 {dates[-1]} 共 {len(days)} 天，{metrics(days)}")
    if len(days) >= 28:
        print("最近 28 天", metrics(days[-28:]))
    else:
        print("不足 28 天，暂不判定百倍目标")
    if len(days) >= 56:
        print("前 28 天", metrics(days[-56:-28]))
    if len(days) >= 14:
        print("前 7 天", metrics(days[-14:-7]), "最近 7 天", metrics(days[-7:]))
    if cohort:
        report_cohorts(pages, cohort)
    if not pages and not queries:
        return
    print("\n按页面分组，覆盖整个导出期，页面展示合计可能与站点汇总不同")
    for name, count in Counter(group(row["Top pages"]) for row in pages).most_common():
        subset = [row for row in pages if group(row["Top pages"]) == name]
        print(f"- {name} · {count} 个网址 · {metrics(subset)}")
    print("\n零点击且展示 ≥ 10 的查询，按展示排序")
    for row in sorted(queries, key=lambda row: int(row["Impressions"]), reverse=True):
        if int(row["Clicks"]) == 0 and int(row["Impressions"]) >= 10:
            print(f'- {row["Top queries"]} · {row["Impressions"]} 展示 · 平均排名 {row["Position"]}')


# First day present in both original property exports. Keep fixed as exports roll forward.
BASELINE_START = date(2026, 12, 14)
WINDOW = timedelta(days=28)
PROPERTIES = ("isla-reader.top", "lanread.top")


def property_clicks(path, domain):
    with ZipFile(path) as archive:
        filters = read_table(archive, "Filters")
        pages = read_table(archive, "Pages")
        chart = read_table(archive, "Chart")
    search_types = [row["Value"] for row in filters if row["Filter"] == "Search type"]
    if search_types not in (["Web (text-based)"], ["Web"]) or any(
        row["Filter"] not in {"Search type", "Date"} for row in filters
    ):
        raise ValueError(f"{path.name} 请导出未叠加筛选的 Web 报表")
    if any(urlsplit(row["Top pages"]).hostname != domain for row in pages):
        raise ValueError(f"{path.name} 页面域名与 {domain} 不符")
    clicks = {}
    for row in chart:
        day = date.fromisoformat(row["Date"])
        value = int(row["Clicks"])
        if day in clicks or value < 0 or value > int(row["Impressions"]):
            raise ValueError(f"{path.name} 的 {day} 数据异常或重复")
        clicks[day] = value
    if not pages and any(clicks.values()):
        raise ValueError(f"{path.name} 有点击但没有页面行，无法确认域名")
    return clicks


def growth_report(paths, through):
    if len(paths) != 2 or paths[0].samefile(paths[1]):
        raise ValueError("需要两份不同的报表，依次为 isla-reader.top 和 lanread.top")
    if through >= datetime.now(ZoneInfo("America/Los_Angeles")).date():
        raise ValueError("不能使用尚未结束的太平洋日期")
    series = [property_clicks(path, domain) for domain, path in zip(PROPERTIES, paths)]
    print("# Google 双域名点击验收")
    print(f"\n截至 {through}，按太平洋日期计算。数据完整性以导出时确认的结算日为准。")
    common = set(series[0]) & set(series[1])
    print(f"自 {BASELINE_START} 起两站共有 {sum(BASELINE_START <= day <= through for day in common)} 个日报日期。")

    def period(label, start):
        days = [start + timedelta(days=i) for i in range(WINDOW.days)]
        missing = [day for day in days if day > through or day not in common]
        if missing:
            print(f"- {label} {start} 至 {days[-1]} · 缺 {len(missing)} 天，首个缺失日 {missing[0]}")
            return None
        old, new = (sum(values[day] for day in days) for values in series)
        print(f"- {label} {start} 至 {days[-1]} · 旧域 {old}，新域 {new}，共 {old + new} 次点击")
        return old + new

    baseline = period("基线", BASELINE_START)
    if baseline is None:
        print("基线不完整，无法验证百倍增长。700 次仍为暂定挑战目标。")
        return
    end = through + timedelta(days=1)
    if end < BASELINE_START + 3 * WINDOW:
        earliest = BASELINE_START + 3 * WINDOW - timedelta(days=1)
        print(f"两个独立观察期最早于 {earliest} 结束。")
        if end >= BASELINE_START + 2 * WINDOW:
            period("最近 28 天", end - WINDOW)
        return
    first = period("前 28 天", end - 2 * WINDOW)
    second = period("最近 28 天", end - WINDOW)
    if first is None or second is None:
        print("观察期不完整，不能判定。")
    elif baseline == 0:
        print("基线为零，只报告绝对点击次数。")
    else:
        target = baseline * 100
        print(f"每期门槛 {target} 次。两期分别为基线的 {first / baseline:.2f} 倍和 {second / baseline:.2f} 倍。")
        if first >= target and second >= target:
            print("两个完整观察期均达到基线的 100 倍。")
        else:
            print("尚未连续两期达到 100 倍。")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exports", nargs="+", type=Path)
    parser.add_argument("--cohort", type=Path, help="CSV with group, language and url columns")
    parser.add_argument("--growth-through", type=date.fromisoformat,
                        help="Last finalized Pacific date. Supply old and new property exports in that order.")
    args = parser.parse_args()
    if args.growth_through:
        if args.cohort:
            parser.error("Use full-property data for growth checks, without --cohort")
        growth_report(args.exports, args.growth_through)
    else:
        for export in args.exports:
            report(export, args.cohort)
