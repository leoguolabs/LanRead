"""Validate and atomically replace the live AI configuration without printing credentials."""

import argparse
import json
import os
from pathlib import Path
import stat
import tempfile

from .ai_provider import AIProvider
from .config import get_settings


def replace_provider(target: Path, source: Path | None, model: str | None) -> AIProvider:
    info = target.lstat()
    if not stat.S_ISREG(info.st_mode) or stat.S_IMODE(info.st_mode) & 0o137:
        raise ValueError("Expected a private file")
    data = json.loads((source or target).read_bytes())
    if model is not None:
        data["model"] = model
    provider = AIProvider.model_validate(data)
    with tempfile.NamedTemporaryFile(dir=target.parent, delete=False) as temp:
        temp_path = Path(temp.name)
        try:
            temp.write((json.dumps(data, ensure_ascii=False, indent=2) + "\n").encode())
            temp.flush()
            os.fchown(temp.fileno(), info.st_uid, info.st_gid)
            os.fchmod(temp.fileno(), stat.S_IMODE(info.st_mode))
            os.fsync(temp.fileno())
            os.replace(temp_path, target)
        finally:
            temp_path.unlink(missing_ok=True)
    return provider


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    changes = parser.add_mutually_exclusive_group(required=True)
    changes.add_argument("--model", help="Change just the current model")
    changes.add_argument("--config", type=Path, help="Private JSON file containing the full provider configuration")
    args = parser.parse_args()
    path = get_settings().ai_provider_file
    if not path:
        parser.error("ISLA_AI_PROVIDER_FILE is required")
    try:
        provider = replace_provider(Path(path), args.config, args.model)
    except (OSError, TypeError, ValueError):
        parser.error("Check file permissions and provider configuration. No changes applied.")
    print(f"{provider.name} ({provider.host}) / {provider.model}")


if __name__ == "__main__":
    main()
