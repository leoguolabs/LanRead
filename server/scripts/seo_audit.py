#!/usr/bin/env python3
"""Live Technical SEO Baseline Audit for LanRead (lanread.top)."""

from __future__ import annotations

import argparse
import concurrent.futures
import gzip
import json
import re
import sys
import time
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
from datetime import datetime, timezone


def fetch(url: str, method: str = "GET", timeout: int = 12) -> tuple[int, dict, str, float]:
    req = urllib.request.Request(
        url,
        method=method,
        headers={
            "User-Agent": "LanRead-SEO-Audit/1.0 (+https://lanread.top)",
            "Accept-Encoding": "gzip",
        },
    )
    t0 = time.perf_counter()
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read() if method == "GET" else b""
            if raw and resp.headers.get("Content-Encoding") == "gzip":
                raw = gzip.decompress(raw)
            body = raw.decode("utf-8", "ignore") if raw else ""
            elapsed_ms = round((time.perf_counter() - t0) * 1000, 1)
            return resp.status, dict(resp.headers.items()), body, elapsed_ms
    except urllib.error.HTTPError as exc:
        elapsed_ms = round((time.perf_counter() - t0) * 1000, 1)
        return exc.code, dict(exc.headers.items()), "", elapsed_ms
    except Exception as exc:
        elapsed_ms = round((time.perf_counter() - t0) * 1000, 1)
        return 0, {"error": str(exc)}, "", elapsed_ms


def audit_site(base_url: str) -> dict:
    origin = base_url.rstrip("/")
    report: dict = {
        "audited_at": datetime.now(timezone.utc).isoformat(),
        "base_url": origin,
        "crawl_infra": {},
        "pages": [],
    }

    # 1. robots.txt
    r_status, _, r_body, r_ms = fetch(f"{origin}/robots.txt")
    report["crawl_infra"]["robots_txt"] = {
        "status": r_status,
        "ttfb_ms": r_ms,
        "has_sitemap": "Sitemap:" in r_body,
    }

    # 2. sitemap.xml & sitemap-index.xml & discover/sitemap.xml
    for sm_key, sm_path in (
        ("sitemap_xml", "/sitemap.xml"),
        ("sitemap_index_xml", "/sitemap-index.xml"),
        ("discover_sitemap_xml", "/discover/sitemap.xml"),
    ):
        s_status, _, s_body, s_ms = fetch(f"{origin}{sm_path}")
        url_count = 0
        if s_status == 200:
            try:
                root = ET.fromstring(s_body)
                ns = {"sm": "http://www.sitemaps.org/schemas/sitemap/0.9"}
                url_count = len(root.findall("sm:url/sm:loc", ns)) or len(root.findall("sm:sitemap/sm:loc", ns))
            except ET.ParseError:
                url_count = -1
        report["crawl_infra"][sm_key] = {
            "status": s_status,
            "ttfb_ms": s_ms,
            "url_count": url_count,
            "has_hreflang": 'hreflang="x-default"' in s_body,
        }

    # 3. Core pages (main + discover)
    paths = [
        "/",
        "/zh/",
        "/zh-hant/",
        "/ja/",
        "/ko/",
        "/hi/",
        "/changelog.html",
        "/support.html",
        "/privacy",
        "/terms",
        "/discover/",
        "/discover/?ui=en",
        "/discover/?ui=en&book=OL3267304W",
        "/discover/?ui=zh-Hans&book=OL3267304W&read=1",
        "/discover/?ui=zh-Hant&book=OL3267304W&read=1",
        "/discover/?ui=en&topic=programming",
    ]
    def _audit_page(path: str) -> dict:
        url = f"{origin}{path}"
        status, headers, body, ms = fetch(url, "GET")
        head_status, _, _, _ = fetch(url, "HEAD")
        title = re.findall(r"<title[^>]*>(.*?)</title>", body, re.S)
        desc = re.findall(r'<meta[^>]+name=["\']description["\'][^>]+content=["\']([^"\']*)["\']', body)
        robots = re.findall(r'<meta[^>]+name=["\']robots["\'][^>]+content=["\']([^"\']*)["\']', body)
        canonical = re.findall(r'<link[^>]+rel=["\']canonical["\'][^>]+href=["\']([^"\']+)["\']', body)
        hreflangs = re.findall(r'hreflang=["\']([^"\']+)["\']', body)
        abs_hreflang = all(
            href.startswith("https://")
            for href in re.findall(r'<link[^>]+rel=["\']alternate["\'][^>]+hreflang=["\'][^"\']+["\'][^>]+href=["\']([^"\']+)["\']', body)
        )
        og_image = re.findall(r'property=["\']og:image["\']', body)
        json_ld = re.findall(r'application/ld\+json', body)
        cache_control = headers.get("Cache-Control") or headers.get("cache-control") or ""
        return {
            "path": path,
            "status": status,
            "head_status": head_status,
            "ttfb_ms": ms,
            "cache_control": cache_control,
            "title": title[0].strip() if title else "",
            "description_len": len(desc[0].strip()) if desc else 0,
            "robots": robots[0] if robots else "",
            "canonical": canonical[0] if canonical else "",
            "hreflang_count": len(hreflangs),
            "abs_hreflang": abs_hreflang,
            "has_og_image": bool(og_image),
            "has_json_ld": bool(json_ld),
            "has_js_redirect": "location.replace" in body,
        }

    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        report["pages"] = list(pool.map(_audit_page, paths))

    return report


def main() -> int:
    parser = argparse.ArgumentParser(description="Audit LanRead technical SEO baseline.")
    parser.add_argument("--base-url", default="https://lanread.top", help="Site base URL")
    parser.add_argument("--json", action="store_true", help="Print raw JSON output")
    args = parser.parse_args()

    result = audit_site(args.base_url)
    if args.json:
        print(json.dumps(result, ensure_ascii=False, indent=2))
        return 0

    print(f"LanRead Technical SEO Audit — {result['base_url']} ({result['audited_at']})")
    print("-" * 78)
    r = result["crawl_infra"]["robots_txt"]
    s = result["crawl_infra"]["sitemap_xml"]
    si = result["crawl_infra"]["sitemap_index_xml"]
    ds = result["crawl_infra"]["discover_sitemap_xml"]
    print(f"robots.txt          : HTTP {r['status']} ({r['ttfb_ms']}ms) | sitemap_ref={r['has_sitemap']}")
    print(f"sitemap.xml         : HTTP {s['status']} ({s['ttfb_ms']}ms) | urls={s['url_count']} | hreflang={s['has_hreflang']}")
    print(f"sitemap-index.xml   : HTTP {si['status']} ({si['ttfb_ms']}ms) | children={si['url_count']}")
    print(f"discover/sitemap.xml: HTTP {ds['status']} ({ds['ttfb_ms']}ms) | children={ds['url_count']}")
    print("-" * 78)
    for p in result["pages"]:
        print(
            f"{p['path']:<42} GET={p['status']} HEAD={p['head_status']} "
            f"TTFB={p['ttfb_ms']:>6}ms canonical={bool(p['canonical'])} "
            f"hreflang={p['hreflang_count']}(abs={p['abs_hreflang']}) og={p['has_og_image']} "
            f"ld={p['has_json_ld']} desc={p['description_len']}"
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
