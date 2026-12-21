"""Gate G3 (BK-060, docs/12 §8.5): a new activity for an existing preset,
shipped as JSON only, is validated and published as a bundle.

The fictional activity lives in tool/content/fixtures/g3/content/ (an overlay
of content/). The test copies content/, adds the overlay, validates, publishes
and compares the result with the committed fixtures, which the Dart G3 test
and the SQL test read:
  tool/content/fixtures/g3/bundles/ACT-ODD_OBJECT-0901@1.json
  backend/supabase/tests/fixtures/g3_bundle.sql
When content/ (pictures, manifest, CS-OBJECTS-01) or the overlay changes,
regenerate both from the repository root and commit them:
    python3 tool/content/publish.py --regenerate-g3

Run from the repository root:
    python3 -m unittest discover -s tool/content/tests -v
"""
from __future__ import annotations

import contextlib
import hashlib
import io
import json
import os
import shutil
import sys
import tempfile
import unittest
import unittest.mock

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
sys.path.insert(0, TOOL)

import publish  # noqa: E402
import validate as v  # noqa: E402

REGENERATE = "python3 tool/content/publish.py --regenerate-g3"


def _read_lf(path: str) -> bytes:
    """Committed text files may be checked out with CRLF (core.autocrlf on Windows)."""
    with open(path, "rb") as f:
        return f.read().replace(b"\r\n", b"\n")


def _cli(*args: str) -> int:
    with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
        return publish.main(list(args))


class G3Publish(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.mkdtemp(prefix="g3-")
        cls.content = publish.g3_content(cls.tmp)
        cls.report = v.Validator(publish.REPO, content=cls.content, app_copy=False).run()
        cls.out = os.path.join(cls.tmp, "out")
        cls.bundle_path, cls.sql_path = publish.build_g3(cls.out)
        with open(cls.bundle_path, encoding="utf-8") as f:
            cls.bundle = json.load(f)

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.tmp, ignore_errors=True)

    def test_overlay_is_valid_content(self):
        self.assertEqual([str(f) for f in self.report.errors], [])

    def test_overlay_adds_only_json(self):
        for dirpath, _, files in os.walk(publish.G3_OVERLAY):
            for f in files:
                self.assertTrue(f.endswith(".json"), os.path.join(dirpath, f))
        self.assertFalse(os.path.exists(os.path.join(publish.REPO, "content", "shared", "activities", publish.G3_ACTIVITY + ".json")))

    def test_bundle_matches_the_committed_fixture(self):
        committed = os.path.join(publish.G3_BUNDLES, os.path.basename(self.bundle_path))
        self.assertTrue(os.path.isfile(committed), f"missing {committed}: run {REGENERATE}")
        self.assertEqual(_read_lf(self.bundle_path), _read_lf(committed), f"G3 bundle changed: run {REGENERATE}")

    def test_sql_matches_the_committed_fixture(self):
        self.assertTrue(os.path.isfile(publish.G3_SQL), f"missing {publish.G3_SQL}: run {REGENERATE}")
        self.assertEqual(_read_lf(self.sql_path), _read_lf(publish.G3_SQL), f"G3 SQL changed: run {REGENERATE}")

    def test_only_this_bundle_in_the_fixture_folder(self):
        names = sorted(n for n in os.listdir(publish.G3_BUNDLES) if n.endswith(".json"))
        self.assertEqual(names, [f"{publish.G3_ACTIVITY}@1.json"])

    def test_bundle_shape(self):
        b = self.bundle
        self.assertEqual(b["bundleFormat"], 1)
        self.assertEqual((b["activityId"], b["version"]), (publish.G3_ACTIVITY, 1))
        self.assertEqual(b["activity"]["engineId"], "ENG.ODD_ONE_OUT")
        self.assertEqual(b["activity"]["review"]["status"], "approved")
        self.assertEqual(b["contentSet"]["contentSetId"], "CS-OBJECTS-01")
        self.assertEqual(sorted(b["texts"]), ["ar", "en"])
        for loc in ("ar", "en"):
            self.assertIn("instruction", b["texts"][loc]["activity"])
            self.assertIn("fruit_apple", b["texts"][loc]["contentSet"])
        canonical = json.dumps(b["activity"], ensure_ascii=False, sort_keys=True, separators=(",", ":"))
        self.assertEqual(b["configSha256"], hashlib.sha256(canonical.encode("utf-8")).hexdigest())

    def test_assets_and_storage_copies(self):
        files = [a["file"] for a in self.bundle["assets"]]
        self.assertEqual(files, sorted(files))
        self.assertEqual(len(files), len(self.bundle["contentSet"]["items"]))  # no itemTags: every picture
        for a in self.bundle["assets"]:
            self.assertEqual((a["kind"], a["locale"], a["audioOrigin"], a["aiGenerated"]), ("image", None, None, True))
            self.assertEqual(a["storagePath"], f"global/{a['sha256']}.webp")
            copy = os.path.join(self.out, "storage", *a["storagePath"].split("/"))
            with open(copy, "rb") as f:
                data = f.read()
            self.assertEqual((len(data), hashlib.sha256(data).hexdigest()), (a["bytes"], a["sha256"]))

    def test_sql_reads_back_as_the_bundle(self):
        with open(self.sql_path, encoding="utf-8") as f:
            lines = f.read().splitlines()
        self.assertTrue(lines[0].startswith("-- "))
        prefix = "\\set g3_bundle '"
        self.assertTrue(lines[1].startswith(prefix) and lines[1].endswith("'"))
        self.assertEqual(len(lines), 2)
        body = lines[1][len(prefix):-1].replace("''", "'").replace("\\\\", "\\")
        self.assertEqual(json.loads(body), self.bundle)

    def test_sql_escapes_quotes_and_backslashes(self):
        text = publish.sql_text({"activityId": "A", "version": 1, "x": "it's a \\ path"}, "v")
        self.assertIn("\\set v '{\"activityId\":\"A\",\"version\":1,\"x\":\"it''s a \\\\\\\\ path\"}'", text)


