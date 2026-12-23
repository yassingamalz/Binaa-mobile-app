#!/usr/bin/env python3
"""BK-115 asset manifest: writes content/manifest.json (docs/17 §5.2).

Run from the repository root after adding, changing or removing a picture or
an audio file under content/ (Python 3.9+, standard library only):
    python3 tool/content/manifest.py

One entry per asset file under content/shared, content/ar and content/en
(pictures .png/.webp, audio .mp3/.m4a), sorted by `file`:

  file         path relative to content/            (script)
  kind         "image" or "audio"                   (script)
  locale       null for shared/…, else "ar" / "en"  (script)
  bytes        file size                            (script)
  sha256       hex digest of the file               (script)
  widthPx      pictures: width read from the header, else null   (script)
  heightPx     pictures: height read from the header, else null  (script)
  audioOrigin  audio: "recorded" or "tts"; null for pictures     (human)
  origin       where the file comes from, e.g. the asset request (human)
  licence      the licence or the rights note                    (human)
  aiGenerated  true when made by an AI model                     (human)

The script fills the script fields and keeps the human fields of an existing
entry. A new file gets the human fields from SEED when its path is listed
there (the facts of the files that existed when BK-115 was built), else
null: the validator then fails until a person fills them in.

The manifest stays in the repository only: tool/content/bundle.py copies
content/shared, content/ar and content/en into the app, not this file.
"""
from __future__ import annotations

import hashlib
import json
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_CONTENT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "content")

MANIFEST_NAME = "manifest.json"
MANIFEST_FORMAT = 1
TOPS = ("shared", "ar", "en")
IMAGE_KINDS = (".png", ".webp")
AUDIO_KINDS = (".mp3", ".m4a")
AUDIO_ORIGINS = ("recorded", "tts")
SCRIPT_FIELDS = ("file", "kind", "locale", "bytes", "sha256", "widthPx", "heightPx")
HUMAN_FIELDS = ("audioOrigin", "origin", "licence", "aiGenerated")

# --------------------------------------------------------------------------
# Facts of the files that existed when the manifest was introduced (BK-115,
# 2026-12-21). Used only for a file that has no entry yet.

_CODEX_LICENCE = "user-confirmed under ChatGPT account terms (CLAUDE.md §7)"
_TTS_LICENCE = "generated under the user's Gemini API account terms; shipping terms unverified (D64)"


def _codex(ar: str) -> dict:
    return {
        "audioOrigin": None,
        "origin": f"Codex CLI image generation (D73), {ar}; 512 px WebP of the 1024 px original (BK-117)",
        "licence": _CODEX_LICENCE,
        "aiGenerated": True,
    }


_TTS = {
    "audioOrigin": "tts",
    "origin": "Gemini API text-to-speech (D64), instruction voice for drafts",
    "licence": _TTS_LICENCE,
    "aiGenerated": True,
}

# Question words (BK-119): same voices and terms, another use.
_TTS_WORDS = {**_TTS, "origin": "Gemini API text-to-speech (D64), question voice for drafts (BK-119)"}

