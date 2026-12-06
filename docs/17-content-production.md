# 17 – Educational content production strategy

- Backlog: BK-026 · Phase 1 · Batch 05
- Status: Draft for user review
- Date: 2026-12-06
- Depends on: D5 (decided: "Solo io con Claude Code"), D6 (open), D7 (open), D17, D18, D25, D28 (decided)
- Sources: `docs/brief-center.md` (B§), `docs/brief.md` (risk "content bottleneck"), CLAUDE.md §7 (CL§7), `design/asset-style.md` (STYLE), `docs/project/ASSET_REQUESTS.md` (AR), `docs/04-game-engine-catalog.md` (CAT), `docs/09-non-functional-requirements.md` (NFR), `docs/11-database-model.md` (DB), `docs/12-architecture.md` (ARCH), `docs/01-market-analysis.md` (MKT).

Labels (CL§10): **[Suggestion]** = Claude's proposal · **[Unverified]** = fact not confirmed · **[Assumption – pending Dx]** = depends on an open decision.

---

## 1. Why this document

The project plan names the content bottleneck as a main risk: "25 engines need thousands of images and audio clips in two languages" and "engines ready but empty" (brief.md, Risks). The engines are code; each exercise is **engine + configuration + content** (CAT§1.2). After the first three engine families exist, the cost of each extra engine is mostly content (CAT§5.3). This document defines how content is made, checked, stored and versioned by a team of one person with Claude Code (D5).

Content types:

| Type | Example | Made by |
| --- | --- | --- |
| Activity config (JSON) | `ACT-MEM-0001` | Claude Code drafts, user commits (D28) |
| Content set (JSON) | `CS-ANIMALS-01`: items, tags, picture and audio refs | Claude Code drafts |
| Locale texts | Instruction text keys, objectives, specialist notes, parent guidance (ar, en) | Claude Code drafts; language review |
| Images | Item pictures, bins, card back, scenes | User with ChatGPT (D25), Claude Code writes the prompts |
| Audio | Instructions, item words, category names, feedback, environmental sounds | TTS for drafts, recorded voice for release (D18) |
| Asset manifest | List of files with format, size, origin, licence, locale, variant | Claude Code generates; validator checks |

---

## 2. Who does what (given D5)

D5: the user builds alone with Claude Code. Clinical approval needs a specialist (D6, open). Voice recording needs a speaker of Egyptian Arabic (D18 decided the method, not the person).

| Step | Claude Code | User | Clinical owner (D6) | Voice talent |
| --- | --- | --- | --- | --- |
| Pick skills and engines for a content batch | Proposes from taxonomy and MVP scope | Approves the batch | Confirms skills, levels | – |
| Item lists and tags | Drafts (culturally familiar items for Egypt [Suggestion]) | Reviews | Reviews fit and level | – |
| Activity JSON and content sets | Writes, validates locally | Commits | Reviews (see `docs/18-specialist-review.md`) | – |
| Arabic and English texts | Drafts (Egyptian Arabic for child audio scripts) | Reviews | Language and clinical review | – |
| Image prompts | Writes `AR-xxx` requests with the style block | Generates in ChatGPT, delivers PNGs | Reviews pictures for clarity and cultural fit | – |
| Image processing | Checks spec, resizes, converts, writes manifest | – | – | – |
| Audio scripts | Writes recording script per batch (ID, text, tone note) | – | Approves wording | Records |
| TTS drafts | Generates if a TTS tool is available in the environment **[Unverified]**; otherwise the user generates them | Possibly | – | – |
| Recording | – | Organises session | – | Records Egyptian Arabic (and English, if in scope) |
| Audio processing | Trims, normalises, converts, names, writes manifest [Suggestion – needs audio tooling in the environment, Unverified] | – | – | – |
| Review and approval | Prepares checklist and preview | Publishes as admin | Approves | – |

[Assumption – pending D6] Until a clinical owner is named, content can reach `in_review` but not `approved`; no content is assigned to real children.

