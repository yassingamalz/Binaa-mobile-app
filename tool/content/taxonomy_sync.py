#!/usr/bin/env python3
"""BK-120: domains, skills, engines and eligible skills as a database migration.

Run from the repository root (Python 3.9+, standard library only):
    python3 tool/content/taxonomy_sync.py --check
    python3 tool/content/taxonomy_sync.py --write [--timestamp YYYYMMDDHHMMSS]

Sources (nothing is invented here):
  - domains and skills: docs/03-skill-taxonomy.md (sections 2 and 3, order of
    the rows = display order);
  - engines and their eligible primary skills: ENGINES in validate.py. The
    engine family (F1-F7) follows the package folder of its Dart preset
    (docs/04 section 5.1). Engines that accept only drafts (draft_only, D29)
    are 'planned', so nothing can be published or built with them yet; the
    others are 'available'.

--write creates a new full snapshot backend/supabase/migrations/
<timestamp>_taxonomy_sync.sql (idempotent: it can run on any earlier state)
and the test fixture backend/supabase/tests/fixtures/taxonomy.sql, which the
SQL test 97_taxonomy.sql compares with the database. When the newest snapshot
is already up to date only the fixture is written. An existing migration is
never changed. --check fails when either file is behind the sources; the same
check runs in tool/content/tests/test_taxonomy_sync.py.

Names are not stored: the app takes them from the ARB files (docs/11 6.5).
A skill or domain that leaves the document is not deleted by the migration
(IDs are never reused, docs/03 section 2): deprecate it by hand in a migration.
"""
from __future__ import annotations

import argparse
import datetime
import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)

import validate as v  # noqa: E402

MIGRATIONS = os.path.join(REPO, "backend", "supabase", "migrations")
FIXTURE = os.path.join(REPO, "backend", "supabase", "tests", "fixtures", "taxonomy.sql")
SUFFIX = "_taxonomy_sync.sql"

# packages/engines/<folder> -> family (docs/04 section 5.1, D15).
FAMILY_OF_PACKAGE = {
    "choice": "F1",
    "pairing": "F2",
    "slots": "F3",
    "scene": "F4",
    "path": "F5",
    "recall": "F6",
    "story": "F7",
    # Added after the brief (docs/04 section 4.3, BK-130).
    "bubbles": "F8",
    "coloring": "F9",
    "build_steps": "F10",
}


class SourceError(Exception):
    """The sources cannot be turned into taxonomy rows."""


def read_document(text: str) -> tuple[list[str], list[str]]:
    """(domain codes, skill IDs) in document order."""
    # Both lists appear again further down (label notes, summary): first mention counts.
    domains = list(dict.fromkeys(re.findall(r"^\| [A-Z] \| [^|]+ \| `([A-Z]{3})` \|", text, re.M)))
    skills = list(dict.fromkeys(re.findall(r"^\| `([A-Z]{3}\.[A-Z]{3}(?:\.[0-9]{2})?)` \|", text, re.M)))
    if not domains or not skills:
        raise SourceError(f"no domain or skill rows found in {v.TAXONOMY_DOC}")
    for s in skills:
        if s.split(".")[0] not in domains:
            raise SourceError(f"skill {s} has no domain row")
        if s.count(".") == 2 and s.rsplit(".", 1)[0] not in skills:
            raise SourceError(f"sub-skill {s} has no parent skill row")
    empty = set(domains) - {s.split(".")[0] for s in skills}
    if empty:
        raise SourceError(f"domains without skills: {sorted(empty)}")
    return domains, skills


def build(root: str = REPO) -> dict:
    """The expected content of domains, skills, engines and engine_skills."""
    with open(os.path.join(root, v.TAXONOMY_DOC), encoding="utf-8") as f:
        domains, skills = read_document(f.read())
    skill_rows = []
    for code in domains:
        for i, s in enumerate((s for s in skills if s.split(".")[0] == code), 1):
            parent = s.rsplit(".", 1)[0] if s.count(".") == 2 else None
            skill_rows.append({"id": s, "domain": code, "parent": parent, "order": i})
    engines = []
    for engine_id, e in sorted(v.ENGINES.items()):
        package = e.dart_file.split("/")[2]
        if package not in FAMILY_OF_PACKAGE:
            raise SourceError(f"{engine_id}: no engine family for package {package}")
        unknown = sorted(e.eligible_skills - set(skills))
        if unknown:
            raise SourceError(f"{engine_id}: eligible skills not in {v.TAXONOMY_DOC}: {', '.join(unknown)}")
        engines.append(
            {
                "id": engine_id,
                "family": FAMILY_OF_PACKAGE[package],
                "schema": max(v.ACTIVITY_SCHEMA_VERSIONS),
                "status": "planned" if e.draft_only else "available",
                "skills": sorted(e.eligible_skills),
            }
        )
    return {
        "domains": [{"code": c, "order": i} for i, c in enumerate(domains, 1)],
        "skills": skill_rows,
        "engines": engines,
    }


def _q(value) -> str:
    if value is None:
        return "null"
    if isinstance(value, int):
        return str(value)
    return "'" + value.replace("'", "''") + "'"


def _rows(rows) -> str:
    return ",\n".join("  (" + ", ".join(_q(c) for c in row) + ")" for row in rows)


