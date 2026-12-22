# Content bundle format (BK-060)

A **content bundle** is one published activity version with everything a device or the
backend needs to play it: the shared activity config, its content set, the texts of every
declared locale and the list of asset files. It is built by `tool/content/publish.py` from
`content/` (D17) and imported into the backend by `public.import_content_bundle(jsonb)`
(docs/12 §8.4 "Publish", §8.5). The device plays it with the same loader rules as the
bundled content (`ActivityConfig`, `ContentSet`, `ContentStrings` in `packages/game_engine`).

## File

`<out>/bundles/<activityId>@<version>.json`, UTF-8 (`ensure_ascii` false), keys sorted, two-space
indent, LF, newline at the end. Default `<out>`: `build/content-bundles/` (ignored by git).
Asset files are copied to `<out>/storage/global/<sha256>.<ext>` (stored by content hash, DB §13).
`tool/content/upload.py` sends them to the bucket `content-media` under the same path, then calls the import (BK-120).

```json
{
  "bundleFormat": 1,
  "activityId": "ACT-ODD_OBJECT-0002",
  "version": 1,
  "configSha256": "<sha256 of the canonical activity JSON: keys sorted, separators (',', ':'), UTF-8, ensure_ascii false>",
  "activity": { "...": "content/shared/activities/<activityId>.json, as is" },
  "contentSet": { "...": "content/shared/content-sets/<contentSetId>.json, as is" },
  "texts": {
    "ar": {
      "activity": { "...": "content/ar/activities/<activityId>.json" },
      "contentSet": { "...": "content/ar/content-sets/<contentSetId>.json" }
    },
    "en": { "activity": {}, "contentSet": {} }
  },
  "assets": [
    {
      "file": "shared/images/fruit/apple_red.webp",
      "storagePath": "global/<sha256>.webp",
      "kind": "image",
      "locale": null,
      "bytes": 12345,
      "sha256": "<hex>",
      "widthPx": 512,
      "heightPx": 512,
      "audioOrigin": null,
      "origin": "Codex CLI image generation (D73), AR-028; 512 px WebP of the 1024 px original (BK-117)",
      "licence": "user-confirmed under ChatGPT account terms (CLAUDE.md §7)",
      "aiGenerated": true
    }
  ]
}
```

- `texts` has one entry per locale in `activity.locales`.
- `contentSet` and `texts.<locale>.contentSet` hold the whole content set (all items), as the
  device loader reads it; `texts.<locale>.contentSet` is `{}` when the locale has no file.
- `assets` lists only the files the activity uses (`activity_assets()` in `validate.py`, also the
  selection of the asset budget): the pictures and the item audio (declared locales only) of the
  content-set items selected by `contentRef.itemTags` plus the items `engineParams` names by ID, and
  the instruction audio (`audio`, `audioGirl`, and `demoAnimation` when it is a picture or audio file)
  of each declared locale. Sorted by `file`; each file once.
- `kind` is `image` or `audio`; `locale` is `null` for `shared/…` files, else `ar` / `en`.
- `audioOrigin` is `recorded` or `tts` for audio, `null` for images. Values for `origin`,
  `licence`, `aiGenerated`, `audioOrigin`, `widthPx`, `heightPx`, `bytes`, `sha256` come from
  `content/manifest.json` (BK-115); `bytes` and `sha256` are checked against the file.

## Rules (FR-LIB-10, NFR-CONT-01, NFR-CONT-04)

- `publish.py` refuses an activity whose `review.status` is not `approved`.
- `publish.py` refuses an activity that uses any asset with `audioOrigin: "tts"`.
- `publish.py` runs the validator first (on `--content-root`; the app-copy check only when that is
  the repository's `content/`) and refuses on any validator error, an activity that is not in the
  content, or a used file that is missing or has no manifest entry. Exit code 1 on every refusal.
- The backend import refuses the same two cases again (defence in depth), and refuses a
  different config for an `activityId` + `version` that already exists (versions are
  immutable); importing the identical bundle again changes nothing.
- The import refuses a primary skill the engine does not accept (`engine_skills`, BK-120) and an engine, domain or
  skill the backend does not know.
- The import inserts the version as `in_review`: clinical approval and publication stay the
  W10 steps in the backend (`review_activity`, docs/18).

## Gate G3 fixture

`tool/content/fixtures/g3/` holds a fictional `content/` overlay with one new activity for an
existing preset (no `.dart` change). The G3 test copies `content/`, adds the overlay, validates,
publishes, and writes:

- `tool/content/fixtures/g3/bundles/<activityId>@<version>.json` – played by the Dart G3 test
  (`apps/binaa_app/test/g3_json_only_test.dart`), which plays **every** bundle in that folder;
- `backend/supabase/tests/fixtures/g3_bundle.sql` – a `--` comment line, then
  `\set g3_bundle '<bundle json>'`, read by the SQL test with `\ir`. The JSON is on one line
  (keys sorted, separators `,` `:`, UTF-8); inside the quotes every `'` is written `''` and every
  `\` is written `\\`, because psql reads both as escapes in a quoted meta-command argument. The
  SQL test uses it as `:'g3_bundle'::jsonb`.

The fixture activity is `ACT-ODD_OBJECT-0901` (`ENG.ODD_ONE_OUT` on `CS-OBJECTS-01`, basis `group`,
three cards, all 36 pictures), `approved` by a fictional reviewer. `tool/content/tests/test_g3_publish.py`
rebuilds both files and fails when the committed copies differ (line endings aside); regenerate with
`python3 tool/content/publish.py --regenerate-g3` and commit both.
