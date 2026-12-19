#!/usr/bin/env python3
"""Copy content/ into the dashboard's assets for the activity preview (BK-069, BK-062).

Copies every .json, .png and .webp file under content/{shared,ar,en} to
apps/dashboard/assets/content/, removes copies whose source is gone, and
rewrites the asset folder list in apps/dashboard/pubspec.yaml between the
markers. No audio: the preview is silent (D77).

Usage: python tool/bundle_content.py
"""
from __future__ import annotations

import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "content"
DST = ROOT / "apps" / "dashboard" / "assets" / "content"
PUBSPEC = ROOT / "apps" / "dashboard" / "pubspec.yaml"
TOPS = ("shared", "ar", "en")
EXTS = (".json", ".png", ".webp")
BEGIN = "    # BEGIN bundled content (tool/bundle_content.py)"
END = "    # END bundled content"


def files(root: Path) -> set[Path]:
    out: set[Path] = set()
    for top in TOPS:
        base = root / top
        if base.is_dir():
            out |= {p.relative_to(root) for p in base.rglob("*") if p.is_file() and p.suffix in EXTS}
    return out


def main() -> None:
    want = files(SRC)
    have = files(DST) if DST.is_dir() else set()
    for rel in sorted(have - want):
        (DST / rel).unlink()
    for rel in sorted(want):
        target = DST / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(SRC / rel, target)
    # Remove empty folders left behind.
    for d in sorted((p for p in DST.rglob("*") if p.is_dir()), reverse=True):
        if not any(d.iterdir()):
            d.rmdir()
    dirs = sorted({("assets/content/" + rel.parent.as_posix() + "/") for rel in want})
    text = PUBSPEC.read_text(encoding="utf-8")
    if BEGIN not in text or END not in text:
        raise SystemExit(f"markers not found in {PUBSPEC}")
    head, rest = text.split(BEGIN, 1)
    _, tail = rest.split(END, 1)
    block = "\n".join(f"    - {d}" for d in dirs)
    PUBSPEC.write_text(f"{head}{BEGIN}\n{block}\n{END}{tail}", encoding="utf-8", newline="\n")
    print(f"{len(want)} files, {len(dirs)} folders")


if __name__ == "__main__":
    main()
