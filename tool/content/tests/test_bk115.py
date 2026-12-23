"""Tests of the BK-115 checks: asset manifest, TTS only in drafts, asset
budget per activity, version bump against a git ref.

Run from the repository root:
    python3 -m unittest discover -s tool/content/tests -v
"""
from __future__ import annotations

import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))

import manifest  # noqa: E402
import validate as v  # noqa: E402
from test_validate import ODD, REPO, SET, Fixture, has, run  # noqa: E402

MANIFEST = "content/manifest.json"


def _load(path: str):
    with open(path, encoding="utf-8") as f:
        return json.load(f)

AUDIO = "en/audio/instr/instr_odd_one_out.mp3"


class ManifestOfTheRepository(unittest.TestCase):
    def test_every_asset_has_the_recorded_facts(self):
        content = os.path.join(REPO, "content")
        entries = manifest.entries_by_file(manifest.load(content))
        self.assertEqual(sorted(entries), manifest.asset_files(content))
        for f, e in entries.items():
            self.assertIs(e["aiGenerated"], True, f)
            if e["kind"] == "image":
                self.assertRegex(e["origin"], r"^Codex CLI image generation \(D73\), AR-0(2[89]|3[0-4]|3[89]|40)", f)
                self.assertIn("ChatGPT account terms", e["licence"], f)
                self.assertEqual((e["widthPx"], e["heightPx"]), (512, 512), f)
            else:
                self.assertEqual(e["audioOrigin"], "tts", f)

    def test_animals_come_from_two_requests(self):
        self.assertIn("AR-028", manifest.seed_fields("shared/images/animals/cat.webp")["origin"])
        self.assertIn("AR-029", manifest.seed_fields("shared/images/animals/lion.webp")["origin"])
        self.assertIsNone(manifest.seed_fields("shared/images/animals/zebra.webp")["origin"])

    def test_not_copied_into_the_app(self):
        self.assertFalse(os.path.exists(os.path.join(REPO, v.APP_COPY, "manifest.json")))


class ImageSize(unittest.TestCase):
    def size_of(self, data: bytes):
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(data)
        self.addCleanup(os.remove, f.name)
        return manifest.image_size(f.name)

    def test_png(self):
        data = b"\x89PNG\r\n\x1a\n" + struct.pack(">I", 13) + b"IHDR" + struct.pack(">II", 640, 480) + b"\x08\x06\x00\x00\x00"
        self.assertEqual(self.size_of(data), (640, 480))

    def test_webp_vp8x(self):
        data = b"RIFF\x00\x00\x00\x00WEBPVP8X" + b"\x0a\x00\x00\x00" + b"\x10\x00\x00\x00" + (511).to_bytes(3, "little") + (255).to_bytes(3, "little")
        self.assertEqual(self.size_of(data), (512, 256))

    def test_webp_vp8(self):
        data = b"RIFF\x00\x00\x00\x00WEBPVP8 " + b"\x00\x00\x00\x00" + b"\x00\x00\x00" + b"\x9d\x01\x2a" + struct.pack("<HH", 300, 200) + b"\x00" * 8
        self.assertEqual(self.size_of(data), (300, 200))

    def test_webp_vp8l(self):
        bits = (99 & 0x3FFF) | ((49 & 0x3FFF) << 14)
        data = b"RIFF\x00\x00\x00\x00WEBPVP8L" + b"\x00\x00\x00\x00" + b"\x2f" + bits.to_bytes(4, "little") + b"\x00" * 8
        self.assertEqual(self.size_of(data), (100, 50))

    def test_unreadable(self):
        self.assertIsNone(self.size_of(b"RIFF\x00\x00\x00\x00WEBP"))