# (path prefix, file names or None for every file under the prefix, fields)
SEED: tuple[tuple[str, frozenset[str] | None, dict], ...] = (
    ("shared/images/fruit/", None, _codex("AR-028")),
    ("shared/images/animals/", frozenset({"cat.webp", "dog.webp", "fish.webp", "bird.webp", "rabbit.webp", "cow.webp"}), _codex("AR-028")),
    ("shared/images/animals/", frozenset({"lion.webp", "elephant.webp", "turtle.webp", "butterfly.webp"}), _codex("AR-029")),
    ("shared/images/emotions/", None, _codex("AR-030")),
    ("shared/images/social/", None, _codex("AR-038")),
    ("shared/images/clothes/", None, _codex("AR-031")),
    ("shared/images/household/", frozenset({"bed.webp", "chair.webp", "cup.webp", "lamp.webp", "spoon.webp", "toothbrush.webp"}), _codex("AR-032")),
    ("shared/images/food/", frozenset({"bread.webp", "carrot.webp", "cheese.webp", "egg.webp", "milk.webp", "tomato.webp"}), _codex("AR-033")),
    ("shared/images/vehicles/", frozenset({"airplane.webp", "bicycle.webp", "boat.webp", "bus.webp", "car.webp", "train.webp"}), _codex("AR-034")),
    ("shared/images/animals/", frozenset({"bee.webp"}), _codex("AR-040")),
    ("shared/images/animals/", frozenset({"crocodile.webp", "giraffe.webp", "polar_bear.webp", "shark.webp", "sheep.webp", "tiger.webp", "wolf.webp"}), _codex("AR-039")),
    ("shared/images/birds/", frozenset({"duck.webp", "falcon.webp", "goose.webp", "hen.webp", "hoopoe.webp", "owl.webp", "parrot.webp", "pelican.webp", "penguin.webp", "pigeon.webp"}), _codex("AR-039")),
    ("shared/images/animal_parts/", frozenset({"beak_duck.webp", "beak_falcon.webp", "beak_hoopoe.webp", "beak_pelican.webp", "part_fins.webp", "part_long_ears.webp", "part_shell.webp", "part_trunk.webp", "part_wings.webp"}), _codex("AR-039")),
    ("shared/images/food/", frozenset({"honey.webp"}), _codex("AR-040")),
    ("shared/images/food/", frozenset({"bone.webp", "fish.webp", "grass.webp", "leaves.webp", "meat.webp", "seeds.webp"}), _codex("AR-039")),
    ("shared/images/places/", frozenset({"kennel.webp", "nest.webp", "barn.webp", "fishbowl.webp", "jungle.webp", "sea.webp", "ice.webp", "mountain.webp"}), _codex("AR-039")),
    ("shared/images/places/", frozenset({"apple_tree.webp", "bathroom.webp", "bedroom.webp", "kitchen.webp", "rails.webp", "road.webp", "sign_electric.webp", "sign_not_electric.webp", "sky.webp", "water.webp"}), _codex("AR-040")),
    ("shared/images/vehicles/", frozenset({"balloon.webp", "helicopter.webp", "metro.webp", "ship.webp", "submarine.webp", "truck.webp"}), _codex("AR-040")),
    ("shared/images/parts/", frozenset({"anchor.webp", "car_door.webp", "plane_tail.webp", "sail.webp", "steering_wheel.webp", "wing.webp"}), _codex("AR-040")),
    ("shared/images/household/", frozenset({"bathtub.webp", "broom.webp", "charger.webp", "comb.webp", "cooker.webp", "door.webp", "dustpan.webp", "fan.webp", "fridge.webp", "iron.webp", "key.webp", "mobile.webp", "notebook.webp", "pen.webp", "pillow.webp", "plate.webp", "pot.webp", "remote.webp", "shampoo.webp", "soap.webp", "sofa.webp", "toothpaste.webp", "towel.webp", "tv.webp", "wardrobe.webp", "washbasin.webp", "washing_machine.webp"}), _codex("AR-040")),
    ("shared/images/relations/", frozenset({"creased_shirt.webp", "dark_room.webp", "dirty_floor.webp", "dirty_hand.webp", "messy_hair.webp", "soup.webp", "teeth.webp", "wet_hand.webp"}), _codex("AR-040")),
    ("ar/audio/instr/", None, _TTS),
    ("en/audio/instr/", None, _TTS),
    ("ar/audio/words/", None, _TTS_WORDS),
    ("en/audio/words/", None, _TTS_WORDS),
)


def seed_fields(file: str) -> dict:
    for prefix, names, fields in SEED:
        if file.startswith(prefix) and "/" not in file[len(prefix):]:
            if names is None or file[len(prefix):] in names:
                return dict(fields)
    return {k: None for k in HUMAN_FIELDS}


# --------------------------------------------------------------------------
# Files


def is_asset(name: str) -> bool:
    return name.lower().endswith(IMAGE_KINDS + AUDIO_KINDS)


def asset_files(content: str) -> list[str]:
    """Asset files under content/shared, ar, en: paths relative to content/, "/" separators."""
    out = []
    for top in TOPS:
        for dirpath, _, files in os.walk(os.path.join(content, top)):
            for f in files:
                if is_asset(f):
                    out.append(os.path.relpath(os.path.join(dirpath, f), content).replace(os.sep, "/"))
    return sorted(out)