Candidate decision: **who records the voice** (section 13, Q1).

---

## 3. Images (ChatGPT workflow)

### 3.1 Workflow

1. Claude Code adds a request to `docs/project/ASSET_REQUESTS.md` (CL§7 template) with: files needed, format, destination, acceptance, and a ready-to-paste prompt that **starts with the style block** of `design/asset-style.md` (Block A for characters, scenes, decorations; Block B for icons and objects).
2. The user pastes the prompt in ChatGPT, one asset per prompt when consistency matters (CL§7), asks for a transparent PNG, and saves the file with the requested name.
3. The user drops the files into an inbox folder [Suggestion: `design/inbox/AR-xxx/`, not committed until checked] and tells Claude Code.
4. Claude Code checks: size, transparency, padding, palette, no text or letters, no known characters, readable at target size; resizes and converts (section 6); adds manifest entries with origin and licence notes; marks the request `Integrated` or lists defects for a re-generation.
5. Pictures used inside exercises go through the content review (`docs/18-specialist-review.md`), because a clear picture is part of the exercise, not only decoration.

### 3.2 Exercise-picture rules (in addition to STYLE §5)

- **One object, plain background, centred**, so the child can identify it without clutter [Suggestion].
- **Families for the MVP engines** [Suggestion]: item pictures use Block B (soft 3D object) for objects and Block A for animals or people, chosen per content set and kept the same within a set.
- **Near-identical variants** for match identical (CAT engine 4): generated from the same prompt with one stated change (colour, rotation, missing detail). Rotation and mirror variants can be made by Claude Code from the base file, colour variants usually need a new generation [Suggestion].
- **Colour is never the only difference between answer options**, except in colour tasks (STYLE §5, NFR-A11Y-05).
- **Culturally familiar items** in Egypt (food, clothes, household objects) [Suggestion], checked in cultural review.
- **No text, letters or numbers** inside images; letters and numerals are rendered by Flutter (CL§7, D16, D43).
- Content images are **not mirrored in RTL** by default (`mirror_in_rtl = false`, CAT§2.8).

### 3.3 Rights note

- The user confirms the usage rights of generated images under the ChatGPT/OpenAI terms that apply to their account (CL§7). Claude Code does not state what those terms allow **[Unverified]**.
- Each asset records `origin_note` (e.g. "ChatGPT image generation, AR-012, 2027-01-10") and `licence_note` (e.g. "user-confirmed under account terms, date") in the manifest and in `media_assets` (DB§11.4). Publishing is blocked without them (FR-LIB-10, NFR-CONT-05).
- Images are original: no known characters, brands or copyrighted designs (B§12, CL§7). A reviewer who sees a resemblance rejects the asset.
- Whether the center needs a written record of AI origin for its own policies or for the store listing is for the legal consultant [Assumption – pending D7].

---

## 4. Audio

### 4.1 Egyptian Arabic voice-over (required) and English audio (optional)

- The brief requires **Egyptian Arabic voice instructions** and calls English support optional (B§12). MKT§4 point 1 found no checked special-needs app stating Egyptian Arabic audio; voice quality is a known risk (MKT§6 risk 5).
- **D18:** TTS for drafts, recorded voice for released content. A version with TTS audio cannot be approved or published (FR-LIB-10, DB§8.2 trigger).
- **English audio:** an activity offers English only if it declares `en` in `locales`; then English audio is required for every instruction (NFR-L10N-05, FR-LC-02). [Suggestion] MVP release content is Arabic first; English is added per activity when a recorded English voice is available, so English never blocks the Arabic release.

### 4.2 Recording scripts

Claude Code produces one script per recording session [Suggestion]:

| Clip ID | Locale | Text (as spoken) | Context / tone | Max length | Used in |
| --- | --- | --- | --- | --- | --- |
| `instr_memory_find_pairs` | ar | (Egyptian Arabic text) | Calm, slow, friendly | short | ACT-MEM-* |
| `word_cat` | ar | (word) | Neutral naming | one word | CS-ANIMALS-01 |

