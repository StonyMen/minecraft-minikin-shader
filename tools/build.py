#!/usr/bin/env python3
"""Build a distributable shaderpack zip.

Iris looks for a shaders/ folder at the archive root. Zipping the repository
folder itself puts the pack one level too deep and the pack never loads, so this
writes shaders/ as the only entry, from the repository root.

Run from anywhere:  python tools/build.py
Output:             dist/minikin.zip
"""

from __future__ import annotations

import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SHADERS = ROOT / "shaders"
OUTPUT = ROOT / "dist" / "minikin.zip"


def main() -> int:
    if not (SHADERS / "shader.h").exists():
        print(f"error: {SHADERS} does not look like a shaderpack")
        return 1

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    if OUTPUT.exists():
        OUTPUT.unlink()

    count = 0
    with zipfile.ZipFile(OUTPUT, "w", zipfile.ZIP_DEFLATED) as archive:
        for path in sorted(SHADERS.rglob("*")):
            if path.is_file():
                archive.write(path, path.relative_to(ROOT).as_posix())
                count += 1

    print(f"{OUTPUT.relative_to(ROOT)}: {count} files, {OUTPUT.stat().st_size // 1024} KiB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
