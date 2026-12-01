#!/usr/bin/env python3
"""Static checks that work on any OS (including macOS, where GTK is absent)."""

import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent

PYTHON_FILES = [
    ROOT / "overlay/usr/local/bin/slate-shell",
    ROOT / "overlay/usr/local/lib/slate/uri.py",
    ROOT / "tests/test_uri.py",
    ROOT / "tools/lint.py",
]


def check_python():
    failed = False
    for path in PYTHON_FILES:
        try:
            source = path.read_text(encoding="utf-8")
            compile(source, str(path), "exec")
        except SyntaxError as exc:
            failed = True
            print(f"FAIL {path}:{exc.lineno}: {exc.msg}")
        else:
            print(f"ok   {path.relative_to(ROOT)}")
    return not failed


def main():
    if not check_python():
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
