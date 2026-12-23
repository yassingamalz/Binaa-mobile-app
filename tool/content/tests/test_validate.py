"""Tests of tool/content/validate.py (BK-053).

Run from the repository root:
    python3 -m unittest discover -s tool/content/tests -v

Each test copies the repository's content, the app copy, the app
pubspec and the two docs the validator reads into a temporary folder,
breaks one rule and checks the exact finding. The drift tests read the
Dart sources so the Python copy of the rules cannot silently fall behind.
"""
from __future__ import annotations

import ast
import contextlib
import io
import json
import os
import re
import shutil
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL))
sys.path.insert(0, TOOL)

import manifest  # noqa: E402
import validate as v  # noqa: E402

ODD = "ACT-ODD_SHAPE-0001"
EMOTION = "ACT-EMOTION_FACE-0001"
MEMORY = "ACT-MEMORY_SHAPE-0001"
SORT = "ACT-SORT_COLOR-0001"
SET = "CS-SHAPES-01"


def run(root: str) -> v.Report:
    return v.Validator(root).run()


def cli(*args: str) -> int:
    with contextlib.redirect_stdout(io.StringIO()):
        return v.main(list(args))


def has(report: v.Report, level: str, file_end: str, fld: str, text: str) -> bool:
    return any(
        f.level == level and f.file.endswith(file_end) and f.field == fld and text in f.message
        for f in report.findings
    )


class RepositoryContent(unittest.TestCase):
    def test_current_content_has_no_errors(self):
        report = run(REPO)
        self.assertEqual([str(f) for f in report.errors], [])

    def test_cli_exit_code_zero(self):
        self.assertEqual(cli("--root", REPO, "--quiet-warnings"), 0)


STUB_IMAGES = {".png": b"\x89PNG\r\n\x1a\n", ".webp": b"RIFF\x00\x00\x00\x00WEBP"}


class Fixture(unittest.TestCase):
    """A temporary copy of the parts of the repository the validator reads."""

    def setUp(self):
        self.root = tempfile.mkdtemp(prefix="bk053-")
        self.addCleanup(shutil.rmtree, self.root, ignore_errors=True)
        # Pictures are most of the 11 MB: keep one (cat.webp) for the image tests.
        def skip_images(d, names):
            if os.path.basename(os.path.dirname(d)) == "images" or os.path.basename(d) == "images":
                return [n for n in names if n.endswith(v.IMAGE_KINDS) and n != "cat.webp"]
            return []
        shutil.copytree(os.path.join(REPO, "content"), os.path.join(self.root, "content"), ignore=skip_images)
        shutil.copytree(os.path.join(REPO, v.APP_COPY), os.path.join(self.root, v.APP_COPY), ignore=skip_images)
        # Skipped pictures become tiny files with a valid signature, so references still resolve.
        for top in ("content", v.APP_COPY):
            for dirpath, _, files in os.walk(os.path.join(REPO, top)):
                for n in files:
                    dst = os.path.join(self.root, os.path.relpath(os.path.join(dirpath, n), REPO))
                    if n.endswith(v.IMAGE_KINDS) and not os.path.exists(dst):
                        with open(dst, "wb") as f:
                            f.write(STUB_IMAGES[os.path.splitext(n)[1]])
        # The stubs change bytes and sha256: rebuild the manifest (BK-115), keeping its human fields.
        manifest.write(os.path.join(self.root, "content"))
        shutil.copy(os.path.join(REPO, v.APP_PUBSPEC), os.path.join(self.root, v.APP_PUBSPEC))
        os.makedirs(os.path.join(self.root, "docs"))
        for doc in (v.TAXONOMY_DOC, v.CATALOG_DOC):
            shutil.copy(os.path.join(REPO, doc), os.path.join(self.root, doc))

    # Edit both content/ and the app copy, so only the intended rule fails.
    def path(self, rel: str, copy: bool = False) -> str:
        base = os.path.join(self.root, v.APP_COPY) if copy else os.path.join(self.root, "content")
        return os.path.join(base, *rel.split("/"))

    def read(self, rel: str):
        with open(self.path(rel), encoding="utf-8") as f:
            return json.load(f)

    def write(self, rel: str, data, raw: str | None = None):
        text = raw if raw is not None else json.dumps(data, ensure_ascii=False, indent=2)
        for copy in (False, True):
            p = self.path(rel, copy)
            os.makedirs(os.path.dirname(p), exist_ok=True)
            with open(p, "w", encoding="utf-8") as f:
                f.write(text)

    def remove(self, rel: str):
        for copy in (False, True):
            os.remove(self.path(rel, copy))
        if manifest.is_asset(rel):
            manifest.write(os.path.join(self.root, "content"))  # only the intended rule fails

    def edit(self, rel: str, change):
        data = self.read(rel)
        change(data)
        self.write(rel, data)

    def assertOnlyErrors(self, report: v.Report, *expected: tuple[str, str, str]):
        for file_end, fld, text in expected:
            self.assertTrue(
                has(report, "error", file_end, fld, text),
                f"missing error {file_end} {fld} {text!r}; got {[str(f) for f in report.findings]}",
            )
        self.assertEqual(len(report.errors), len(expected), [str(f) for f in report.errors])


