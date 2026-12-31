#!/usr/bin/env python3
"""Build the offline iOS runtime and stage only the licensed files LanRead uses."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import shutil
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[1]
RUNTIME = "dfd1c3c88297c190f69ca6b7f7b3431373a211fa"  # NeuTTS 2.1.0
MODEL = "0d00c58515ae2063ef41a9781a64005a0bab6ed0"
FILES = {
    "neutts-backbone-q8_0.gguf": "03385d49ed39ff33cb560cb996b4d687c2bd504d9f9cc4bc1e829ee6deb7c119",
    "neutts-decoder-q8_0.gguf": "3d08dd4dc9ba827b15aa14dc6e3f84bf5fee78d72f4e70ceb204090025bdc72d",
    "LICENSE": "bd94b97b12bd2f5f70a2d54b51e74a4a9cc057f18684f51492b51f2a8fef2fe9",
    "THIRD_PARTY_NOTICES.md": "2de9fcd01bab616fcd49dd545659d0e69a95f0823d5e7b6d6376a074983fc32c",
    "licenses/Apache-2.0.txt": "cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30",
}


def run(*args, **kwargs):
    subprocess.run(args, check=True, **kwargs)


def model_files(work):
    folder = work / "model"
    folder.mkdir(exist_ok=True)
    for name, expected in FILES.items():
        path = folder / name
        path.parent.mkdir(exist_ok=True)
        if path.is_file() and hashlib.sha256(path.read_bytes()).hexdigest() == expected:
            continue
        token = os.environ.get("HF_TOKEN")
        if not token:
            home = Path(os.environ.get("HF_HOME", Path.home() / ".cache/huggingface"))
            saved = Path(os.environ.get("HF_TOKEN_PATH", home / "token"))
            if saved.is_file():
                token = saved.read_text().strip()
        if not token:
            raise SystemExit("Accept https://huggingface.co/neuphonic/neutts-mini-1 and run hf auth login first.")
        print(f"Downloading {name}", flush=True)
        # curl drops the Authorization header on cross-origin redirects. Never pass a token as an argument.
        with tempfile.NamedTemporaryFile(dir=folder) as temp:
            run("curl", "--disable", "--fail", "--silent", "--show-error", "--location", "--retry", "3",
                "--proto", "=https", "--header", "@-", "--output", temp.name,
                f"https://huggingface.co/neuphonic/neutts-mini-1/resolve/{MODEL}/{name}",
                input=f"Authorization: Bearer {token}\n".encode())
            if hashlib.sha256(temp.read()).hexdigest() != expected:
                raise SystemExit(f"Checksum mismatch for {name}")
            shutil.copyfile(temp.name, path)
    return folder


def build_runtime(work):
    source = work / "neutts"
    if not source.exists():
        run("git", "init", "-q", source)
    if not (source / ".git").is_dir():
        raise SystemExit(f"Expected a separate git checkout in {source}. Use a new --work-dir.")
    if subprocess.run(["git", "rev-parse", "--verify", "--quiet", "HEAD"], cwd=source,
                      stdout=subprocess.DEVNULL).returncode != 0:
        run("git", "fetch", "--depth=1", "https://github.com/neuphonic/neutts.git", RUNTIME, cwd=source)
        run("git", "checkout", "--detach", RUNTIME, cwd=source)
    if subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=source).decode().strip() != RUNTIME:
        raise SystemExit(f"Unexpected NeuTTS revision in {source}. Use a new --work-dir.")
    run("git", "submodule", "update", "--init", "--depth=1", cwd=source)
    run("git", "diff", "--exit-code", "--quiet", "HEAD", cwd=source)
    runtime = source / "runtime"
    framework = runtime / "dist/apple/NeuTTS.xcframework"
    def ready(platform, slice_name):
        cache = runtime / f"build-apple/{platform}/CMakeCache.txt"
        flags = cache.read_text().splitlines() if cache.exists() else []
        return (framework / slice_name / "NeuTTS.framework/NeuTTS").is_file() and all(
            setting in flags for setting in [
                "NEUTTS_TELEMETRY_DEFAULT:STRING=-1",
                "NEUTTS_TELEMETRY_URL:STRING=",
                "NEUTTS_JAPANESE:BOOL=OFF",
            ]
        )

    slices = [("ios", "ios-arm64"), ("ios-sim", "ios-arm64-simulator")]
    if not all(ready(*item) for item in slices):
        if not shutil.which("cmake"):
            raise SystemExit("Install CMake 3.21+ before building NeuTTS.")
        # The Japanese dictionary alone is 107 MB. Use the installed iOS voice for Japanese.
        settings = work / "lanread.cmake"
        settings.write_text('set(NEUTTS_JAPANESE OFF CACHE BOOL "Use iOS voice for Japanese" FORCE)\n')
        env = dict(os.environ, NEUTTS_TELEMETRY_URL="", NEUTTS_TELEMETRY_DEFAULT="-1",
                   IOS_MIN="16.0", CMAKE_TOOLCHAIN_FILE=str(settings))
        # ICU runs macOS tools before cross-compiling. Let build_apple.sh select each SDK.
        env.pop("IPHONEOS_DEPLOYMENT_TARGET", None)
        env.pop("SDKROOT", None)
        run(runtime / "scripts/build_apple.sh", "--slices", "ios ios-sim", cwd=runtime, env=env)
        if not all(ready(*item) for item in slices):
            raise SystemExit("NeuTTS build did not produce both offline slices with usage reporting disabled.")
    return source, framework


def stage(source, framework, models, output):
    assets = output / "ReadAloudAssets"
    assets.mkdir()
    for name in FILES:
        (assets / name).parent.mkdir(exist_ok=True)
        shutil.copyfile(models / name, assets / name)
    voices = source / "neutts/voices"
    entries = json.loads((voices / "voices.json").read_text())
    presets = {key: item for key, item in entries.items() if "replaced_by" not in item and item["language"] != "ja"}
    for key in presets:
        shutil.copyfile(voices / f"{key}.mtv", assets / f"{key}.mtv")
    shutil.copyfile(voices / "voices.json", assets / "voices.json")
    shutil.copyfile(voices / "VOICES.md", assets / "VOICES.md")
    shutil.copyfile(source / "THIRD_PARTY_NOTICES.md", assets / "VOICE_NOTICES.md")

    binary = output / framework.name
    shutil.copytree(framework, binary, symlinks=True)
    for folder in binary.glob("*/NeuTTS.framework"):
        # Keep the required API reasons. This build has no usage reporting or tracking domains.
        path = folder / "PrivacyInfo.xcprivacy"
        manifest = plistlib.loads(path.read_bytes())
        manifest.pop("NSPrivacyTrackingDomains", None)
        manifest["NSPrivacyCollectedDataTypes"] = []
        data = plistlib.dumps(manifest).replace(b"<plist version=", b"<!-- Modified by LanRead: telemetry disabled. -->\n<plist version=")
        path.write_bytes(data)
        run("codesign", "--force", "--sign", "-", "--timestamp=none", folder)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build" / f"neutts-{RUNTIME[:8]}")
    work = parser.parse_args().work_dir.resolve()
    work.mkdir(parents=True, exist_ok=True)
    models = model_files(work)
    os.environ.pop("HF_TOKEN", None)
    source, framework = build_runtime(work)
    vendor = ROOT / "Vendor"
    vendor.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=vendor) as temporary:
        staging = Path(temporary) / "NeuTTS"
        staging.mkdir()
        stage(source, framework, models, staging)
        target = vendor / "NeuTTS"
        if target.exists():
            if target.is_symlink() or any(item.name not in {"ReadAloudAssets", framework.name, ".DS_Store"}
                                          for item in target.iterdir()):
                raise SystemExit(f"Unexpected files in {target}. Move them before regenerating.")
            target.rename(Path(temporary) / "previous")
        try:
            staging.rename(target)
        except OSError:
            previous = Path(temporary) / "previous"
            if previous.exists():
                previous.rename(target)
            raise
    print(f"Offline speech resources prepared in {target}")


if __name__ == "__main__":
    main()