def migration_sql(data: dict) -> str:
    pairs = [(e["id"], s) for e in data["engines"] for s in e["skills"]]
    return f"""-- BK-120 · Domains, skills, engines and eligible primary skills (FR-LIB-03).
-- Generated by tool/content/taxonomy_sync.py from docs/03-skill-taxonomy.md and ENGINES in
-- tool/content/validate.py. Do not edit: when the sources change, run the script with --write,
-- which adds a new migration. Full snapshot, idempotent.
-- The taxonomy is a draft pending specialist review (D6): approved_by_ref stays empty.
-- Engines that only accept drafts (D29) are 'planned': no import and no builder use yet.

insert into public.domains (code, display_order) values
{_rows((d["code"], d["order"]) for d in data["domains"])}
on conflict (code) do update set display_order = excluded.display_order;

insert into public.skills (id, domain_code, parent_skill_id, display_order) values
{_rows((s["id"], s["domain"], s["parent"], s["order"]) for s in data["skills"])}
on conflict (id) do update
  set domain_code = excluded.domain_code, parent_skill_id = excluded.parent_skill_id,
      display_order = excluded.display_order;

insert into public.engines (id, family, config_schema_version, status) values
{_rows((e["id"], e["family"], e["schema"], e["status"]) for e in data["engines"])}
on conflict (id) do update
  set family = excluded.family, config_schema_version = excluded.config_schema_version,
      status = excluded.status;

-- Exactly these pairs: a skill an engine no longer accepts is removed.
delete from public.engine_skills where (engine_id, skill_id) not in (values
{_rows(pairs)}
);
insert into public.engine_skills (engine_id, skill_id) values
{_rows(pairs)}
on conflict (engine_id, skill_id) do nothing;
"""


def fixture_sql(data: dict, migration_name: str) -> str:
    body = json.dumps(data, sort_keys=True, separators=(",", ":"))
    if "'" in body or "\\" in body:
        raise SourceError("unexpected quote or backslash in the taxonomy")
    return (
        "-- Generated by tool/content/taxonomy_sync.py (BK-120). Do not edit.\n"
        f"\\set taxonomy_migration '../../migrations/{migration_name}'\n"
        f"\\set taxonomy '{body}'\n"
    )


def latest_migration(folder: str = MIGRATIONS) -> str | None:
    files = sorted(glob.glob(os.path.join(folder, "*" + SUFFIX)))
    return files[-1] if files else None


def _read(path: str) -> str:
    # Universal newlines: a Windows checkout may hold CRLF.
    with open(path, encoding="utf-8") as f:
        return f.read()


def _write(path: str, text: str) -> None:
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def check(data: dict, migrations: str = MIGRATIONS, fixture: str = FIXTURE) -> list[str]:
    """What is behind the sources (empty: all in step)."""
    latest = latest_migration(migrations)
    if latest is None:
        return [f"no *{SUFFIX} migration"]
    problems = []
    if _read(latest) != migration_sql(data):
        problems.append(f"{os.path.basename(latest)} differs from the taxonomy document or ENGINES")
    if not os.path.isfile(fixture) or _read(fixture) != fixture_sql(data, os.path.basename(latest)):
        problems.append(f"{os.path.basename(fixture)} is not up to date")
    return problems


def write(data: dict, timestamp: str, migrations: str = MIGRATIONS, fixture: str = FIXTURE) -> list[str]:
    written = []
    path = latest_migration(migrations)
    if path is None or _read(path) != migration_sql(data):
        newest = max((os.path.basename(p)[:14] for p in glob.glob(os.path.join(migrations, "*.sql"))), default="")
        if timestamp <= newest:
            raise SourceError(f"timestamp {timestamp} is not after the newest migration ({newest}); use --timestamp")
        path = os.path.join(migrations, timestamp + SUFFIX)
        _write(path, migration_sql(data))
        written.append(path)
    _write(fixture, fixture_sql(data, os.path.basename(path)))
    return written + [fixture]


def _timestamp(value: str) -> str:
    if not re.fullmatch(r"[0-9]{14}", value):
        raise argparse.ArgumentTypeError("expected YYYYMMDDHHMMSS")
    return value


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Taxonomy and engines as a database migration (BK-120).")
    mode = ap.add_mutually_exclusive_group(required=True)
    mode.add_argument("--check", action="store_true", help="fail when the migration or the fixture is behind the sources")
    mode.add_argument("--write", action="store_true", help="write a new migration if needed, and the test fixture")
    ap.add_argument("--timestamp", type=_timestamp, default=None, help="migration timestamp (default: now, UTC)")
    args = ap.parse_args(argv)
    try:
        data = build()
        if args.write:
            now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%d%H%M%S")
            for p in write(data, args.timestamp or now):
                print(f"wrote {os.path.relpath(p, REPO)}")
            return 0
        problems = check(data)
    except SourceError as e:
        print(f"ERROR {e}", file=sys.stderr)
        return 1
    for p in problems:
        print(f"ERROR {p}: run python3 tool/content/taxonomy_sync.py --write", file=sys.stderr)
    if not problems:
        print(f"Taxonomy in step: {len(data['domains'])} domains, {len(data['skills'])} skills, {len(data['engines'])} engines.")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