class JsonAndSchema(Fixture):
    def test_invalid_json(self):
        self.write(f"shared/activities/{ODD}.json", None, raw='{"schemaVersion": 1,')
        report = run(self.root)
        self.assertTrue(any(f.file.endswith(f"{ODD}.json") and "invalid JSON" in f.message for f in report.errors))

    def test_unknown_field_is_reported_with_its_path(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a["hints"]["trigger"].update(afterWrongAttemps=2))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "hints.trigger.afterWrongAttemps", "unknown field"))

    def test_topic_is_optional_and_from_the_list(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a.pop("topic", None))
        self.assertOnlyErrors(run(self.root))
        self.edit(f"shared/activities/{ODD}.json", lambda a: a.update(topic="animal"))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "topic", ""))

    def test_required_field(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a.pop("engineParams"))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "engineParams", "required"))

    def test_question_count_range(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a.update(questionCount=51))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "questionCount", "must be <= 50"))

    def test_newer_schema_version(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a.update(schemaVersion=2))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "schemaVersion", "schema version 1 at most"))

    def test_review_status_enum(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a["review"].update(status="ok"))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "review.status", "expected one of"))

    def test_item_visual_kind(self):
        self.edit(f"shared/content-sets/{SET}.json", lambda s: s["items"][0]["visual"].update(kind="sticker"))
        self.assertOnlyErrors(run(self.root), (f"{SET}.json", "items[0].visual.kind", 'expected "shape" or "image"'))

    def test_item_colour_enum(self):
        self.edit(f"shared/content-sets/{SET}.json", lambda s: s["items"][0]["visual"].update(color="red"))
        self.assertOnlyErrors(run(self.root), (f"{SET}.json", "items[0].visual.color", "expected one of"))

    def test_locale_text_shape(self):
        self.edit(f"ar/activities/{ODD}.json", lambda t: t.update(instruction={"boy": "اختر"}))
        self.assertOnlyErrors(run(self.root), (f"ar/activities/{ODD}.json", "instruction.girl", "required"))


