# tool/content

Tools for the activity content in `content/` (D17).

| File | What it does |
| --- | --- |
| `bundle.py` | Copies `content/` into the app (`apps/binaa_app/assets/content/`) and prints the asset folders `pubspec.yaml` must list. |
| `validate.py` | BK-053 / BK-115 content validator. Run it before every content commit. CI job `content` (`.github/workflows/content.yml`) runs it on every pull request and push to `main`. |
| `manifest.py` | BK-115: writes `content/manifest.json`, one entry per picture and audio file (size, `sha256`, picture size, origin, licence, `aiGenerated`, `audioOrigin`). Run it after adding, changing or removing an asset; then fill in the human fields of new files. |
| `review_list.py` | D6: writes `docs/review/specialist-review-list.md`, the list the clinical specialist reviews. Run it after a change in `content/`, in the docs/03 skill names or in the docs/04 engine names; `--check` (and a test) fails when the list is out of date. |
| `publish.py` | BK-060: builds the content bundle of one **approved** activity (`BUNDLE_FORMAT.md`), refuses drafts and TTS audio, optionally writes it as a psql `\set` file. `--regenerate-g3` rebuilds the Gate G3 fixture. |
| `BUNDLE_FORMAT.md` | The bundle format shared with the backend import and the Dart G3 test. |
| `fixtures/g3/` | Gate G3 fixture: a fictional activity overlay (`content/`) and its committed bundle (`bundles/`). |
| `schemas/` | JSON Schemas: `activity.v1` (`content/shared/activities/`), `content-set.v1` (`content/shared/content-sets/`), `locale-strings.v1` (`content/<locale>/activities/` and `content-sets/`). Editors can use them for autocomplete. A new activity `schemaVersion` gets a new file. |
| `tests/` | Tests of the validator, the manifest and the publish step (standard `unittest`; about 3 minutes on Windows). |

## Run

From the repository root, Python 3.9 or newer, no packages to install:

```
python3 tool/content/manifest.py                    # after changing a picture or an audio file
python3 tool/content/validate.py --base origin/main # --base is optional: the version check needs it
python3 -m unittest discover -s tool/content/tests -v
python3 tool/content/publish.py ACT-ODD_OBJECT-0002 --out build/content-bundles [--sql FILE]
python3 tool/content/publish.py --regenerate-g3     # after changing content/ that the G3 activity uses
```

Every finding names the file and the JSON field, for example
`ERROR content/shared/activities/ACT-ODD_SHAPE-0001.json: engineParams.itemsPerTrial: must be <= 6`.
Exit code 1 when there is an error. `--warnings-as-errors` also fails on warnings, `--quiet-warnings` prints only errors.

## What is checked

- Every JSON file under `content/shared`, `content/ar`, `content/en` parses.
- Activities, content sets and locale texts match their schema (unknown fields are errors, so a typo is caught).
- The loader rules of the app that a schema cannot say (`ActivityConfig`, `ContentSet`, `ContentStrings` in `packages/game_engine`): an instruction for every declared locale, hint levels ascending, secondary skills not repeating the primary.
- File name equals the ID; activity, content-set and item IDs are unique.
- `engineId` is in the catalog (`docs/04` §4) **and** this app version has an engine for it; the primary skill is eligible for that engine; domain and skill IDs are in `docs/03-skill-taxonomy.md`.
- `engineParams` and the content set they need, as each engine preset's `validate()` does (`packages/engines/*`). Parameters an engine does not read are warnings.
- `contentRef.contentSetId` points to an existing content set; `itemTags` select at least one item.
- Texts: each declared locale has its `activities` and `content-sets` files; every key used (instruction, objective, specialist notes, bin labels, item labels) exists; `ar` and `en` have the same keys; locale files without a shared config are errors.
- Referenced files exist inside `content/`, under the right locale, with a type `bundle.py` copies. A missing picture is an **error**; missing audio is a **warning** (voices postponed, BK-061 / D18). PNG and WebP files must be real PNG / WebP.
- The app copy `apps/binaa_app/assets/content/` is identical to `content/` (`content/shared`, `ar`, `en`; `content/manifest.json` stays in the repository and is not copied), and `pubspec.yaml` lists every folder of it.
- Manifest (BK-115, docs/17 §5.2, §9.1): `content/manifest.json` has exactly one entry per picture (`.png`, `.webp`) and audio file (`.mp3`, `.m4a`) under `content/shared`, `ar`, `en`; `kind`, `locale`, `bytes`, `sha256`, `widthPx`, `heightPx` match the file; `origin` and `licence` are filled, `aiGenerated` is true or false, `audioOrigin` is `recorded` or `tts` for audio and null for pictures.
- TTS only in `draft` (NFR-CONT-04, D18): an activity that uses an audio file with `audioOrigin: "tts"` (instruction audio of a declared locale, or item audio of the items it selects) must have `review.status: "draft"`.
- Asset budget (NFR-PERF-05, docs/17 §6.2): the files an activity uses (the same selection as the bundle: pictures and audio of the selected items, items named in `engineParams`, instruction audio) are at most `BUDGET_BYTES_PER_ACTIVITY` (2 MiB, (D79, user 2026-12-22)). The run prints the largest activity.
- Version bump (docs/12 §8.4 (8)), only with `--base <git ref>`: an activity or content set whose shared JSON or `ar` / `en` texts differ from that ref (compared as JSON, so line endings do not count) has a greater `version` there. New files are fine. Without `--base`, or without git, the check is skipped with a note. CI uses `origin/main` on pull requests and `HEAD~1` on pushes to `main`.

## Not checked yet

- Picture transparency and the naming pattern of docs/17 §6.1 (existing files predate it).
- Audio duration and format details (docs/17 §4.3).

## Keeping the rules in step with the app

The engine rules in `validate.py` (`ENGINES`) are a copy of the Dart presets. The tests read the Dart sources and fail when the engine IDs, eligible skills, parameter ranges, drawn shapes, item colours, review statuses, schema version or `bundle.py` file types differ. When an engine is added in `packages/engines`, add it to `ENGINES` in the same pull request.