class ManifestChecks(Fixture):
    def manifest_json(self):
        with open(os.path.join(self.root, MANIFEST), encoding="utf-8") as f:
            return json.load(f)

    def save_manifest(self, data):
        with open(os.path.join(self.root, MANIFEST), "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False, indent=2)

    def edit_entry(self, file: str, change):
        data = self.manifest_json()
        for e in data["assets"]:
            if e["file"] == file:
                change(e)
        self.save_manifest(data)

    def write_bytes(self, rel: str, data: bytes):
        for copy in (False, True):
            p = self.path(rel, copy)
            os.makedirs(os.path.dirname(p), exist_ok=True)
            with open(p, "wb") as f:
                f.write(data)

    def test_fixture_is_clean(self):
        self.assertEqual([str(f) for f in run(self.root).errors], [])

    def test_missing_manifest(self):
        os.remove(os.path.join(self.root, MANIFEST))
        self.assertOnlyErrors(run(self.root), (MANIFEST, "", "missing"))

    def test_file_without_entry(self):
        self.write_bytes("shared/images/animals/zebra.webp", b"RIFF\x00\x00\x00\x00WEBP")
        self.assertOnlyErrors(run(self.root), (MANIFEST, "assets", "no entry for content/shared/images/animals/zebra.webp"))

    def test_new_file_without_seed_needs_human_fields(self):
        self.write_bytes("shared/images/animals/zebra.webp", b"RIFF\x00\x00\x00\x00WEBP")
        manifest.write(os.path.join(self.root, "content"))
        report = run(self.root)
        self.assertTrue(all(f.file == MANIFEST and "zebra.webp" in f.message for f in report.errors))
        self.assertEqual({f.field.rsplit(".", 1)[1] for f in report.errors}, {"origin", "licence", "aiGenerated"})

    def test_entry_without_file(self):
        data = self.manifest_json()
        data["assets"].append(dict(data["assets"][0], file="shared/images/animals/ghost.webp"))
        self.save_manifest(data)
        report = run(self.root)
        self.assertOnlyErrors(report, (MANIFEST, f"assets[{len(data['assets']) - 1}].file", "no file content/shared/images/animals/ghost.webp"))

    def test_sha_and_bytes_must_match(self):
        with open(self.path(AUDIO), "ab") as f:
            f.write(b"x")
        shutil.copy(self.path(AUDIO), self.path(AUDIO, copy=True))
        report = run(self.root)
        fields = sorted(f.field.rsplit(".", 1)[1] for f in report.errors)
        self.assertEqual(fields, ["bytes", "sha256"], [str(f) for f in report.errors])

    def test_human_fields_required(self):
        def drop(e):
            e["origin"] = ""
            e["licence"] = None
            e["aiGenerated"] = "yes"
            e["audioOrigin"] = None
        self.edit_entry(AUDIO, drop)
        report = run(self.root)
        fields = sorted(f.field.rsplit(".", 1)[1] for f in report.errors)
        self.assertEqual(fields, ["aiGenerated", "audioOrigin", "licence", "origin"], [str(f) for f in report.errors])

    def test_picture_has_no_audio_origin(self):
        self.edit_entry("shared/images/animals/cat.webp", lambda e: e.update(audioOrigin="tts"))
        report = run(self.root)
        self.assertEqual(len(report.errors), 1)
        self.assertIn("must be null for a picture", report.errors[0].message)

    def test_regenerating_keeps_human_fields(self):
        self.edit_entry(AUDIO, lambda e: e.update(origin="Recording session REC-en-001", audioOrigin="recorded", aiGenerated=False))
        with open(self.path(AUDIO), "ab") as f:
            f.write(b"x")
        shutil.copy(self.path(AUDIO), self.path(AUDIO, copy=True))
        manifest.write(os.path.join(self.root, "content"))
        entry = manifest.entries_by_file(self.manifest_json())[AUDIO]
        self.assertEqual((entry["origin"], entry["audioOrigin"], entry["aiGenerated"]), ("Recording session REC-en-001", "recorded", False))
        self.assertEqual(entry["bytes"], os.path.getsize(self.path(AUDIO)))
        self.assertEqual([str(f) for f in run(self.root).errors], [])


class TtsOnlyInDraft(Fixture):
    def approve(self, status="approved"):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a["review"].update(status=status, approvedBy="Reviewer X", date="2026-12-21"))

    def test_tts_instruction_in_an_approved_activity(self):
        self.approve()
        report = run(self.root)
        self.assertTrue(report.errors)
        self.assertTrue(all(f.file.endswith(f"{ODD}.json") and f.field == "review.status" and "uses TTS audio" in f.message for f in report.errors))
        self.assertTrue(any("en/audio/instr/instr_odd_one_out.mp3" in f.message for f in report.errors))

    def test_in_review_is_refused_too(self):
        self.approve("in_review")
        self.assertTrue(has(run(self.root), "error", f"{ODD}.json", "review.status", "uses TTS audio"))

    def test_recorded_audio_may_be_approved(self):
        self.approve()
        data = _load(os.path.join(self.root, MANIFEST))
        for e in data["assets"]:
            if e["kind"] == "audio":
                e["audioOrigin"] = "recorded"
        with open(os.path.join(self.root, MANIFEST), "w", encoding="utf-8") as f:
            json.dump(data, f)
        self.assertEqual([str(f) for f in run(self.root).errors], [])

    def test_item_audio_counts(self):
        self.edit(
            "shared/activities/ACT-MEMORY_FRUIT-0001.json",
            lambda a: a["review"].update(status="approved", approvedBy="Reviewer X", date="2026-12-21"),
        )
        def add_audio(s):
            for item in s["items"]:
                if item["tags"].get("group") == "fruit":
                    item["audio"] = {"ar": "ar/audio/instr/instr_sort_color.mp3"}
        self.edit("shared/content-sets/CS-OBJECTS-01.json", add_audio)
        report = run(self.root)
        self.assertTrue(has(report, "error", "ACT-MEMORY_FRUIT-0001.json", "review.status", "ar/audio/instr/instr_sort_color.mp3"))