class IdsAndReferences(Fixture):
    def test_file_name_must_match_id(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a.update(activityId="ACT-ODD_SHAPE-0009"))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "activityId", "differs from the file name"))

    def test_duplicate_item_id(self):
        self.edit(f"shared/content-sets/{SET}.json", lambda s: s["items"][1].update(itemId=s["items"][0]["itemId"]))
        self.assertOnlyErrors(run(self.root), (f"{SET}.json", "items[1].itemId", "duplicate item"))

    def test_unknown_engine(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a.update(engineId="ENG.NOT_THERE"))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "engineId", "unknown engine"))

    def test_catalog_engine_not_in_this_app(self):
        # Every catalog engine has a preset now (BK-084, BK-085): add a
        # future one to the catalog copy.
        catalog = os.path.join(self.root, "docs", "04-game-engine-catalog.md")
        with open(catalog, "a", encoding="utf-8") as f:
            f.write("\n#### 99 · Future engine – `ENG.FUTURE_TEST`\n")
        self.edit(f"shared/activities/{ODD}.json", lambda a: a.update(engineId="ENG.FUTURE_TEST"))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "engineId", "no engine for it"))

    def test_memory_cards_pair_type(self):
        self.edit(f"shared/activities/{MEMORY}.json", lambda a: a["engineParams"].update(pairType="related"))
        self.assertOnlyErrors(run(self.root), (f"{MEMORY}.json", "engineParams.pairType", "only \"identical\""))

    def test_memory_cards_more_pairs_than_items(self):
        self.edit(f"shared/activities/{MEMORY}.json", lambda a: a["contentRef"].update(itemTags={"shape": "circle"}) or a["engineParams"].update(pairCount=8) or a.update(questionCount=8))
        self.assertOnlyErrors(run(self.root), (f"{MEMORY}.json", "engineParams.pairCount", "different items"))

    def test_memory_cards_question_count_not_a_multiple(self):
        self.edit(f"shared/activities/{MEMORY}.json", lambda a: a.update(questionCount=a["engineParams"]["pairCount"] + 1))
        self.assertOnlyErrors(run(self.root), (f"{MEMORY}.json", "questionCount", "multiple of pairCount"))

    def test_emotion_faces_task_mode(self):
        self.edit(f"shared/activities/{EMOTION}.json", lambda a: a["engineParams"].update(taskMode="face_to_face"))
        self.assertOnlyErrors(run(self.root), (f"{EMOTION}.json", "engineParams.taskMode", "not supported yet"))

    def test_emotion_faces_set_smaller_than_options(self):
        self.edit(f"shared/activities/{EMOTION}.json", lambda a: (a.pop("promptAudio"), a["engineParams"].update(optionsCount=3, emotionSet=["happy", "sad"])))
        self.assertOnlyErrors(run(self.root), (f"{EMOTION}.json", "engineParams.emotionSet", "at least optionsCount"))

    def test_emotion_faces_duplicate_emotion(self):
        self.edit(f"shared/activities/{EMOTION}.json", lambda a: (a.pop("promptAudio"), a["engineParams"].update(emotionSet=["happy", "sad", "happy"])))
        self.assertOnlyErrors(run(self.root), (f"{EMOTION}.json", "engineParams.emotionSet[2]", "duplicate"))

    def test_emotion_faces_character_without_enough_faces(self):
        def keep_two_girl_faces(cs):
            cs["items"] = [i for i in cs["items"] if i["tags"]["character"] == "boy" or i["tags"]["emotion"] in ("happy", "sad")]
        self.edit("shared/content-sets/CS-EMOTIONS-01.json", keep_two_girl_faces)
        # Every activity on the set that asks for more faces reports it: 0002 (BK-061) and 0004
        # (BK-131, only the three faces that look alike) ask for four; 0003 asks for happy and sad.
        self.assertOnlyErrors(
            run(self.root),
            (f"{EMOTION}.json", "contentRef", 'character "girl" has faces of 2 emotions'),
            ("ACT-EMOTION_FACE-0002.json", "contentRef", 'character "girl" has faces of 2 emotions'),
            ("ACT-EMOTION_FACE-0004.json", "contentRef", 'character "girl" has faces of 1 emotions'),
        )

    def test_emotion_word_key_missing(self):
        self.edit("en/content-sets/CS-EMOTIONS-01.json", lambda t: t.pop("emotion_calm"))
        report = run(self.root)
        self.assertTrue(has(report, "error", f"{EMOTION}.json", "engineParams.emotionSet[5]", '"emotion_calm" missing'))

    def test_spoken_word_without_a_file_is_a_warning(self):
        self.edit(f"shared/activities/{EMOTION}.json",
                  lambda a: a["promptAudio"]["ar"]["emotion_sad"].update(audioGirl="ar/audio/words/not_recorded.mp3"))
        report = run(self.root)
        self.assertEqual([str(f) for f in report.errors], [])
        self.assertTrue(has(report, "warning", f"{EMOTION}.json", "promptAudio.ar.emotion_sad.audioGirl", "audio not found"))

    def test_spoken_word_not_declared_is_a_warning(self):
        self.edit(f"shared/activities/{EMOTION}.json", lambda a: a["promptAudio"]["en"].pop("emotion_sad"))
        report = run(self.root)
        self.assertEqual([str(f) for f in report.errors], [])
        self.assertTrue(has(report, "warning", f"{EMOTION}.json", "engineParams.emotionSet[1]", "not offered to a child"))

    def test_spoken_word_of_no_question(self):
        self.edit(f"shared/activities/{EMOTION}.json", lambda a: a["promptAudio"]["en"].update(emotion_x={"audio": "en/audio/words/x.mp3"}))
        self.assertOnlyErrors(run(self.root), (f"{EMOTION}.json", "promptAudio.en.emotion_x", "not a text the questions"))

    def test_primary_skill_not_eligible(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a["targetSkills"].update(primary="VIS.MAS", secondary=[]))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "targetSkills.primary", "not eligible"))

    def test_skill_not_in_taxonomy(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a["targetSkills"].update(secondary=["ZZZ.ZZZ"]))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "targetSkills.secondary[0]", "is not in docs/03"))

    def test_secondary_repeats_primary(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a["targetSkills"].update(secondary=["VIS.DSC"]))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "targetSkills.secondary", "must not repeat"))

    def test_content_ref_to_missing_set(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a["contentRef"].update(contentSetId="CS-NOPE-01"))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "contentRef.contentSetId", "no content set CS-NOPE-01"))

    def test_hint_levels_ascending(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a["hints"].update(levels=[1, 3, 2]))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "hints.levels[2]", "ascending"))

    def test_instruction_for_every_locale(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a["instructions"].pop("en"))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "instructions.en", "every declared locale"))