Rules [Suggestion]:
- Short instructions: one action per sentence; same wording for the same action across engines, so children learn it once.
- Item words recorded in isolation, neutral pitch, so the same clip works in every engine.
- Feedback clips are warm and calm; "try again" is neutral, never disappointed (NFR-SAFE-02).
- Dialect: Egyptian colloquial for child instructions; whether sentence content uses colloquial or Modern Standard Arabic is open (CAT Q7) and decided per activity with the clinical owner.
- **Adult voices only**; no child voices are recorded [Suggestion] (avoids consent questions for minors and NFR-PRIV-02 concerns).
- The voice talent signs a written release for the use of the recordings in the app; wording by the legal consultant [Assumption – pending D7].

### 4.3 Audio technical specs [Suggestion – to confirm with the first sample and the chosen audio player plugin]

| Item | Proposal |
| --- | --- |
| Master | WAV, mono, 48 kHz, 24-bit; kept outside the app bundle (section 7.3) |
| Delivery to app | Compressed mono format supported on Android, iOS and web by the chosen player plugin (AAC in `.m4a` or MP3); bitrate chosen after a listening test on a low-end phone **[Unverified – plugin support]** |
| Loudness | One loudness target for all clips, so no clip is suddenly louder (NFR-CONT-04); exact value set after the first listening test |
| Silence | Short, equal lead-in and tail silence trimmed to a fixed value |
| Environmental sounds | Locale-neutral (`locale = null`); from recordings the user makes, or a library whose licence allows app use; licence note required |
| TTS drafts | Same naming with `audio_origin = tts`; stored only in drafts (`content-drafts` bucket, DB§13) |

---

## 5. Asset manifests per engine

### 5.1 What each MVP engine needs

MVP engines per CAT§7 (final list in BK-023): memory cards, odd one out, match identical, sort into categories, sound–picture match.

| Engine | Images | Audio (per locale unless noted) | Tags the content set must carry |
| --- | --- | --- | --- |
| 1 Memory cards `ENG.MEMORY_CARDS` | One picture per pair; card back (shared) | Instruction; item word on flip (`itemNameOnFlip`) | `category` |
| 2 Odd one out `ENG.ODD_ONE_OUT` | Item sets; perceptual sets (colour, shape, size) can be drawn in code | Instruction; item words for the "name the items" hint | `category`, `colour`, `shape`, `size`, `function` |
| 4 Match identical `ENG.MATCH_IDENTICAL` | Base picture + near-identical variants | Instruction | `variant_of`, `variation` (colour, rotation, detail) |
| 7 Sort into categories `ENG.CATEGORY_SORT` | Items + one bin picture per category | Instruction; item words; category names | `category` |
| 6 Sound–picture `ENG.SOUND_PICTURE` | Pictures matching each sound or word | **Audio heavy:** spoken words; environmental sounds (locale-neutral); letter sounds later | `soundType`, `category`, acoustic-similarity group |

Shared across engines: feedback clips (positive, try again, activity done), reward art (outside content sets), hint audio that reuses item words.

### 5.2 Manifest format [Suggestion]

One manifest per content set, next to it in `content/shared/content-sets/`, generated by a script and checked by the validator (ARCH§8.4):

```json
{
  "contentSetId": "CS-ANIMALS-01",
  "version": 2,
  "assets": [
    {
      "file": "shared/images/animals/img_animals_cat.webp",
      "kind": "image", "locale": null, "variant": "base",
      "widthPx": 512, "heightPx": 512, "bytes": null, "sha256": null,
      "mirrorInRtl": false,
      "origin": "ChatGPT image generation, AR-012, 2027-01-10",
      "licence": "user-confirmed under account terms, 2027-01-10",
      "aiGenerated": true
    },
    {
      "file": "ar/audio/words/aud_ar_word_cat.m4a",
      "kind": "audio", "locale": "ar", "audioOrigin": "recorded",
      "durationMs": null, "bytes": null, "sha256": null,
      "origin": "Recording session REC-ar-003", "licence": "voice release VR-001",
      "aiGenerated": false
    }
  ]
}
```