def image_size(path: str) -> tuple[int, int] | None:
    """Width and height from a PNG or WebP header (VP8, VP8L, VP8X); None when unreadable."""
    try:
        with open(path, "rb") as f:
            head = f.read(64)
    except OSError:
        return None
    if head.startswith(b"\x89PNG\r\n\x1a\n") and len(head) >= 24 and head[12:16] == b"IHDR":
        return struct.unpack(">II", head[16:24])
    if head[:4] == b"RIFF" and head[8:12] == b"WEBP" and len(head) >= 30:
        chunk = head[12:16]
        if chunk == b"VP8X":
            w = int.from_bytes(head[24:27], "little") + 1
            h = int.from_bytes(head[27:30], "little") + 1
            return w, h
        if chunk == b"VP8 " and head[23:26] == b"\x9d\x01\x2a":
            w, h = struct.unpack("<HH", head[26:30])
            return w & 0x3FFF, h & 0x3FFF
        if chunk == b"VP8L" and head[20] == 0x2F:
            bits = int.from_bytes(head[21:25], "little")
            return (bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1
    return None


def sha256_of(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 16), b""):
            h.update(block)
    return h.hexdigest()


def computed_fields(content: str, file: str) -> dict:
    path = os.path.join(content, *file.split("/"))
    image = file.lower().endswith(IMAGE_KINDS)
    size = image_size(path) if image else None
    top = file.split("/", 1)[0]
    return {
        "file": file,
        "kind": "image" if image else "audio",
        "locale": None if top == "shared" else top,
        "bytes": os.path.getsize(path),
        "sha256": sha256_of(path),
        "widthPx": size[0] if size else None,
        "heightPx": size[1] if size else None,
    }


# --------------------------------------------------------------------------
# Manifest


def manifest_path(content: str) -> str:
    return os.path.join(content, MANIFEST_NAME)


def load(content: str) -> dict | None:
    """The manifest as JSON, or None when the file does not exist. Raises on invalid JSON."""
    path = manifest_path(content)
    if not os.path.isfile(path):
        return None
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def entries_by_file(manifest: dict | None) -> dict[str, dict]:
    out: dict[str, dict] = {}
    if isinstance(manifest, dict) and isinstance(manifest.get("assets"), list):
        for e in manifest["assets"]:
            if isinstance(e, dict) and isinstance(e.get("file"), str):
                out.setdefault(e["file"], e)
    return out


def build(content: str, old: dict | None) -> dict:
    known = entries_by_file(old)
    assets = []
    for file in asset_files(content):
        entry = computed_fields(content, file)
        prev = known.get(file)
        human = {k: prev.get(k) for k in HUMAN_FIELDS} if prev else seed_fields(file)
        if entry["kind"] == "image":
            human["audioOrigin"] = None
        entry.update(human)
        assets.append(entry)
    return {
        "manifestFormat": MANIFEST_FORMAT,
        "generatedBy": "tool/content/manifest.py (BK-115); origin, licence, aiGenerated and audioOrigin are written by people and kept",
        "assets": assets,
    }


def dumps(manifest: dict) -> str:
    return json.dumps(manifest, ensure_ascii=False, indent=2, sort_keys=True) + "\n"


def write(content: str) -> dict:
    manifest = build(content, load(content))
    with open(manifest_path(content), "w", encoding="utf-8", newline="\n") as f:
        f.write(dumps(manifest))
    return manifest


def main(argv: list[str] | None = None) -> int:
    import argparse

    ap = argparse.ArgumentParser(description="Write content/manifest.json (BK-115).")
    ap.add_argument("--content-root", default=DEFAULT_CONTENT, help="content folder (default: this checkout's content/)")
    args = ap.parse_args(argv)
    manifest = write(args.content_root)
    missing = [e["file"] for e in manifest["assets"] if any(e.get(k) is None for k in ("origin", "licence", "aiGenerated"))
               or (e["kind"] == "audio" and e.get("audioOrigin") is None)]
    print(f"{manifest_path(args.content_root)}: {len(manifest['assets'])} asset(s).")
    for f in missing:
        print(f"  fill in origin, licence, aiGenerated (and audioOrigin for audio): {f}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
