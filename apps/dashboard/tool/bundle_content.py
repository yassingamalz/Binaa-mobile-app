#!/usr/bin/env python3
"""Copies the activities, content sets, texts and pictures of content/
(D17) into the dashboard as assets/content/, for the preview of W05 and
W10 (FR-LIB-05). Audio is left out: the preview is silent [Suggestion].

Run from the repository root after changing anything in content/:
    python3 apps/dashboard/tool/bundle_content.py
test/bk069_library_test.dart fails when the copy and content/ differ.
"""
import os, shutil

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
SRC = os.path.join(ROOT, "content")
DST = os.path.join(os.path.dirname(HERE), "assets", "content")
KINDS = (".json", ".png", ".webp")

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
            folders.add(os.path.dirname(rel).replace(os.sep, "/"))
for d in sorted(folders):
    print(f"    - assets/content/{d}/")
