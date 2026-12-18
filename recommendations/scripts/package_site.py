"""Package the standalone site, its publishing tools and integrity checks."""
import argparse
import gzip
import hashlib
import io
from pathlib import Path
import tarfile

from build_catalog import ROOT, SITE

REPO = ROOT.parent
QUICKSTART = """# 澜阅书单

解压后可在此目录运行静态版本，再打开 http://127.0.0.1:8762/ 。

    python3 -m http.server 8762 --bind 127.0.0.1 --directory server/app/static/discover

为 App 提供 Discover 网络接口或为搜索引擎提供可抓取的书页，请启动独立服务。

    cd server
    uv run --frozen --no-install-project uvicorn app.discovery:site --host 127.0.0.1 --port 8762

本地模型生成和发布导读的命令见 [操作说明](recommendations/README.md)。压缩包内的 SHA256SUMS 可用于校验文件。
"""


def package(target):
    sources = [
        REPO / "LICENSE", REPO / "server/pyproject.toml", REPO / "server/uv.lock",
        REPO / "server/app/__init__.py", REPO / "server/app/discovery.py", REPO / "server/app/discovery_api.py",
        REPO / "server/app/weekly.py", REPO / "server/app/weekly_schedule.py",
        ROOT / "README.md", ROOT / "editions.json", *ROOT.glob("AWS-sizing.md"),
        *ROOT.glob("guides/*.json"), *ROOT.glob("scripts/*.py"), *ROOT.glob("snapshots/*.jsonl"),
        *(p for p in SITE.rglob("*") if p.is_file() and not p.name.startswith(".")),
    ]
    target.parent.mkdir(parents=True, exist_ok=True)
    checks = []

    def add(archive, name, contents):
        info = tarfile.TarInfo("LanRead-Discover/" + name)
        info.size = len(contents)
        info.mode = 0o644
        archive.addfile(info, io.BytesIO(contents))

    with target.open("wb") as out, gzip.GzipFile(filename="", fileobj=out, mode="wb", mtime=0) as compressed:
        with tarfile.open(fileobj=compressed, mode="w|") as archive:
            for file in sorted(sources):
                name = file.relative_to(REPO).as_posix()
                contents = file.read_bytes()
                checks.append(f"{hashlib.sha256(contents).hexdigest()}  {name}")
                add(archive, name, contents)
            readme = QUICKSTART.encode()
            add(archive, "README.md", readme)
            checks.append(f"{hashlib.sha256(readme).hexdigest()}  README.md")
            add(archive, "SHA256SUMS", ("\n".join(checks) + "\n").encode())
    print(f"{target}  {target.stat().st_size:,} bytes  sha256 {hashlib.sha256(target.read_bytes()).hexdigest()}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=REPO / "build/LanRead-Discover.tar.gz")
    package(parser.parse_args().output)