`bytes`, `sha256` and dimensions are filled by the script, never by hand. Fields map to `media_assets` (DB§11.4) at publish.

---

## 6. Naming, formats and sizes

### 6.1 Naming [Suggestion]

Lowercase ASCII, underscores, no spaces, no personal names, no Arabic characters in file names (safer across tools and storage paths).

| Kind | Pattern | Example |
| --- | --- | --- |
| Item image | `img_<set>_<item>[_<variant>].webp` | `img_animals_cat.webp`, `img_animals_cat_rot90.webp` |
| Low-stimulation / high-contrast variant | `…_lowstim`, `…_hc` | `img_animals_cat_hc.webp` |
| Bin / category picture | `img_bin_<category>.webp` | `img_bin_fruit.webp` |
| Instruction audio | `aud_<locale>_instr_<engine>_<action>.m4a` | `aud_ar_instr_memory_find_pairs.m4a` |
| Item word | `aud_<locale>_word_<item>.m4a` | `aud_en_word_cat.m4a` |
| Category name | `aud_<locale>_cat_<category>.m4a` | `aud_ar_cat_fruit.m4a` |
| Feedback | `aud_<locale>_fb_<kind>_<n>.m4a` | `aud_ar_fb_tryagain_1.m4a` |
| Environmental sound | `snd_<item>.m4a` (locale-neutral) | `snd_cat_meow.m4a` |
| IDs | `ACT-<ENG>-<nnnn>`, `CS-<SET>-<nn>` (CAT§2.10) | `ACT-MEM-0001`, `CS-ANIMALS-01` |

In Storage, files are stored by content hash (`global/<sha256>.<ext>`, DB§13); the human-readable name stays in the repository and the manifest.

### 6.2 Formats and sizes [Suggestion]

| Asset | Master (from ChatGPT) | Delivered in app | Notes |
| --- | --- | --- | --- |
| Item picture | PNG, transparent, 1024 × 1024 (STYLE §4) | 512 × 512, transparent, WebP or PNG | WebP decoding support in Flutter on all targets to confirm **[Unverified]**; 512 px is enough for cards on tablets at 2× [Suggestion – check on `ipad13`] |
| Bin picture | PNG 1024 | 512 | – |
| Card back | PNG 1024 | 512 | One shared file |
| Scene (later engines) | PNG 1600 × 1200 (STYLE §4) | 1600 × 1200 | Not needed for the MVP five |
| Instruction / word audio | WAV master | Compressed mono (4.3) | – |

**Budgets** (NFR-PERF-05): a per-activity download budget is set after measuring the first real content set; the validator then fails any activity above it. No sizes are guessed here.

---

## 7. Storage per locale and versioning

### 7.1 Repository layout (D17, D28) [Suggestion]

```
content/
  shared/
    activities/ACT-MEM-0001.json        # locale-neutral config (CAT§2.2)
    content-sets/CS-ANIMALS-01.json     # items, tags, picture refs
    content-sets/CS-ANIMALS-01.manifest.json
    images/animals/img_animals_cat.webp
    sounds/snd_cat_meow.m4a             # locale-neutral audio
  ar/
    activities/ACT-MEM-0001.json        # texts: objective, instructions, notes, parent guidance
    audio/instr/… audio/words/… audio/fb/…
  en/
    activities/ACT-MEM-0001.json
    audio/…
```

`content/README.md` still says "one folder per locale"; it should be updated to D17 by the orchestrator. An ar-only activity has no `en/` file and declares `locales: ["ar"]` (NFR-L10N-10).

### 7.2 Backend

At publish, files go to the `content-media` bucket (DB§13); rows are written to `media_assets`, `content_set_versions`, `activity_versions`, `activity_version_locales` (DB§8.2). Drafts and TTS live in `content-drafts`.