class EngineParams(Fixture):
    def test_items_per_trial_range(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a["engineParams"].update(itemsPerTrial=7))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "engineParams.itemsPerTrial", "must be <= 6"))

    def test_basis_needs_two_values(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a["contentRef"].update(itemTags={"shape": "circle"}))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "contentRef", 'two values of tag "shape"'))

    def test_odd_members_value(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a["engineParams"].update(members="mixed"))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "engineParams.members", '"same" or "distinct"'))

    def test_odd_distinct_members_need_enough_items(self):
        # BK-116: every name is unique, so no value has the three member items.
        self.edit("shared/activities/ACT-ODD_OBJECT-0001.json", lambda a: a["engineParams"].update(basis="name"))
        self.assertOnlyErrors(
            run(self.root),
            ("ACT-ODD_OBJECT-0001.json", "contentRef", 'members "distinct" needs a value of tag "name" with at least 3 items'),
        )

    def _sound_activity(self):
        # BK-056: no sound-picture activity is bundled until the voices exist,
        # so the test turns the odd-object demo into one.
        def change(a):
            a["engineId"] = "ENG.SOUND_PICTURE"
            a["targetSkills"] = {"primary": "LNG.REC", "secondary": []}
            a["engineParams"] = {"soundType": "spoken_word", "optionsCount": 3}
        self.edit("shared/activities/ACT-ODD_OBJECT-0001.json", change)

    def test_sound_picture_needs_recorded_words(self):
        self._sound_activity()
        self.assertOnlyErrors(
            run(self.root),
            ("ACT-ODD_OBJECT-0001.json", "contentRef", 'needs items with "audio.ar"'),
        )

    def test_sound_picture_with_words_passes(self):
        self._sound_activity()
        def add_audio(s):
            for item in s["items"][:3]:
                item["audio"] = {"ar": "ar/audio/instr/instr_odd_one_out.mp3", "en": "en/audio/instr/instr_odd_one_out.mp3"}
        self.edit("shared/content-sets/CS-OBJECTS-01.json", add_audio)
        self.assertEqual([str(f) for f in run(self.root).errors], [])

    def test_sound_picture_type(self):
        self._sound_activity()
        self.edit("shared/activities/ACT-ODD_OBJECT-0001.json", lambda a: a["engineParams"].update(soundType="rhyme"))
        self.assertOnlyErrors(
            run(self.root),
            ("ACT-ODD_OBJECT-0001.json", "engineParams.soundType", 'sound type "rhyme" is not supported yet'),
        )

    def test_bin_without_items(self):
        self.edit(f"shared/activities/{SORT}.json", lambda a: a["engineParams"].update(bins=["blue", "red"], binLabels={}))
        self.assertOnlyErrors(run(self.root), (f"{SORT}.json", "engineParams.bins[1]", 'no item has color "red"'))

    def test_unread_param_is_a_warning(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a["engineParams"].update(itemPerTrial=4))
        report = run(self.root)
        self.assertEqual(report.errors, [])
        self.assertTrue(has(report, "warning", f"{ODD}.json", "engineParams.itemPerTrial", "not read"))


