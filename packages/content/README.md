# content (`benaa_content`)

Dart tooling for the activity library in the root `content/` folder (BK-053,
docs/12-architecture.md 5.1 and 8.4). Pure Dart; no third-party runtime
dependency (SHA-256 and the JSON Schema subset are implemented here, so
nothing needs adding to `tool/checks/allowed_dependencies.txt`).

## What is here

| Path | Content |
| --- | --- |
| `schemas/v1/activity.schema.json` | Shared, locale-neutral activity config (docs/04 2.2, FR-LIB-02, D17) |
| `schemas/v1/activity-locale.schema.json` | Per-locale objective, instructions (text + audio) and specialist notes |
| `schemas/v1/content-set.schema.json` | Content set: items, pictures, sounds, tags, bins (docs/04 2.3) |
| `schemas/v1/content-set-locale.schema.json` | Per-locale item and category labels and spoken words |
| `schemas/v1/manifest.schema.json` | Asset manifest (docs/17 5.2, maps to `media_assets`) |
| `schemas/v1/budgets.schema.json` | Asset budgets (NFR-PERF-05) |
| `schemas/v1/engine-params/ENG.*.schema.json` | One `engineParams` schema per MVP preset: `ENG.ODD_ONE_OUT`, `ENG.SOUND_PICTURE`, `ENG.MATCH_IDENTICAL`, `ENG.MEMORY_CARDS`, `ENG.CATEGORY_SORT` (docs/04 4.2, docs/14 section 4) |
| `registry/skills.json` | The 64 skill IDs of docs/03 (checked against the doc by a test) |
| `registry/engines.json` | The 25 catalog engine IDs, and per MVP preset: family, eligible skills, `maxSchemaVersion`, params schema (checked against docs/04 4.1 by a test) |
| `bin/validate.dart` | The validator CLI |
| `ci/content-job.yml` | CI `content` job, to be merged into `.github/workflows/ci.yml` |
| `test/fixtures/broken/` | A copy of the sample library with deliberate errors |

Schemas are versioned by folder (`v1`) and by the `schemaVersion` field of each
file. A schema may not contain `default`: every value is written by the author
and set by the specialist, never by code (NFR-CONT-06). Parameter minimums are
structural only (for example two pairs for a pairing game), never clinical.

## Usage

```sh
dart run benaa_content:validate                 # from anywhere in the repository
dart run benaa_content:validate path/to/content
dart run benaa_content:validate --fill-manifests  # write bytes, sha256, PNG size, then validate
dart run benaa_content:validate --fatal-warnings --quiet
dart run benaa_content:validate --base-ref HEAD~1     # version check vs another ref
```

Output: one line per problem, then a summary. Exit code 0 = valid, 1 = errors
(or warnings with `--fatal-warnings`), 2 = usage or setup error.

```
error   [engine-params] shared/activities/ACT-ODD-0901.json $.engineParams.itemsPerTrial: expected integer, got string "4" (ENG.ODD_ONE_OUT)
error   [skill-eligible] shared/activities/ACT-MEM-0901.json $.targetSkills.primary: AUD.ENV is not eligible for ENG.MEMORY_CARDS (eligible: ATT.SUS, ATT.VIS, COG.MEM, VIS.DSC, VIS.MEM; FR-LIB-03)
```

## Checks

| Check (code) | Rule | Source |
| --- | --- | --- |
| `json`, `schema`, `id`, `layout` | Valid JSON; matches its v1 schema; ID equals file name; files in the D17 layout | NFR-MAINT-04, docs/17 7.1 |
| `engine`, `engine-params` | Engine is in the catalog and has a preset; `engineParams` matches the preset schema | docs/12 8.4 (1)–(3) |
| `skill`, `skill-eligible`, `domain` | Skill IDs exist in docs/03; primary skill eligible for the engine; `domain` = domain of the primary skill [Suggestion] | FR-LIB-03 |
| `locale-missing`, `locale-extra`, `locale-path`, `version` | One locale file per listed locale (and none for others); labels for every item and category; audio paths in the right locale folder; versions match | FR-LIB-08, NFR-CONT-03, NFR-L10N-05, NFR-L10N-10 |
| `content-ref`, `capacity`, `engine-content` | Content set exists at the referenced version and has the activity's locales; enough items for the parameters; engine needs met (sounds, word audio, tags, bins, variants) | docs/04 4.2, docs/17 5.1 |
| `asset-missing`, `manifest-missing`, `manifest`, `manifest-duplicate`, `asset-kind`, `asset-meta`, `naming`, `orphan` | Every referenced file exists and has one manifest entry with origin and licence; bytes, sha256 and PNG size match the file; naming per docs/17 6.1 (warning); unused files (warning) | NFR-CONT-05, docs/17 5.2, 6.1 |
| `tts-status`, `placeholder-status` | TTS audio and placeholder assets only in `draft` | D18, NFR-CONT-04, CLAUDE.md section 7 |
| `review`, `manifest-hash` | `approved` needs approver reference and date, an approved content set, and hashed assets | FR-LIB-07, NFR-CONT-01 |
| `adaptation` | Bounds name integer parameters, min <= max, value inside the bounds | docs/04 2.6 |
| `budget` | `content/budgets.json` exists; per-activity, per-set, per-file and image-size budgets (null = not checked) | NFR-PERF-05 |

Not yet checked: WebP image size; audio duration and loudness; asset files
changed in place without a manifest change.

### Version raised against the base ref (BK-109, docs/12 8.4 step 8)

The CLI compares every activity and content set with a git base ref
(`--base-ref <ref>`, default `origin/main`; `--no-version-check` turns it off).
A unit is the shared file plus its `*.manifest.json` and locale files.

- Changed (JSON compared after parsing; `version` ignored; `review` ignored
  unless the base was `approved`; a locale file added or removed counts) and
  the base `review.status` is not `draft` → `version` must be higher:
  `error [version] shared/activities/ACT-MEM-0001.json $.version: activity changed since origin/main (changed: ar/activities/ACT-MEM-0001.json) but version is still 1 (old version 1, review.status "in_review" there); set version to 2 ...`
- [Suggestion] Draft-only changes need no new version: a draft was never
  reviewed or published. Once `in_review`, `changes_requested` or
  `approved`, review records and results refer to the version (docs/17 7.4).
- A lower `version` than on the base is always an error. New activities and
  content sets are fine; deleted ones are not reported.
- Base ref missing (shallow clone, first commit, not a git repository):
  `warning: version check against <ref> skipped: ...` – not counted for
  `--fatal-warnings`. CI checks out with `fetch-depth: 0` and uses the PR
  target branch, or the previous tip for a push to `main`.

Git access is behind `ContentHistory` (`GitContentHistory` runs `git`), so
tests use temporary git repositories or a fake.

## Tests

`dart test` (in this folder): SHA-256 vectors, the schema subset, registry
sync with docs/03 and docs/04, the sample library (valid, no warnings), the
broken fixture (each expected error at its exact JSON path, nothing else),
single-change mutations of a temporary copy, the CLI, and the version check
against temporary git repositories (`test/version_check_test.dart`).
