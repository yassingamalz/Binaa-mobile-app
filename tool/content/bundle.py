#!/usr/bin/env python3
"""Copies the repository's content/ folder (D17) into the app as its
bundled content (apps/benaa_app/assets/content/), until content is
published and synced from the backend (docs/12 §8.5).

Run from the repository root after changing anything in content/:
    python3 tool/content/bundle.py
A test in the app (test/content_bundle_test.dart) fails when the copy and
content/ differ. Prints the asset folders pubspec.yaml must list.
"""
import os, shutil, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "content")
DST = os.path.join(ROOT, "apps", "benaa_app", "assets", "content")
KINDS = (".json", ".mp3", ".png", ".webp", ".m4a")

if os.path.isdir(DST):
    shutil.rmtree(DST)
folders = set()
for top in ("shared", "ar", "en"):
    for dirpath, _, files in os.walk(os.path.join(SRC, top)):
        for f in sorted(files):
            if not f.endswith(KINDS):
                continue
            rel = os.path.relpath(os.path.join(dirpath, f), SRC)
            os.makedirs(os.path.join(DST, os.path.dirname(rel)), exist_ok=True)
            shutil.copy2(os.path.join(SRC, rel), os.path.join(DST, rel))
            folders.add(os.path.dirname(rel))
for d in sorted(folders):
    print(f"    - assets/content/{d}/")