class Texts(Fixture):
    def test_ar_and_en_keys_match(self):
        self.edit(f"en/activities/{ODD}.json", lambda t: t.update(extra="Extra"))
        self.assertOnlyErrors(run(self.root), (f"ar/activities/{ODD}.json", "extra", "key missing"))

    def test_instruction_key_missing(self):
        for loc in ("ar", "en"):
            self.edit(f"{loc}/activities/{ODD}.json", lambda t: t.pop("instruction"))
        self.assertOnlyErrors(
            run(self.root),
            (f"shared/activities/{ODD}.json", "instructions.ar.text", '"instruction" missing'),
            (f"shared/activities/{ODD}.json", "instructions.en.text", '"instruction" missing'),
        )

    def test_bin_label_key_missing(self):
        for loc in ("ar", "en"):
            self.edit(f"{loc}/activities/{SORT}.json", lambda t: t.pop("bin_blue"))
        report = run(self.root)
        self.assertTrue(has(report, "error", f"{SORT}.json", "engineParams.binLabels.blue", '"bin_blue" missing'))

    def test_item_label_missing(self):
        for loc in ("ar", "en"):
            self.edit(f"{loc}/content-sets/{SET}.json", lambda t: t.pop("shape_star_blue"))
        report = run(self.root)
        self.assertTrue(report.errors)
        self.assertTrue(all(f.field.endswith(".label") and "shape_star_blue" in f.message for f in report.errors))

    def test_missing_locale_file(self):
        self.remove(f"en/activities/{ODD}.json")
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "locales", f"missing en/activities/{ODD}.json"))

    def test_orphan_locale_file(self):
        self.write("en/activities/ACT-GHOST-0001.json", {"title": "x"})
        self.assertOnlyErrors(run(self.root), ("en/activities/ACT-GHOST-0001.json", "", "no shared/activities"))