### 7.3 Large files

- Audio and image files make the repository grow with every version. GitHub limits large files and recommends Git LFS for them **[Unverified – check current limits]**.
- [Suggestion] Commit only delivery files (WebP/PNG 512, compressed audio) to `content/`; keep masters (PNG 1024, WAV) in a separate backed-up folder or storage outside the repository, referenced by ID in the manifest. Candidate decision Q3.

### 7.4 Versioning

- Assets are **immutable**: a changed picture or clip is a new file with a new hash; the old one stays for old versions.
- Any change to items, pictures or audio → new `content_set_versions.version`; any change to config or texts → new `activity_versions.version` (FR-LIB-06, NFR-CONT-02).
- Approved versions cannot be edited (DB§8.2 trigger); results keep the version they were played with (FR-SY-06).
- A git commit per content batch, message `BK-xxx: content <set or activity IDs>` [Suggestion].

---

## 8. Capacity estimate for the 5 MVP engines (counts only)

All numbers below are **[Suggestion]** planning values derived from stated assumptions; they are not commitments, and no hours or costs are estimated. The clinical owner (D6) and BK-023 may change every input.

**Assumptions for the starter library:**
- 6 shared content sets of everyday items (e.g. animals, food, household objects, clothes, vehicles, toys), **12 items each**, reused by all five engines.
- 4 items per set (24 in total) get **2 near-identical variants** each for match identical.
- 1 bin picture per set category (6).
- **2 locales** for audio: ar required; en counted separately because it is optional.
- 4 instruction variants per engine (different actions and difficulty wording).
- 5 activity configs per engine (different difficulty values and content sets).

| Item | Formula | Count |
| --- | --- | --- |
| Base item pictures | 6 sets × 12 | **72** |
| Near-identical variants | 24 × 2 | **48** (part can be made in code: rotations) |
| Bin pictures | 6 | **6** |
| Card back | 1 | **1** |
| **Images total** | | **127** (+ low-stimulation / high-contrast variants only where needed, NFR-CONT-07) |
| Item words | 72 per locale | **72 ar** (+ 72 en) |
| Category names | 6 per locale | **6 ar** (+ 6 en) |
| Instructions | 5 engines × 4 per locale | **20 ar** (+ 20 en) |
| Feedback clips | 8 per locale [Suggestion] | **8 ar** (+ 8 en) |
| Environmental sounds | for sound–picture, about a third of the items | **24** (locale-neutral) |
| **Audio total** | | **130 Arabic-or-neutral clips** (106 ar + 24 neutral); **+106 en** if English is in scope; plus an equal number of TTS drafts before recording (D18) |
| Activity configs | 5 engines × 5 | **25** shared configs + 25 ar locale files (+ 25 en) |
| Content sets + manifests | 6 | **6 + 6** |
| Asset requests | One AR per set of pictures (one prompt per picture inside) | **about 8 ARs** (6 sets, variants, bins + card back) |
| Review items | 25 activities + 6 content sets | **31 review records** per locale version |

Scale-up view: each further content set of 12 items adds about 12 pictures, 12 word clips per locale and new activity configs for any engine that uses it, with no code change (core principle). Engines after the MVP that need scenes, paths or sentence cards (CAT§4) add new asset kinds and are estimated when they are scheduled.

---

## 9. Quality checks

### 9.1 Automatic (validator, ARCH§8.4; `docs/16-testing-strategy.md` §3.7)

- File exists for every reference and declared locale; naming pattern; format and dimensions; transparency where required; size budget.
- Manifest complete: origin, licence, `aiGenerated`, `audioOrigin`; `sha256` matches the file.
- TTS only in `draft`; audio present for every instruction in each declared locale.
- No duplicate IDs; versions incremented on change.

### 9.2 Manual (checklist in `docs/18-specialist-review.md`)

