#!/usr/bin/env python3
"""Check LanRead's source and packaged privacy declarations before distribution."""

import argparse
import plistlib
import re
import sys
from pathlib import Path
from xml.parsers.expat import ExpatError


SOURCE = Path(__file__).resolve().parents[1] / "Isla Reader/PrivacyInfo.xcprivacy"
DOMAIN_LABEL = re.compile(r"[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?")


def read_plist(path):
    try:
        with path.open("rb") as stream:
            value = plistlib.load(stream)
    except (OSError, plistlib.InvalidFileException, ExpatError, ValueError) as error:
        raise ValueError(f"{path} is missing or unreadable ({error})") from error
    if not isinstance(value, dict):
        raise ValueError(f"{path} must contain a dictionary")
    return value


def check_tracking(manifest):
    # TN3181. For a nontracking manifest, omit the domain key entirely.
    tracking = manifest.get("NSPrivacyTracking", False)
    if not isinstance(tracking, bool):
        raise ValueError("NSPrivacyTracking must be a Boolean")
    if not tracking:
        if "NSPrivacyTrackingDomains" in manifest:
            raise ValueError("omit NSPrivacyTrackingDomains when tracking is off, even if empty")
        return

    domains = manifest.get("NSPrivacyTrackingDomains")
    if not isinstance(domains, list) or not domains:
        raise ValueError("NSPrivacyTracking=true requires a nonempty NSPrivacyTrackingDomains array")
    for domain in domains:
        if not isinstance(domain, str) or len(domain) > 253 or "." not in domain:
            raise ValueError(f"invalid tracking domain {domain!r}")
        labels = domain.split(".")
        if labels[-1].isdigit() or not all(DOMAIN_LABEL.fullmatch(label) for label in labels):
            raise ValueError(f"expected a bare DNS name for tracking domain {domain!r}")


def check_entries(manifest, key, item_key, list_key):
    entries = manifest.get(key, [])
    if not isinstance(entries, list):
        raise ValueError(f"{key} must be an array")
    for index, entry in enumerate(entries):
        if not isinstance(entry, dict):
            raise ValueError(f"{key}[{index}] must be a dictionary")
        name = entry.get(item_key)
        if not isinstance(name, str) or not name.strip():
            raise ValueError(f"{key}[{index}] requires {item_key}")
        values = entry.get(list_key)
        if not isinstance(values, list) or not values:
            raise ValueError(f"{name} requires a nonempty {list_key} array")
        if not all(isinstance(value, str) and value.strip() for value in values):
            raise ValueError(f"{list_key} requires nonempty strings")
        if key == "NSPrivacyCollectedDataTypes":
            for flag in ("NSPrivacyCollectedDataTypeLinked", "NSPrivacyCollectedDataTypeTracking"):
                if not isinstance(entry.get(flag), bool):
                    raise ValueError(f"{name} requires a Boolean {flag}")


def check_manifest(path):
    manifest = read_plist(path)
    try:
        check_tracking(manifest)
        check_entries(manifest, "NSPrivacyAccessedAPITypes", "NSPrivacyAccessedAPIType",
                      "NSPrivacyAccessedAPITypeReasons")
        check_entries(manifest, "NSPrivacyCollectedDataTypes", "NSPrivacyCollectedDataType",
                      "NSPrivacyCollectedDataTypePurposes")
    except ValueError as error:
        raise ValueError(f"{path}: {error}") from error
    print(f"Checked {path}")
    return manifest


def check_app(app, expected):
    if check_manifest(app / SOURCE.name) != expected:
        raise ValueError(f"{app} privacy manifest differs from the source")
    for path in sorted(app.rglob("*.xcprivacy")):
        if path != app / SOURCE.name:
            check_manifest(path)

    info = read_plist(app / "Info.plist")
    for sdk in ("GoogleMobileAds", "UserMessagingPlatform"):
        framework = app / "Frameworks" / f"{sdk}.framework"
        if framework.exists() and not (framework / SOURCE.name).is_file():
            raise ValueError(f"{framework} is missing its privacy manifest")
    if not info.get("NSUserTrackingUsageDescription", "").strip():
        raise ValueError("LanRead requires a nonempty NSUserTrackingUsageDescription")
    for extension in (app / "PlugIns").glob("*.appex"):
        extension_info = read_plist(extension / "Info.plist")
        for key in ("CFBundleVersion", "CFBundleShortVersionString"):
            if not info.get(key) or info[key] != extension_info.get(key):
                raise ValueError(f"{extension.name} and LanRead have different {key} values")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--app", type=Path, help="also verify the built .app and embedded SDKs")
    args = parser.parse_args()
    try:
        source_manifest = check_manifest(SOURCE)
        if args.app:
            check_app(args.app, source_manifest)
    except ValueError as error:
        sys.exit(f"error: {error}")