class Files(Fixture):
    def test_missing_audio_is_a_warning(self):
        self.remove("en/audio/instr/instr_odd_one_out.mp3")
        report = run(self.root)
        self.assertEqual([str(f) for f in report.errors], [])
        self.assertTrue(has(report, "warning", f"{ODD}.json", "instructions.en.audio", "audio not found"))
        self.assertEqual(cli("--root", self.root), 0)
        self.assertEqual(cli("--root", self.root, "--warnings-as-errors"), 1)

    def test_audio_of_the_wrong_locale(self):
        self.edit(f"shared/activities/{ODD}.json", lambda a: a["instructions"]["en"].update(audio="ar/audio/instr/instr_odd_one_out.mp3"))
        self.assertOnlyErrors(run(self.root), (f"{ODD}.json", "instructions.en.audio", "must be under en/"))

    def test_missing_image_is_an_error(self):
        def to_image(s):
            s["items"][0]["visual"] = {"kind": "image", "image": "shared/images/animals/unicorn.png"}
        self.edit(f"shared/content-sets/{SET}.json", to_image)
        self.assertOnlyErrors(run(self.root), (f"{SET}.json", "items[0].visual.image", "file not found"))

    def test_existing_image_passes(self):
        def to_image(s):
            s["items"][0]["visual"] = {"kind": "image", "image": "shared/images/animals/cat.webp"}
        self.edit(f"shared/content-sets/{SET}.json", to_image)
        self.assertEqual([str(f) for f in run(self.root).errors], [])

    def test_path_escape(self):
        def to_image(s):
            s["items"][0]["visual"] = {"kind": "image", "image": "shared/../../secret.png"}
        self.edit(f"shared/content-sets/{SET}.json", to_image)
        report = run(self.root)
        self.assertTrue(has(report, "error", f"{SET}.json", "items[0].visual.image", "plain path"))


class AppCopy(Fixture):
    def test_copy_differs(self):
        p = self.path(f"en/activities/{ODD}.json", copy=True)
        with open(p, "a", encoding="utf-8") as f:
            f.write("\n")
        self.assertOnlyErrors(run(self.root), (f"assets/content/en/activities/{ODD}.json", "", "differs"))

    def test_copy_missing_and_extra_file(self):
        os.remove(self.path(f"ar/activities/{ODD}.json", copy=True))
        with open(self.path("shared/activities/stale.json", copy=True), "w") as f:
            f.write("{}")
        self.assertOnlyErrors(
            run(self.root),
            (f"assets/content/ar/activities/{ODD}.json", "", "missing in the app copy"),
            ("assets/content/shared/activities/stale.json", "", "not in content/"),
        )

    def test_pubspec_folder_missing(self):
        p = os.path.join(self.root, v.APP_PUBSPEC)
        with open(p, encoding="utf-8") as f:
            text = f.read()
        with open(p, "w", encoding="utf-8") as f:
            f.write(text.replace("    - assets/content/en/audio/instr/\n", ""))
        self.assertOnlyErrors(run(self.root), ("pubspec.yaml", "flutter.assets", "assets/content/en/audio/instr/"))


