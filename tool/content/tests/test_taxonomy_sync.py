"""BK-120: the database taxonomy (newest *_taxonomy_sync.sql migration and the SQL
test fixture) agrees with docs/03-skill-taxonomy.md and ENGINES in validate.py.

The migration is parsed here on its own (not only compared with the generator
output), and backend/supabase/tests/sql/97_taxonomy.sql compares the real
database with the fixture in CI.
"""
from __future__ import annotations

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
sys.path.insert(0, os.path.dirname(HERE))

import taxonomy_sync as t  # noqa: E402
import validate as v  # noqa: E402


def _read(*parts: str) -> str:
    with open(os.path.join(t.REPO, *parts), encoding="utf-8") as f:
        return f.read()


def _values(sql: str, head: str) -> list[tuple[str, ...]]:
    """The rows of `insert into public.<head> values ...` as raw cells."""
    m = re.search(r"insert into public\." + re.escape(head) + r" values\n(.*?)\non conflict", sql, re.S)
    assert m, head
    return [tuple(c.strip("'") for c in row.split(", ")) for row in re.findall(r"^  \((.*?)\),?$", m[1], re.M)]


class TaxonomyInStep(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.doc = _read(v.TAXONOMY_DOC)
        cls.data = t.build()
        cls.sql = t._read(t.latest_migration())

    def test_committed_files_are_up_to_date(self):
        self.assertEqual(t.check(self.data), [], "run python3 tool/content/taxonomy_sync.py --write")

    def test_migration_has_the_domains_and_skills_of_the_document(self):
        skills, domains = v.read_taxonomy(t.REPO, v.Report())
        self.assertEqual({r[0] for r in _values(self.sql, "domains (code, display_order)")}, domains)
        rows = _values(self.sql, "skills (id, domain_code, parent_skill_id, display_order)")
        self.assertEqual({r[0] for r in rows}, skills)
        self.assertEqual(len(rows), len(skills))
        for skill, domain, _, _ in rows:
            self.assertEqual(skill.split(".")[0], domain)

    def test_document_summary_has_the_same_counts(self):
        summary = dict(re.findall(r"^\| [A-Z] \| [^|]+ \| `([A-Z]{3})` \| ([0-9]+) \|$", self.doc, re.M))
        got = {d["code"]: str(sum(s["domain"] == d["code"] for s in self.data["skills"])) for d in self.data["domains"]}
        self.assertEqual(got, summary)

    def test_migration_has_the_engines_and_eligible_skills_of_the_validator(self):
        rows = _values(self.sql, "engines (id, family, config_schema_version, status)")
        self.assertEqual({r[0]: r[3] for r in rows},
                         {i: "planned" if e.draft_only else "available" for i, e in v.ENGINES.items()})
        pairs = _values(self.sql, "engine_skills (engine_id, skill_id)")
        self.assertEqual(sorted(pairs), sorted((i, s) for i, e in v.ENGINES.items() for s in e.eligible_skills))

    def test_catalog_agrees_on_family_and_primary_skills(self):
        """docs/04 section 4.1 is a third source: the 25 engines of the brief and
        section 4.3, the three added after it (BK-130)."""
        rows = re.findall(r"^\| [0-9]+ \| [^|]+ \| `(ENG\.[A-Z_]+)` \| (F[0-9]+)[^|]*\| [^|]+ \| ([^|]+) \|", _read(v.CATALOG_DOC), re.M)
        self.assertEqual(len(rows), 28)
        ours = {e["id"]: e for e in self.data["engines"]}
        for engine_id, family, primary in rows:
            with self.subTest(engine_id):
                self.assertEqual(ours[engine_id]["family"], family)
                self.assertEqual(ours[engine_id]["skills"], sorted(re.findall(r"`([A-Z.]+)`", primary)))

    def test_every_repository_activity_fits_the_database_taxonomy(self):
        pairs = set(_values(self.sql, "engine_skills (engine_id, skill_id)"))
        folder = os.path.join(t.REPO, "content", "shared", "activities")
        names = [n for n in os.listdir(folder) if n.endswith(".json")]
        self.assertTrue(names)
        for name in names:
            with self.subTest(name):
                a = json.loads(_read("content", "shared", "activities", name))
                self.assertIn((a["engineId"], a["targetSkills"]["primary"]), pairs)


class Generator(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="taxonomy-")
        self.addCleanup(shutil.rmtree, self.tmp, True)
        os.mkdir(os.path.join(self.tmp, "fixtures"))
        self.fixture = os.path.join(self.tmp, "fixtures", "taxonomy.sql")
        self.data = t.build()

    def test_write_adds_one_snapshot_and_never_changes_it(self):
        first = t.write(self.data, "20270101000000", self.tmp, self.fixture)
        self.assertEqual([os.path.basename(p) for p in first], ["20270101000000_taxonomy_sync.sql", "taxonomy.sql"])
        self.assertEqual(t.check(self.data, self.tmp, self.fixture), [])
        self.assertEqual(t.write(self.data, "20270102000000", self.tmp, self.fixture), [self.fixture])

        changed = json.loads(json.dumps(self.data))
        changed["engines"][0]["skills"].pop()
        self.assertEqual(len(t.check(changed, self.tmp, self.fixture)), 2)
        before = t._read(first[0])
        t.write(changed, "20270103000000", self.tmp, self.fixture)
        self.assertEqual(t._read(first[0]), before)
        self.assertEqual(t.check(changed, self.tmp, self.fixture), [])
        self.assertIn("20270103000000_taxonomy_sync.sql", t._read(self.fixture))

    def test_timestamp_must_be_after_the_newest_migration(self):
        with open(os.path.join(self.tmp, "20270101000000_other.sql"), "w", encoding="utf-8"):
            pass
        with self.assertRaises(t.SourceError):
            t.write(self.data, "20260101000000", self.tmp, self.fixture)

    def test_document_errors(self):
        head = "| A | Cognitive skills | `COG` | x |\n"
        for text in ("", head, head + "| `XXX.MEM` | Memory |\n", head + "| `COG.MEM.01` | Memory |\n"):
            with self.subTest(text), self.assertRaises(t.SourceError):
                t.read_document(text)

    def test_sub_skill_has_its_parent(self):
        head = "| A | Cognitive skills | `COG` | x |\n"
        self.assertEqual(t.read_document(head + "| `COG.MEM` | a |\n| `COG.MEM.01` | b |\n"),
                         (["COG"], ["COG.MEM", "COG.MEM.01"]))

    def test_check_command(self):
        with contextlib.redirect_stdout(io.StringIO()) as out:
            self.assertEqual(t.main(["--check"]), 0)
        self.assertIn("in step", out.getvalue())


if __name__ == "__main__":
    unittest.main()
