"""Tests of tool/content/review_list.py (specialist review list, D6).

When content/, docs/03 or the engine names of docs/04 change, the committed
list is stale and the first test fails. Regenerate it from the repository
root and commit it:
    python3 tool/content/review_list.py

Run from the repository root:
    python3 -m unittest discover -s tool/content/tests -v
"""
from __future__ import annotations

import contextlib
import io
import json
import os
import shutil
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL))
sys.path.insert(0, TOOL)

import review_list as r  # noqa: E402
import validate as v  # noqa: E402

ODD = "ACT-ODD_SHAPE-0001"  # has the draft instruction voices


def cli(*args: str) -> tuple[int, str]:
    out = io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
        code = r.main(list(args))
    return code, out.getvalue()


def strings(value):
    """Every text of a locale file: plain, {boy, girl} or a list."""
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for x in value.values():
            yield from strings(x)
    elif isinstance(value, list):
        for x in value:
            yield from strings(x)


class RepositoryList(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.content = r.Content.read(REPO)
        cls.text = r.build(REPO)

    def test_committed_list_is_up_to_date(self):
        code, out = cli("--check")
        self.assertEqual(code, 0, out)

    def test_every_entry_has_a_section_with_an_empty_decision(self):
        c = self.content
        entries = [*c.activities, *c.tasks, *c.guides]
        for ident in entries:
            self.assertEqual(self.text.count(f'<a id="{ident.lower()}"></a>'), 1, ident)
        self.assertEqual(self.text.count(r.DECISION), len(entries))
        for mark in ("☑", "☒", "✓", "✔"):
            self.assertNotIn(mark, self.text)

    def test_every_text_of_the_locale_files_is_in_the_list(self):
        for kind, by_locale in self.content.texts.items():
            for locale, files in by_locale.items():
                for ident, texts in files.items():
                    for text in strings(texts):
                        self.assertIn(r.esc(text), self.text, f"{kind} {locale} {ident}")

    def test_names_come_from_the_docs(self):
        for a in self.content.activities.values():
            skills = a["targetSkills"]
            for skill in [skills["primary"], *(skills.get("secondary") or [])]:
                self.assertIn(skill, self.content.skills)
        self.assertEqual(self.content.skills["COG.MEM"], ("Memory", "الذاكرة"))
        self.assertEqual([e for e in v.ENGINES if e not in self.content.engines], [])

    def test_every_setting_in_use_has_a_plain_label(self):
        used = {k for a in self.content.activities.values() for k in a["engineParams"]}
        self.assertEqual(sorted(used - set(r.PARAM_LABELS)), [])

    def test_every_activity_but_trace_shows_its_pictures(self):
        for ident, a in self.content.activities.items():
            named, pool = r.activity_items(a, self.content.set_of(a))
            self.assertEqual(bool(named or pool), a["engineId"] != "ENG.TRACE", ident)

    def test_output_does_not_depend_on_the_machine(self):
        self.assertEqual(self.text, r.build(REPO))
        self.assertNotIn(REPO, self.text)
        self.assertNotIn("\r", self.text)


class ChangedContent(unittest.TestCase):
    """A temporary copy of content/ and the two docs the script reads."""

    def setUp(self):
        self.root = tempfile.mkdtemp(prefix="review-list-")
        self.addCleanup(shutil.rmtree, self.root, ignore_errors=True)
        shutil.copytree(os.path.join(REPO, "content"), os.path.join(self.root, "content"))
        os.makedirs(os.path.join(self.root, "docs"))
        for doc in (v.TAXONOMY_DOC, v.CATALOG_DOC):
            shutil.copy(os.path.join(REPO, doc), os.path.join(self.root, doc))
        self.output = os.path.join(self.root, r.OUTPUT)

    def path(self, rel: str) -> str:
        return os.path.join(self.root, "content", *rel.split("/"))

    def edit(self, rel: str, change) -> None:
        with open(self.path(rel), encoding="utf-8") as f:
            data = json.load(f)
        change(data)
        with open(self.path(rel), "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False)

    def section(self, ident: str) -> str:
        after = r.build(self.root).split(f'<a id="{ident.lower()}"></a>')[1]
        return after.split('<a id="')[0]

    def test_check_fails_on_a_stale_list_and_writes_nothing(self):
        self.assertEqual(cli("--root", self.root)[0], 0)
        self.assertEqual(cli("--root", self.root, "--check")[0], 0)
        with open(self.output, "rb") as f:
            before = f.read()
        self.edit(f"en/activities/{ODD}.json", lambda t: t.update(title="Another name"))
        code, out = cli("--root", self.root, "--check")
        self.assertEqual(code, 1)
        self.assertIn("stale", out)
        with open(self.output, "rb") as f:
            self.assertEqual(f.read(), before)

    def test_check_fails_when_the_list_is_missing(self):
        code, out = cli("--root", self.root, "--check")
        self.assertEqual(code, 1)
        self.assertIn("missing", out)
        self.assertFalse(os.path.exists(self.output))

    def test_a_windows_checkout_is_not_stale(self):
        cli("--root", self.root)
        with open(self.output, "rb") as f:
            data = f.read()
        self.assertNotIn(b"\r\n", data)
        with open(self.output, "wb") as f:
            f.write(data.replace(b"\n", b"\r\n"))
        self.assertEqual(cli("--root", self.root, "--check")[0], 0)

    def test_level_and_criterion_are_shown_only_when_the_file_has_them(self):
        def set_values(level, value):
            def change(a):
                a["developmentalLevel"] = level
                a["successCriteria"]["value"] = value

            self.edit(f"shared/activities/{ODD}.json", change)

        set_values(None, None)
        section = self.section(ODD)
        self.assertRegex(section, r"\| Developmental level \| \*\*not set\*\*")
        self.assertRegex(section, r"\| Pass criterion \| .*\*\*not set\*\*")
        set_values("L9", 77)
        section = self.section(ODD)
        self.assertRegex(section, r"\| Developmental level \| L9")
        self.assertRegex(section, r"\| Pass criterion \| .*77")

    def test_missing_text_is_shown(self):
        self.edit(f"en/activities/{ODD}.json", lambda t: t.pop("instruction"))
        self.edit(f"ar/activities/{ODD}.json", lambda t: t["instruction"].pop("girl"))
        self.assertRegex(
            self.section(ODD),
            r"\| Instruction \| .+ \| \*\*missing\*\* \| \*\*missing\*\* \|",
        )

    def test_missing_voice_file_is_shown(self):
        with open(self.path(f"shared/activities/{ODD}.json"), encoding="utf-8") as f:
            voice = json.load(f)["instructions"]["ar"]["audioGirl"]
        before = self.section(ODD)
        os.remove(self.path(voice))
        after = self.section(ODD)
        self.assertNotEqual(before, after)
        self.assertIn("missing", after)

    def test_reading_never_writes_to_content(self):
        def snapshot():
            return {
                os.path.join(folder, name): os.stat(os.path.join(folder, name)).st_mtime_ns
                for folder, _, names in os.walk(self.path("."))
                for name in names
            }

        before = snapshot()
        cli("--root", self.root)
        self.assertEqual(snapshot(), before)


class Markdown(unittest.TestCase):
    def test_text_cannot_break_the_table(self):
        self.assertNotIn("\n", r.esc("a|b\nc"))
        self.assertIn("\\|", r.esc("a|b"))

    def test_roles(self):
        self.assertEqual(r._role("engineParams.scenarios[0].options[1].text"), "Situation 1, answer 2")
        self.assertEqual(r._role("engineParams.binLabels.blue"), "Basket name: blue")


if __name__ == "__main__":
    unittest.main()