class DriftWithDart(unittest.TestCase):
    """The Python rules are a copy of the Dart ones: fail when they differ."""

    def read(self, rel: str) -> str:
        with open(os.path.join(REPO, rel), encoding="utf-8") as f:
            return f.read()

    def test_engines_match_the_registered_presets(self):
        dart_ids = set()
        engines = os.path.join(REPO, "packages", "engines")
        for dirpath, _, files in os.walk(engines):
            for f in files:
                if f.endswith(".dart") and "/test" not in dirpath.replace(os.sep, "/"):
                    with open(os.path.join(dirpath, f), encoding="utf-8") as fh:
                        dart_ids |= set(re.findall(r"static final EngineId id = EngineId\('(ENG\.[A-Z_]+)'\)", fh.read()))
        self.assertEqual(dart_ids, set(v.ENGINES))

    def test_engines_that_speak_their_questions(self):
        """speaks_texts follows EnginePreset.allPromptWords (the spoken words
        of ENG.SOUND_PICTURE are item audio, checked with the items)."""
        for engine_id, e in v.ENGINES.items():
            if engine_id != "ENG.SOUND_PICTURE":
                self.assertEqual("allPromptWords(" in self.read(e.dart_file), e.speaks_texts, engine_id)

    def test_eligible_skills_and_param_ranges(self):
        for engine_id, e in v.ENGINES.items():
            src = self.read(e.dart_file)
            block = re.search(r"eligibleSkills => \{(.*?)\};", src, re.S).group(1)
            self.assertEqual(set(re.findall(r"SkillId\('([A-Z.]+)'\)", block)), set(e.eligible_skills), engine_id)
            for key, lo, hi in re.findall(r"r\.integer\('(\w+)', min: (\d+), max: (\d+)\)", src):
                with self.subTest(engine=engine_id, param=key):
                    for bad in (int(lo) - 1, int(hi) + 1):
                        with self.assertRaises(v.ParamError):
                            v._int_param({key: bad}, key, int(lo), int(hi))
                    py_src = "".join(
                        self.read(f"tool/content/{m}.py")
                        for m in ("validate",) + tuple(x.__name__ for x in v.RULE_MODULES)
                    )
                    self.assertIn(f'_int_param(params, "{key}", {lo}, {hi})', py_src)

    def test_schema_enums_match_dart_enums(self):
        cs = self.read("packages/game_engine/lib/src/content_set.dart")
        schema = v.load_schema("content-set.v1.schema.json")["$defs"]["shapeVisual"]["properties"]
        for enum_name, prop in (("DrawnShape", "shape"), ("ItemColor", "color")):
            body = re.search(rf"enum {enum_name} \{{(.*?)\}}", cs, re.S).group(1)
            self.assertEqual([x.strip() for x in body.split(",") if x.strip()], schema[prop]["enum"], enum_name)
        enums = self.read("packages/core_models/lib/src/enums.dart")
        body = re.search(r"enum ReviewStatus implements WireEnum \{(.*?)\n\}", enums, re.S).group(1)
        wires = re.findall(r"^\s+\w+\('(\w+)'\)", body, re.M)
        act = v.load_schema("activity.v1.schema.json")
        self.assertEqual(wires, act["properties"]["review"]["properties"]["status"]["enum"])
        body = re.search(r"enum ActivityTopic implements WireEnum \{(.*?)\n\}", enums, re.S).group(1)
        self.assertEqual(re.findall(r"^\s+\w+\('(\w+)'\)", body, re.M), act["properties"]["topic"]["enum"])
        self.assertIn(f"const int activitySchemaVersion = {max(v.ACTIVITY_SCHEMA_VERSIONS)};",
                      self.read("packages/game_engine/lib/src/activity_config.dart"))

    def test_bundled_kinds_match_bundle_py(self):
        kinds = re.search(r"^KINDS = (\(.*\))$", self.read("tool/content/bundle.py"), re.M).group(1)
        self.assertEqual(ast.literal_eval(kinds), v.BUNDLED_KINDS)

    def test_schemas_use_only_supported_keywords(self):
        def walk(node, path):
            if isinstance(node, dict):
                for k, val in node.items():
                    if path.endswith(("properties", "$defs")):
                        walk(val, f"{path}.{k}")
                    else:
                        self.assertIn(k, v.SUPPORTED_KEYWORDS, f"{path}.{k}")
                        walk(val, f"{path}.{k}")
            elif isinstance(node, list):
                for i, x in enumerate(node):
                    walk(x, f"{path}[{i}]")
        for name in os.listdir(v.SCHEMA_DIR):
            walk(v.load_schema(name), name)


TASK = "OST-MOT-0001"
GUIDE = "PG-COG"


