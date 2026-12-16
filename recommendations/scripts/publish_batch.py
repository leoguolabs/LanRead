#!/usr/bin/env python3
"""Validate and publish multiple reading guide JSON files locally or to a remote host."""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

import guide  # noqa: E402
from build_catalog import SITE  # noqa: E402


def main() -> int:
    parser = argparse.ArgumentParser(description="Batch validate and publish LanRead reading guides.")
    parser.add_argument("files", nargs="*", help="Guide JSON files (defaults to all recommendations/guides/*.json)")
    parser.add_argument("--site", default=str(SITE), help="Target discover site directory")
    parser.add_argument("--ssh", help="Optional SSH destination for remote publish")
    parser.add_argument("--remote-project", help="Remote project root when using --ssh")
    parser.add_argument("--dry-run", action="store_true", help="Validate only without publishing")
    args = parser.parse_args()

    paths = [Path(f) for f in args.files] if args.files else sorted((ROOT / "guides").glob("*.json"))
    if not paths:
        print("No guide JSON files found.", file=sys.stderr)
        return 1

    ok = 0
    for path in paths:
        data = json.loads(path.read_bytes())
        guide.validate_for_publication(data)
        if args.dry_run:
            print(f"[VALID] {path.name} ({data['workID']} / {data['language']} / {len(data['chapters'])} ch)")
            ok += 1
            continue
        if args.ssh:
            if not args.remote_project:
                parser.error("--remote-project is required with --ssh")
            digest = guide.publish_remote(path, args.ssh, args.remote_project)
        else:
            digest = guide.publish(data, Path(args.site))
        print(f"[PUBLISHED] {path.name} -> {digest[:12]} ({data['workID']} / {data['language']} / {len(data['chapters'])} ch)")
        ok += 1

    print(f"\nDone: {ok} guide(s) {'validated' if args.dry_run else 'published'}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
