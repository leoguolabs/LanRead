#!/bin/sh
set -eu

# Inspect exactly what Xcode archived, including the manifests shipped by SDKs.
if [ "${CI_XCODEBUILD_ACTION-}" = archive ] && [ "${CI_XCODEBUILD_EXIT_CODE-0}" = 0 ]; then
    repo_root="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
    app="${CI_ARCHIVE_PATH:?Missing Xcode archive}/Products/Applications/LanRead.app"
    /usr/bin/python3 "$repo_root/scripts/check-privacy-manifests.py" --app "$app"
fi