| Images | Audio |
| --- | --- |
| Matches STYLE family; same style within a set | Correct dialect (Egyptian Arabic) and natural pronunciation |
| No text, letters, numbers, watermark | Matches the text key exactly |
| Object recognisable at the size shown on `phone_small` | Clear, no noise, no clipping, consistent loudness |
| No AI artefacts (extra limbs, broken shapes, glyph-like marks) | Calm, friendly tone; neutral "try again" |
| Culturally familiar; no stereotypes | Same voice across a set [Suggestion] |
| Works in low-stimulation and high-contrast modes | Not too fast for the target children (clinical owner judges) |
| Variants differ only in the intended feature | – |

---

## 10. Production flow per content batch [Suggestion]

1. **Plan:** user approves a content batch (skills, engines, sets) as a backlog item labelled `type:content`.
2. **Draft:** Claude Code writes item lists, configs, texts, recording script and AR prompts; validator passes with placeholders and TTS.
3. **Generate:** user creates images in ChatGPT; Claude Code integrates them.
4. **Review 1 (content):** clinical, language and cultural review of configs, texts and pictures on TTS (see `docs/18-specialist-review.md`).
5. **Record:** voice session from the approved script.
6. **Integrate audio:** Claude Code replaces TTS, validator passes with `audio_origin = recorded`.
7. **Review 2 (final):** listening check and preview on devices → `approved`.
8. **Publish:** admin publishes from W10 → assignable.

Recording after review 1 avoids recording texts that change.

---

## 11. Risks

| Risk | Mitigation [Suggestion] |
| --- | --- |
| Reviewer time (D6 open) | Batch reviews in a fixed weekly slot (brief.md, Risks); review per content set, not per file |
| Inconsistent images across ChatGPT sessions | Style blocks, fixed descriptions, one set per session, reject and regenerate early |
| Voice talent availability | Record in batches from complete scripts; keep the same speaker per set |
| Repository growth | Masters outside the repo (7.3) |
| English slows Arabic release | Arabic-first; English per activity when ready (4.1) |

---

## 12. Traceability

| Requirement | Section |
| --- | --- |
| B§12 Egyptian Arabic voice, optional English, original illustrated assets | 3, 4 |
| D17 one config, per-locale texts and audio | 7.1 |
| D18 TTS drafts, recorded release | 4 |
| D25 ChatGPT images via prompts | 3 |
| D28 JSON authoring | 1, 7 |
| NFR-CONT-03/04/05/07, NFR-PERF-05, NFR-L10N-05/10 | 4, 5, 6, 9 |
| FR-LIB-06/10 | 3.3, 7.4 |

## 13. Open questions (candidate decisions)

| # | Question | Options | Recommendation |
| --- | --- | --- | --- |
| Q1 | Who records the Egyptian Arabic voice (and English, if any)? | A) A specialist at the center B) Paid voice talent C) The user / a family member (adult) | A or B; same speaker for the MVP library [Suggestion] |
| Q2 | Is English audio part of the MVP release content? | A) Arabic only, English later B) Both from the start | A [Suggestion] |
| Q3 | Where are image and audio masters kept? | A) In the repo (Git LFS) B) Outside the repo in backed-up storage | B [Suggestion] |
| Q4 | Delivery formats: WebP for pictures and AAC/M4A for audio? | A) Yes, after a device test B) PNG and MP3 | A after test [Suggestion] |
| Q5 | Which TTS tool for Arabic drafts, if any? | To be proposed after checking what is available and its terms | Open [Unverified] |
| Q6 | Accept the starter library sizes of section 8? | A) Accept B) Change with the clinical owner | B [Suggestion] |

## 14. Assumptions

- [Assumption – pending D6] A clinical owner reviews all content before `approved`.
- [Assumption – pending D7] Voice release form and any AI-origin disclosure are worded by the legal consultant.
- Content drafted by Claude Code and images from ChatGPT are treated as AI-generated content (`aiGenerated = true`) and follow the same approval (NFR-SAFE-08, B§10).
- The MVP engine list is CAT§7 until BK-023 fixes it.
