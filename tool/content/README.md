# tool/content

Tools for the activity content in `content/` (D17).

| File | What it does |
| --- | --- |
| `bundle.py` | Copies `content/` into the app (`apps/benaa_app/assets/content/`) and prints the asset folders `pubspec.yaml` must list. |
| `validate.py` | BK-053 content validator. Run it before every content commit. CI job `content` (`.github/workflows/content.yml`) runs it on every pull request. |
| `schemas/` | JSON Schemas: `activity.v1` (`content/shared/activities/`), `content-set.v1` (`content/shared/content-sets/`), `locale-strings.v1` (`content/<locale>/activities/` and `content-sets/`). Editors can use them for autocomplete. A new activity `schemaVersion` gets a new file. |
| `tests/` | Tests of the validator (standard `unittest`). |

## Run

From the repository root, Python 3.9 or newer, no packages to install:

```
python3 tool/content/validate.py
python3 -m unittest discover -s tool/content/tests -v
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
- The app copy `apps/benaa_app/assets/content/` is identical to `content/`, and `pubspec.yaml` lists every folder of it.

## Not checked yet

- Asset size budgets (NFR-PERF-05): no budget is set yet (docs/17 §6.2).
- TTS audio only in `draft` (NFR-CONT-04): the content has no TTS flag or audio manifest yet.
- Manifests, licences and `sha256` (docs/17 §5.2, §9.1): no manifest files yet.
- `version` incremented when content changed compared with `main`.

## Keeping the rules in step with the app

The engine rules in `validate.py` (`ENGINES`) are a copy of the Dart presets. The tests read the Dart sources and fail when the engine IDs, eligible skills, parameter ranges, drawn shapes, item colours, review statuses, schema version or `bundle.py` file types differ. When an engine is added in `packages/engines`, add it to `ENGINES` in the same pull request.
