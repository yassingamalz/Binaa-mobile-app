# docs/legal – privacy policy and consent texts

**Status: DRAFT – needs legal review [Assumption – pending D7].** Nothing in this folder is in force.

These texts were drafted by Claude (an AI assistant) as input for the center's legal adviser. Claude is not a lawyer and **this is not legal advice**. The applicable law (Egypt PDPL 151/2020 and its Executive Regulations; GDPR where applicable) and every placeholder in `[square brackets]` must be checked and completed by the legal adviser (D7, NFR-PRIV-01, -07, -08, -09, -10).

## Contents

| File | Purpose | Used by |
| --- | --- | --- |
| `privacy_policy/2027-01-draft-1/en.md`, `ar.md` | Privacy policy for guardians (NFR-PRIV-10) | App settings, consent screen link, store listing |
| `processing_play_data/2027-01-draft-1/en.md`, `ar.md` | Consent text the guardian agrees to on screen A05 (FR-ID-09, NFR-PRIV-01) | A05, consent records |
| `in_app_summary.md` | Short summary and "draft" label for A05 (ar/en), copied into the ARB files | App l10n |

The Arabic texts were produced with Codex CLI from the English and reviewed for fidelity; the English is the reference while both are drafts. The legal adviser should review both languages.

## Versioning

- Version id of this set: **`2027-01-draft-1`**. A version id never changes meaning.
- A text becomes **immutable once published** in `consent_texts` (`published_at` set). After that only `retired_at` may change. The files of a published version are never edited.
- A change of wording = a **new version**: new folder `<purpose>/<new-version>/` with new `ar.md` and `en.md`, and new rows in `consent_texts`. The app then asks guardians again (docs/11 §16).
- Draft versions (`-draft-N`) are never published. After legal sign-off the final text gets a non-draft id (e.g. `2027-01-v1`) [Suggestion].

## Mapping to `consent_texts`

One row per purpose and locale (global texts, `center_id = null`):

| Column | Value |
| --- | --- |
| `purpose` | `privacy_policy` or `processing_play_data` |
| `version` | folder name, e.g. `2027-01-v1` |
| `locale` | `ar` or `en` |
| `body_path` | `global/<purpose>/<version>/<locale>.md` in the private storage bucket `consent-texts` |
| `body_sha256` | SHA-256 (hex) of the exact file bytes uploaded, e.g. `sha256sum en.md` |
| `published_at` | set by the admin at publication; `retired_at` set when superseded |

The file uploaded to storage must be byte-identical to the file in the repo (UTF-8, LF line endings) so the hash can be re-checked at any time.

## Publication rule

An admin publishes a version (upload to `consent-texts`, insert the `consent_texts` rows, set `published_at`) **only after written sign-off by the legal adviser**, and after the placeholders are filled. Until D7 is decided, no production child data is processed (NFR §15).