class HomeContent(Fixture):
    """Off-screen tasks and general parent guidance (BK-090)."""

    def test_unknown_field_in_task(self):
        self.edit(f"shared/offscreen-tasks/{TASK}.json", lambda t: t.update(minutes=10))
        self.assertOnlyErrors(run(self.root), (f"{TASK}.json", "minutes", "unknown field"))

    def test_task_id_must_match_file_name(self):
        self.edit(f"shared/offscreen-tasks/{TASK}.json", lambda t: t.update(taskId="OST-MOT-0009"))
        self.assertOnlyErrors(run(self.root), (f"{TASK}.json", "taskId", "differs from the file name"))

    def test_skill_must_be_in_taxonomy_and_domain(self):
        self.edit(f"shared/offscreen-tasks/{TASK}.json", lambda t: t.update(primarySkill="SOC.TRN"))
        self.assertOnlyErrors(run(self.root), (f"{TASK}.json", "primarySkill", "not a skill of domain MOT"))
        self.edit(f"shared/offscreen-tasks/{TASK}.json", lambda t: t.update(primarySkill="MOT.XYZ"))
        self.assertOnlyErrors(run(self.root), (f"{TASK}.json", "primarySkill", "is not in docs/03"))

    def test_missing_locale_texts(self):
        self.remove(f"ar/offscreen-tasks/{TASK}.json")
        self.assertOnlyErrors(run(self.root), (f"{TASK}.json", "locales", "missing ar/offscreen-tasks"))

    def test_task_text_parity(self):
        self.edit(f"en/offscreen-tasks/{TASK}.json", lambda t: t.pop("howLong"))
        report = run(self.root)
        self.assertTrue(has(report, "error", f"en/offscreen-tasks/{TASK}.json", "howLong", "required"))

    def test_empty_text_is_an_error(self):
        self.edit(f"ar/offscreen-tasks/{TASK}.json", lambda t: t.update(task="  "))
        self.assertOnlyErrors(run(self.root), (f"ar/offscreen-tasks/{TASK}.json", "task", ""))

    def test_orphan_texts(self):
        self.write("en/parent-guidance/PG-XYZ.json", {"title": "x", "intro": "y", "tips": ["z"], "games": {}})
        self.assertOnlyErrors(run(self.root), ("en/parent-guidance/PG-XYZ.json", "", "no shared/parent-guidance"))

    def test_tip_count_parity(self):
        self.edit(f"ar/parent-guidance/{GUIDE}.json", lambda g: g["tips"].pop())
        self.assertOnlyErrors(run(self.root), (f"ar/parent-guidance/{GUIDE}.json", "tips", "2 tips"))

    def test_guidance_skills_in_domain(self):
        self.edit(f"shared/parent-guidance/{GUIDE}.json", lambda g: g["skills"].__setitem__(0, "LNG.VOC"))
        self.assertTrue(has(run(self.root), "error", f"{GUIDE}.json", "skills[0]", "not a skill of domain COG"))

    def test_every_skill_of_a_guide_explains_its_games(self):
        self.edit(f"ar/parent-guidance/{GUIDE}.json", lambda g: g["games"].pop("COG.MEM"))
        self.assertOnlyErrors(run(self.root), (f"ar/parent-guidance/{GUIDE}.json", "games.COG.MEM", "text missing"))
        self.edit(f"ar/parent-guidance/{GUIDE}.json",
                  lambda g: g["games"].update({"COG.MEM": g["games"]["COG.LOG"], "COG.XYZ": g["games"]["COG.LOG"]}))
        self.assertOnlyErrors(run(self.root), (f"ar/parent-guidance/{GUIDE}.json", "games.COG.XYZ", "not a skill"))

    def test_the_guides_cover_the_whole_taxonomy(self):
        """BK-136: a new activity or engine has its explanation without new texts."""
        with open(os.path.join(REPO, v.TAXONOMY_DOC), encoding="utf-8") as f:
            skills = set(re.findall(r"^\| `([A-Z]{3}\.[A-Z]{3})` \|", f.read(), re.M))
        guided = set()
        folder = os.path.join(REPO, "content", "shared", "parent-guidance")
        for name in os.listdir(folder):
            with open(os.path.join(folder, name), encoding="utf-8") as f:
                guided |= set(json.load(f)["skills"])
        self.assertGreater(len(skills), 60)
        self.assertEqual(skills - guided, set())


if __name__ == "__main__":
    unittest.main()