class Refusals(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="g3-refuse-")
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)
        self.content = publish.g3_content(self.tmp)
        self.act = os.path.join(self.content, "shared", "activities", publish.G3_ACTIVITY + ".json")

    def edit(self, change):
        with open(self.act, encoding="utf-8") as f:
            a = json.load(f)
        change(a)
        with open(self.act, "w", encoding="utf-8") as f:
            json.dump(a, f, ensure_ascii=False, indent=2)

    def publish(self):
        return publish.publish(publish.G3_ACTIVITY, self.content, os.path.join(self.tmp, "out"))

    def test_draft_is_refused(self):
        self.edit(lambda a: a["review"].update(status="draft"))
        with self.assertRaisesRegex(publish.Refused, 'review.status "draft"'):
            self.publish()
        self.assertEqual(_cli(publish.G3_ACTIVITY, "--content-root", self.content, "--out", os.path.join(self.tmp, "out")), 1)
        self.assertFalse(os.path.exists(os.path.join(self.tmp, "out", "bundles")))

    def test_in_review_is_refused(self):
        self.edit(lambda a: a["review"].update(status="in_review"))
        with self.assertRaisesRegex(publish.Refused, "only \"approved\""):
            self.publish()

    def test_tts_audio_is_refused(self):
        self.edit(lambda a: a["instructions"]["ar"].update(audio="ar/audio/instr/instr_odd_one_out.mp3"))
        with self.assertRaisesRegex(publish.Refused, "TTS audio"):
            self.publish()

    def test_tts_check_of_the_builder_itself(self):
        """Defence in depth: the builder refuses TTS even when the validator would not run it."""
        self.edit(lambda a: a["instructions"]["ar"].update(audio="ar/audio/instr/instr_odd_one_out.mp3"))
        real_run = v.Validator.run

        def run_without_tts_check(validator):
            report = real_run(validator)
            report.findings = [f for f in report.findings if "uses TTS audio" not in f.message]
            return report

        with unittest.mock.patch.object(v.Validator, "run", run_without_tts_check):
            with self.assertRaisesRegex(publish.Refused, r"uses TTS audio \(ar/audio/instr/instr_odd_one_out.mp3\)"):
                self.publish()

    def test_validator_error_is_refused(self):
        self.edit(lambda a: a["engineParams"].update(itemsPerTrial=9))
        with self.assertRaisesRegex(publish.Refused, "engineParams.itemsPerTrial"):
            self.publish()

    def test_unknown_activity(self):
        with self.assertRaisesRegex(publish.Refused, "no activity ACT-NONE-0001"):
            publish.publish("ACT-NONE-0001", self.content, os.path.join(self.tmp, "out"))

if __name__ == "__main__":
    unittest.main()