class Budget(Fixture):
    def test_activity_over_budget(self):
        with mock.patch.object(v, "BUDGET_BYTES_PER_ACTIVITY", 50_000):
            report = run(self.root)
        self.assertTrue(has(report, "error", f"{ODD}.json", "", "more than the budget of 50000 bytes"))

    def test_selection_follows_item_tags(self):
        a = _load(self.path("shared/activities/ACT-ODD_OBJECT-0002.json"))
        s = _load(self.path("shared/content-sets/CS-OBJECTS-01.json"))
        files = v.activity_assets(a, s)
        pictures = [f for f in files if "/images/" in f]
        self.assertEqual(len(pictures), 12)  # kind food: 6 fruits + 6 other food
        self.assertTrue(all(f.startswith(("shared/images/fruit/", "shared/images/food/")) for f in pictures))
        voices = sorted(set(files) - set(pictures))  # the instruction (BK-119)
        self.assertEqual(voices, sorted(f"{f}.mp3" for f in (
            "ar/audio/instr/instr_odd_one_out", "ar/audio/instr/instr_odd_one_out_girl", "en/audio/instr/instr_odd_one_out")))

    def test_instruction_audio_of_declared_locales_only(self):
        a = _load(self.path(f"shared/activities/{ODD}.json"))
        a["locales"] = ["ar"]
        files = v.activity_assets(a, None)
        self.assertTrue(files)
        self.assertTrue(all(f.startswith("ar/") for f in files))

    def test_repository_fits(self):
        validator = v.Validator(REPO)
        validator.run()
        self.assertLessEqual(max(validator.activity_bytes.values()), v.BUDGET_BYTES_PER_ACTIVITY)


def _git(root: str, *args: str) -> None:
    subprocess.run(
        ["git", "-C", root, "-c", "user.name=test", "-c", "user.email=test@example.invalid",
         "-c", "core.autocrlf=false", "-c", "commit.gpgsign=false", *args],
        check=True, capture_output=True,
    )


@unittest.skipIf(shutil.which("git") is None, "git is not installed")
class VersionBump(Fixture):
    def setUp(self):
        super().setUp()
        _git(self.root, "init", "-q")
        _git(self.root, "add", "content")
        _git(self.root, "commit", "-q", "-m", "base")

    def validate(self, base="HEAD"):
        return v.Validator(self.root, base=base).run()

    def test_unchanged(self):
        report = self.validate()
        self.assertEqual([str(f) for f in report.errors], [])
        self.assertTrue(any("version check against HEAD" in n for n in report.notes))

    def test_text_changed_without_bump(self):
        self.edit(f"en/activities/{ODD}.json", lambda t: t.update(title="New title"))
        self.assertOnlyErrors(self.validate(), (f"shared/activities/{ODD}.json", "version", f"en/activities/{ODD}.json changed compared with HEAD"))

    def test_config_changed_with_bump(self):
        def change(a):
            a["questionCount"] = a["questionCount"] + 1
            a["version"] += 1
        self.edit(f"shared/activities/{ODD}.json", change)
        self.assertEqual([str(f) for f in self.validate().errors], [])

    def test_content_set_changed_without_bump(self):
        self.edit(f"ar/content-sets/{SET}.json", lambda t: t.update(shape_star_blue="نجمة"))
        self.assertOnlyErrors(self.validate(), (f"shared/content-sets/{SET}.json", "version", "must be greater than 1"))

    def test_new_activity_is_fine(self):
        for top in ("shared", "ar", "en"):
            src = self.path(f"{top}/activities/{ODD}.json")
            data = _load(src)
            if top == "shared":
                data["activityId"] = "ACT-ODD_SHAPE-0999"
            self.write(f"{top}/activities/ACT-ODD_SHAPE-0999.json", data)
        self.assertEqual([str(f) for f in self.validate().errors], [])

    def test_unknown_base(self):
        self.assertOnlyErrors(self.validate("no-such-ref"), ("content", "", "no such git commit"))

    def test_without_base_is_skipped(self):
        report = v.Validator(self.root).run()
        self.assertTrue(any("version check skipped" in n for n in report.notes))


class VersionBumpWithoutGit(Fixture):
    def test_not_a_checkout_is_skipped(self):
        with mock.patch.object(v._Git, "__init__", lambda self, content: setattr(self, "error", "git is not available")):
            report = v.Validator(self.root, base="origin/main").run()
        self.assertEqual([str(f) for f in report.errors], [])
        self.assertTrue(any("version check skipped: git is not available" in n for n in report.notes))


if __name__ == "__main__":
    unittest.main()
