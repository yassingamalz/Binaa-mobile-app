# Activity and game engine catalog

> **Update 2026-12-06:** D3, D4 (option C), D14 (Supabase), D15 (families), D16, D17 (option B), D18 are now decided – see `docs/project/DECISIONS.md`. Assumptions below marked pending those decisions now match the decisions.

- Backlog: BK-013 · Phase 1 · Batch 02
- Label: `needs-specialist-review`
- Status: **Draft, pending specialist review (D6) and decision D3 (game framework).**
- Sources: `docs/brief-center.md` sections 5, 6, 8, 9, 11, 12 (center brief); `docs/brief.md` (project plan); `docs/03-skill-taxonomy.md` (skill IDs); `docs/project/USER_INPUT.md`; `docs/project/DECISIONS.md`.

Markers (CLAUDE.md, section 10):

- **[Suggestion]**: Claude's own proposal. Not a decision.
- **[Assumption – pending Dx]**: written assumption used until the user decides Dx.
- **[Unverified]**: a claim with no source checked.

The 25 engine names and their numbers come from brief section 5, word for word. Everything else in this document (engine IDs, parameters, families, sizes, schemas) is a [Suggestion] unless it quotes the brief. No clinical norms, ages, thresholds or mastery criteria are given here; those belong to the clinical owner (D6).

---

## 1. Principle

### 1.1 The user's core principle (word for word, USER_INPUT.md, 2026-12-06)

> وأهم حاجة في المشروع من وجهة نظري هي بناء Game Engine قابل لإعادة الاستخدام. بدل ما نبرمج 500 لعبة منفصلة، نبرمج حوالي 25 محرك ألعاب، ونستخدمهم لإنتاج آلاف التدريبات المختلفة حسب المهارة والمستوى والخطة الفردية لكل طفل

> don't forget this part here, and that maybe for a kid that we have assigned some kind of games, he played it on the phone, and no, we from cancel, no, I mean we from the center we can control his statistics of the games and of this plane.

The center brief says the same: "Design a reusable library of game engines rather than developing every activity as a separate game" (section 5) and "The same game engine should generate hundreds of different exercises by changing its configuration and content" (section 6).

### 1.2 What this means in the product [Suggestion]

| Term | Definition | Who creates it | Code or data |
| --- | --- | --- | --- |
| **Engine** | A reusable game mechanic (for example memory cards). About 25, from brief section 5. | Developer (the user with Claude Code, D5) | Code (`packages/engines/`) |
| **Content set** | Pictures, audio, words, scenes and their tags (category, colour, relation). | Content author, reviewed by a specialist | Data + assets (`content/`, `assets/`) |
| **Activity (exercise)** | Engine + configuration (brief section 6 metadata) + content set. | Content author or specialist, in the dashboard or as JSON | Data only (JSON) |
| **Assignment** | An activity given to one child inside the child's individual plan, with optional per-child overrides (difficulty, hints, time limit, accessibility). | Specialist | Data only (backend) |
| **Result event** | What the engine records while the child plays (brief section 9 metrics). | The engine, automatically | Data (device → backend) |

Formula: **exercise = engine + configuration + content**. A new exercise never needs new code. "Thousands of exercises" come from: 25 engines × many content sets × difficulty levels × developmental levels × per-child overrides.

Flow (brief section 8): initial assessment → developmental profile → goals per skill ID → **specialist assigns activities** → child plays (center or home) → **result events per skill ID** → specialist review → updated plan.

### 1.3 Where the data lives [Suggestion]

`content/README.md` says: "Activity JSON configs and asset manifests, one folder per locale (`ar/`, `en/`)." Two ways to apply this:

| Option | Layout | Pro | Con |
| --- | --- | --- | --- |
| A | Each locale folder holds full activity files (`content/ar/activities/…`, `content/en/activities/…`) | Matches the README literally; simple | Same activity is duplicated; configs can drift; harder to compare results across languages |
| B [Suggestion] | Locale-neutral config and item data in `content/shared/` (activity ID, engine, skills, difficulty, item IDs, picture refs), and only locale-specific parts in `content/ar/` and `content/en/` (text, audio, word lists, letter sets) | One activity ID for both languages; no drift | Two files per activity |

Some content is not a translation at all (letters, phonological awareness, sentence building, rhymes). Those activities exist in one locale only; the config names its `locales`. Final choice: open question Q2.

The repository `content/` folder is the **authored library** (version-controlled seed data). Assignments, per-child overrides and results live in the backend (D1 BaaS; D14 Supabase or Firebase open).

---

## 2. Engine contract [Suggestion]

Every engine implements the same contract, so the runner, the dashboard, the result pipeline and the content tools treat all engines alike. Package: `packages/game_engine/` (contract, runner, scoring, hints); each engine in `packages/engines/<engine>/`.

### 2.1 Responsibilities

| Engine does | Engine does not do |
| --- | --- |
| Reads one activity config + content set; validates them against its schema | Decide which activity a child gets (the plan does) |
| Renders the play area responsively (phone and tablet, section 9 of CLAUDE.md) | Store results itself (the shared result emitter does) |
| Runs the lifecycle (2.4), hints, feedback | Compute mastery or progress (the backend/dashboard does, with specialist criteria) |
| Emits result events (2.5) | Show results as a score to compare children (no leaderboards) |
| Declares its difficulty dimensions and eligible skill IDs | Change difficulty beyond the bounds the specialist set |

### 2.2 Activity configuration schema (inputs)

All metadata fields of brief section 6 are covered. Field names are proposals.

| Field | Brief section 6 item | Type / notes |
| --- | --- | --- |
| `activityId`, `version`, `schemaVersion` | – | Stable ID; version increments on every change; result events carry the version |
| `engineId` | – | One of the IDs in section 4, e.g. `ENG.MEMORY_CARDS` |
| `domain` | Developmental domain | Domain code from the taxonomy (`COG`, `ATT`, `VIS`, `AUD`, `LNG`, `MOT`, `SOC`, `ACA`, `DLS`) |
| `topic` | – | Optional (BK-143): what the game is about, so a child finds it among many: `animals`, `animal_life` (what animals eat, where they live), `birds`, `transport`, `home`, `food`, `colours_shapes`, `relations` (things that belong together), `around_us` (everyday things of several kinds). Used only for the topic tiles of a world with many games; not a skill, not in results. Written by the author, not derived from the content set: one set holds several topics (`CS-OBJECTS-01`: fruit, animals, vehicles…). Required in practice for a world with more games than `topicsAbove` (a test checks it) |
| `targetSkills.primary`, `targetSkills.secondary[]` | Target skill | Skill IDs from `docs/03-skill-taxonomy.md`; primary must be in the engine's eligible list (taxonomy question 15: one target or primary + secondary is open) |
| `developmentalLevel` | Developmental level | Placeholder label (`L1`…); levels are defined by the clinical owner, not by this document |
| `difficulty` | Difficulty level | Ordinal label + the concrete engine values in `engineParams` (2.6) |
| `objective` | Learning objective | ARB/content key per locale; shown to specialist and parent, not to the child |
| `instructions[locale]` | Instructions | `{ text, audio, demoAnimation? }` per locale; audio in Egyptian Arabic and English (brief section 12) |
| `promptAudio[locale]` | Instructions | Optional: `{ <text key>: { audio, audioGirl? } }`, the recording of each word or question a trial cannot be understood without (e.g. `emotion_happy`). Played after the instruction and on replay. While a file is missing the activity is offered only in a center session, not to a child playing alone (U01) |
| `questionCount` | Number of questions | Trials per activity |
| `distractorCount` | Number of distractors | Wrong options per trial (engine-specific meaning, section 4) |
| `timeLimit` | Time limits, if appropriate | `null` by default (off); per trial or per activity; expiry never shows failure (2.4) |
| `prompts.visual`, `prompts.auditory` | Visual and auditory prompts | e.g. picture label on/off, audio autoplay, replay count |
| `hints.levels[]`, `hints.trigger` | Hint system | Ordered hint ladder (2.7); trigger: child taps hint button, after N wrong attempts, after idle time; values set by specialist |
| `reinforcement` | Reinforcement mechanism | Stars/animation/sound choice; respects low-stimulation mode (2.9); no punishment |
| `successCriteria` | Success criteria | Metric + value **set by the specialist**; no default thresholds in this document |
| `accessibility` | Accessibility settings | Tap-instead-of-drag, larger targets, audio-only/visual-only prompts, low-stimulation, high contrast, switch scanning (future) |
| `specialistNotes[locale]` | Specialist recommendations | Free text for parent/specialist, e.g. "sit next to the child" |
| `adaptation` | (brief section 7: specialists override automatic difficulty) | `mode`: `fixed` · `recommend` · `auto_within_bounds`; `bounds`; `lockedBy` (2.6) |
| `engineParams` | – | Engine-specific parameters (section 4) |
| `contentRef` | – | Content set ID and item selection rules |
| `locales[]` | – | Locales the activity exists in |
| `review` | brief section 10: AI content must be reviewed | `{ status: draft · in_review · approved, approvedBy, date }`; only `approved` can be assigned |

### 2.3 Content set schema

| Field | Notes |
| --- | --- |
| `contentSetId`, `version` | Stable ID |
| `items[]` | `{ itemId, image, audio[locale], label[locale], tags{} }`; tags drive engine logic (category, colour, shape, relation, emotion, step order, hit region) |
| `items[].visual.kind: "drawing"` | BK-130: a picture made of named vector parts (`parts[]`: `partId`, `label`, `color`, `tint`, `fixed`, `shapes[]` of rect, ellipse or path), drawn by the app; for engines 29 and 31 of the catalog (4.3) |
| `scenes[]` (optional) | Large images with hotspot regions in normalised coordinates (0–1), for scene engines |
| `paths[]` (optional) | Vector paths with stroke order and direction, for trace and maze engines |
| `assetManifest` | List of files, sizes, licence/origin note, locale, low-stimulation variant if any |
| `mirrorInRtl` per asset | Default `false`: content images are not mirrored (2.8) |

Assets follow CLAUDE.md section 7: original art, no text inside images (text is added in Flutter), requested through `ASSET_REQUESTS.md`.

### 2.4 Lifecycle states

```
loading → intro → instructions → play(trial) ─┬─ correct → feedback_positive ─┐
                                              ├─ wrong → feedback_try_again ──┤→ next trial … → end_reward → summary
                                              ├─ hint (any time in play) ─────┘
                                              └─ timeout (only if timeLimit set) → gentle move-on
paused (any state) · exited_early (child or adult leaves; partial results kept)
```

| State | Behaviour (all [Suggestion]) |
| --- | --- |
| `loading` | Assets preloaded; works offline from cache (D4) |
| `intro` | Calm entry, avatar; animation optional (brief section 12) |
| `instructions` | Audio instruction plays automatically; replay button; optional demo of one move |
| `play` | One trial at a time; hint button always visible if hints are enabled |
| `hint` | Next level of the hint ladder; response is then recorded as assisted |
| `feedback_positive` | Short visual + sound reinforcement per `reinforcement` setting |
| `feedback_try_again` | **No punishment** (brief section 11): no buzzer, no lost stars, no lives, no red cross; a neutral "try again" cue; the same trial stays open; after the configured number of attempts the engine models the answer and moves on |
| `timeout` | Only if a time limit is set; the trial is recorded as `timed_out`; no failure screen |
| `end_reward` | Stars/animation for completing the activity; no ranking, no comparison with other children |
| `exited_early` | Results so far are saved and sent; no penalty, no guilt message |

### 2.5 Result events (outputs)

Every event carries: `eventId` (UUID, for de-duplication after offline sync), `eventType`, `childRef` (pseudonymous ID, no name; CLAUDE.md section 10), `assignmentId`, `planId`, `activityId` + `activityVersion`, `engineId`, `skillIds` (primary + secondary), `source: "game"`, `context` (`center_session` · `home`), `deviceTimestamp` + time zone offset, `sessionId`, `queuedOffline` (true if stored before sending), `appVersion`.

| Event | Extra fields | Brief section 9 metric |
| --- | --- | --- |
| `activity_started` | difficulty, developmental level, accessibility settings in use | Difficulty progression (start point) |
| `trial_result` | `trialIndex`, `itemId`, `outcome` (`correct` · `incorrect` · `timed_out` · `modelled`), `attempts`, `responseTimeMs` (first response and final), `hintsUsed`, `highestHintLevel`, `assisted` (true if any hint or adult assist), `independent` (= not assisted), `chosenOptionId`, `errorType` (engine-specific code, section 4), `errorDetail` (optional content detail of the last error, e.g. the emotion chosen for `confused_with`; added 2026-12-19, BK-083 follow-up) | Correct and incorrect answers; response time; number of attempts; independent responses; responses requiring assistance; number of hints; error patterns |
| `hint_shown` | hint level, trigger (button · auto after errors · auto after idle) | Number of hints |
| `adult_assist` | marked by a specialist/parent tap (optional "helped" button) [Suggestion] | Responses requiring assistance |
| `difficulty_recommendation` | current values, recommended values, reason code, applied or not | Difficulty progression |
| `activity_ended` | `completed` (bool), trials done/total, totals of the trial fields, duration | Activity completion |

Performance consistency and skill mastery indicators are **derived on the backend/dashboard** from these events, using criteria the clinical owner defines. The engine never labels a child; results are practice data, never a diagnosis or validated assessment (brief section 9).

[Suggestion] `source` follows the taxonomy (section 4.3): `game`, `specialist_observation`, `parent_report`, so screen data is never mixed with observed real-world performance.

### 2.6 Difficulty adaptation hooks

| Element | Rule [Suggestion] |
| --- | --- |
| Difficulty dimensions | Each engine declares its dimensions (section 4), e.g. number of pairs, distractor similarity |
| Bounds | The specialist sets min/max per dimension in the assignment |
| Policy | A shared `DifficultyPolicy` (outside the engines) reads trial results and returns a recommendation. Rules and numbers come from the specialist; none are built in |
| Modes | `fixed` (default for MVP): no change. `recommend`: recommendation shown in the dashboard only. `auto_within_bounds`: applied between activities, inside bounds |
| Override | Specialist override always wins (brief section 7) and locks the value (`lockedBy`) |
| Logging | Every recommendation is logged as an event, applied or not |
| AI | Adaptive difficulty by AI is a future item (brief section 10; project plan "Later") |

**Games that follow the child (BK-129) [Assumption – pending D6].** A child **without a specialist's plan** gets games that fit the last results on that device. This does not change the table above: a plan always wins, and its games, order and levels are never touched. The rule is `apps/binaa_app/lib/src/child/fitting_games.dart`; all thresholds are in its `FitRules`, as placeholders until the clinical owner sets them.

| Last games of one kind (one engine in one world) | Next game of that kind |
| --- | --- |
| The last 2 finished games each have at least 80 % of the answers right without help | The next higher level |
| The last finished game has less than 40 % right without help, or the last 2 games were left before the end | The next lower level |
| Anything else, or no results | As before: the games come round in turn |

- Where: today's session (made from the days before, so it stays the same all day; still five games of five worlds) and the next game in a world (all results so far).
- If the engine has no such level in that world, another game of the same skill there is taken; if there is none, the turn stays. A game never played still comes round after good results. After a hard game no harder one of that kind is offered while another is available.
- The two percentages and the measure (right without help) are those of the specialist's suggestions in the dashboard (BK-089, `RecommendationRules`); a test keeps them equal. The dashboard counts a whole period of at least 20 trials per skill, the app only the last games.
- Results older than 60 days are not used. Free colouring (§4.3) has no right or wrong answer and is ignored.
- The child sees no level, no number and no word such as "easier"; parents are not shown it as a result. Nothing new is stored or sent.

### 2.7 Hint ladder (shared)

| Level | Generic hint [Suggestion] | Engine examples |
| --- | --- | --- |
| 0 | None | – |
| 1 | Replay the audio instruction / item sound | All engines |
| 2 | Focus: highlight the area or pulse the correct option gently | Odd one out, hidden objects |
| 3 | Reduce: remove some distractors | Choice and matching engines |
| 4 | Model: show the answer, then let the child do it | All engines |

Which levels exist per activity, and what counts as "assisted", is for the clinical owner (Q11).

### 2.8 Reading direction (RTL/LTR) rules

| Rule [Suggestion] | Applies to |
| --- | --- |
| UI chrome (back, next, hint button, progress) mirrors with the locale | All engines |
| Anything with a **reading order** starts at the start edge: right in Arabic, left in English | Sequences (3), routines (13), sentence slots (18), counting lines (25), story pages (20), multi-panel scenes (19), picture strips |
| Story page turn follows book direction: in Arabic the next page comes from the left (book opens right to left) | 20 |
| Content images are **not** mirrored by default (`mirrorInRtl: false`): mirroring would break pictures, clocks, arrows and real-world scenes | Scenes, mazes, puzzles, spot the difference |
| Spatial words ("left", "right", "next to") always mean the child's real left/right and are never mirrored | Audio instructions (14), spatial content |
| Drag gestures are direction-neutral; no "swipe right = yes" | All drag engines |
| Arabic letter tracing uses Arabic stroke direction and order; the source must come from a teacher/specialist [Unverified] | 11 |
| Numerals style (Western 0–9 or Eastern Arabic ٠–٩) is a config value, not a hard-coded rule | 3, 17, 25, 4 with numerals; open question Q3 |
| Golden tests in both locales for every engine state (project plan, Risks; CLAUDE.md section 6) | All |

### 2.9 Accessibility (brief section 12)

| Requirement | Engine rule [Suggestion] |
| --- | --- |
| Large interactive elements | Child targets ≥ 64 dp (CLAUDE.md section 9 suggestion), never below 48 dp / 44 pt; spacing between targets so a near-miss does not hit a wrong option |
| Small phones | The play area scales; if items do not fit at the minimum size, the engine reduces items per screen or pages them instead of shrinking targets; this is logged because it changes difficulty |
| Drag alternative | `tapToPlace`: tap item, then tap target (taxonomy 4.2) |
| Low-stimulation mode (brief section 7) | No idle animations, no background music, softer feedback sound, plain backgrounds, low-clutter asset variants, no particle effects; item count is **not** changed (that is difficulty) |
| High-contrast mode | Strong outlines, no meaning carried by colour alone (except in colour tasks, see 24), high-contrast asset variants where needed |
| Adjustable sound and animation (brief section 12) | Global settings honoured by every engine; reduced motion follows the OS setting |
| Audio instructions | Every instruction has audio; text is optional for pre-readers |
| Time | No time pressure by default; no countdown that ends in failure |

### 2.10 Illustrative examples

**Illustrative only** – field names, values and IDs are examples, not clinical settings. `null` means "set by the specialist".

Activity configuration:

```json
{
  "schemaVersion": 1,
  "activityId": "ACT-MEM-0001",
  "version": 3,
  "engineId": "ENG.MEMORY_CARDS",
  "locales": ["ar", "en"],
  "domain": "VIS",
  "targetSkills": { "primary": "VIS.MEM", "secondary": ["ATT.VIS"] },
  "developmentalLevel": "L1",
  "difficulty": "D2",
  "objective": { "ar": "obj.vis_mem.pairs", "en": "obj.vis_mem.pairs" },
  "instructions": {
    "ar": { "text": "instr.memory_cards.find_pairs", "audio": "audio/ar/instr_memory_find_pairs.mp3" },
    "en": { "text": "instr.memory_cards.find_pairs", "audio": "audio/en/instr_memory_find_pairs.mp3" }
  },
  "questionCount": 3,
  "distractorCount": 0,
  "timeLimit": null,
  "prompts": { "visual": { "showLabels": false }, "auditory": { "autoplayInstruction": true, "itemNameOnFlip": true } },
  "hints": { "levels": [1, 2, 4], "trigger": { "button": true, "afterWrongAttempts": null, "afterIdleSeconds": null } },
  "reinforcement": { "type": "stars", "animation": "gentle", "sound": "soft" },
  "successCriteria": { "metric": "accuracy_independent", "value": null, "setBy": "specialist" },
  "accessibility": { "tapToPlace": false, "lowStimulation": "inherit", "highContrast": "inherit" },
  "specialistNotes": { "ar": "", "en": "" },
  "adaptation": { "mode": "fixed", "bounds": { "pairCount": [2, 6] }, "lockedBy": null },
  "engineParams": { "pairCount": 4, "pairType": "identical", "previewSeconds": 0, "flipBackDelayMs": 1200 },
  "contentRef": { "contentSetId": "CS-ANIMALS-01", "selection": "random", "itemTags": { "category": "animals" } },
  "review": { "status": "approved", "approvedBy": "SPEC-REF-001", "date": "2027-01-15" }
}
```

Result event (one trial):

```json
{
  "eventId": "6f1c2a9e-1d3b-4b7a-9a51-0c2f6a1e7b44",
  "eventType": "trial_result",
  "childRef": "CH-7Q2K9",
  "assignmentId": "ASG-00421",
  "planId": "PLAN-00087",
  "activityId": "ACT-MEM-0001",
  "activityVersion": 3,
  "engineId": "ENG.MEMORY_CARDS",
  "skillIds": { "primary": "VIS.MEM", "secondary": ["ATT.VIS"] },
  "source": "game",
  "context": "home",
  "sessionId": "SES-20270120-01",
  "trialIndex": 2,
  "itemId": "animal_cat",
  "outcome": "correct",
  "attempts": 2,
  "responseTimeMs": { "first": 3400, "final": 7900 },
  "hintsUsed": 1,
  "highestHintLevel": 1,
  "assisted": true,
  "independent": false,
  "chosenOptionId": "animal_cat",
  "errorType": "repeat_mismatch",
  "difficulty": { "label": "D2", "pairCount": 4 },
  "deviceTimestamp": "2027-01-20T17:42:05+02:00",
  "queuedOffline": true,
  "appVersion": "0.1.0"
}
```

---

## 3. How the center monitors play at home

This answers the second part of the user's input: a child plays assigned games on a phone at home, and the center sees and manages the statistics and the plan.

```
Specialist (dashboard)                Backend (D1 BaaS; D14 open)               Child device (Binaa app, Skill Building)
──────────────────────                ───────────────────────────               ────────────────────────────────────────
assigns activity in the plan  ──────► assignment stored ──────────────────────► assignment + content cached on device
sets difficulty / overrides                                                      child plays (offline possible)
                                                                                 engine emits result events
                                                                                 events queued locally (encrypted)
sees results per child, skill  ◄───── events stored, de-duplicated by eventId ◄── queue sent when online
and plan; reviews; adjusts plan       derived: consistency, trends, indicators
                                      (parent app sees summaries)
```

| Point | Proposal |
| --- | --- |
| Sync timing | **[Assumption – pending D4]** Option C: assigned activities and content are cached; result events are queued and sent on reconnect and when the app comes to the foreground. The center therefore sees home results **after the next sync**, not in real time. |
| Dashboard views | Per child → per plan → per skill ID → per activity; filter by context (home vs center) and by source (game vs observation) |
| Version safety | Events carry `activityVersion`, so a change made while the child was offline is visible in the data |
| Duplicates | `eventId` makes resending safe |
| Time | Device timestamp + offset is kept; the server adds its own receive time |
| Privacy | Pseudonymous `childRef`; no names, no free text from the child, no third-party analytics SDK with child data (CLAUDE.md section 10; D7 open) |
| Parent | Parent sees progress summaries and the specialist's notes, not raw trial data [Suggestion] (Q5) |
| Control | The specialist can pause, replace or change an assignment; the device applies it at the next sync |

---

## 4. Catalog of the 25 engines

Numbers and names from brief section 5. Skill IDs from `docs/03-skill-taxonomy.md`. "Primary" and "secondary" are the **typical** skills; each activity chooses its own primary skill from the engine's eligible list, and content decides much of it (for example hygiene pictures in engine 13 make `DLS.HYG` the target).

Three more engines were added after the brief (BK-130): section 4.3. They do not change the count of the brief.

Columns: Family = shared code family (section 5). Interaction: tap, drag, trace, audio. Framework and size are **[Suggestion – pending D3]** and [Suggestion]: S = small, M = medium, L = large, relative to each other only.

### 4.1 Overview

| # | Brief name | Engine ID [Suggestion] | Family | Interaction | Primary skills | Secondary skills | Framework | Size |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Memory matching cards | `ENG.MEMORY_CARDS` | F2 Pairing | tap | `VIS.MEM`, `COG.MEM` | `ATT.VIS`, `ATT.SUS`, `VIS.DSC` | Flutter | S |
| 2 | Find the odd one out | `ENG.ODD_ONE_OUT` | F1 Choice | tap | `COG.CLS`, `COG.LOG`, `VIS.DSC` | `ATT.SEL`, `LNG.VOC` | Flutter | S |
| 3 | Complete the sequence | `ENG.SEQUENCE_COMPLETE` | F3 Slots | tap, drag | `COG.SEQ`, `COG.LOG` | `VIS.DSC`, `ACA.MTH` | Flutter | M |
| 4 | Match identical objects | `ENG.MATCH_IDENTICAL` | F2 Pairing | tap, drag | `VIS.MAS`, `VIS.DSC` | `ATT.SEL`, `ACA.NUM`, `ACA.LET`, `ACA.RDR` | Flutter | S |
| 5 | Match related objects | `ENG.MATCH_RELATED` | F2 Pairing | tap, drag | `COG.REL` | `LNG.VOC`, `COG.CLS`, `DLS.*` (content) | Flutter | S |
| 6 | Match sounds with pictures | `ENG.SOUND_PICTURE` | F1 Choice + audio | audio, tap | `AUD.REC`, `AUD.ENV`, `AUD.DSC`, `LNG.REC`, `LNG.VOC` | `ATT.AUD`, `ACA.PHO`, `ACA.LET`, `LNG.NAM` (receptive) | Flutter | M |
| 7 | Sort objects into categories | `ENG.CATEGORY_SORT` | F3 Slots | drag (tap) | `COG.CLS`, `VIS.MAS` | `MOT.DND`, `DLS.ORG`, `DLS.DRS`, `LNG.VOC` | Flutter | M |
| 8 | Find hidden objects | `ENG.HIDDEN_OBJECTS` | F4 Scene | tap | `ATT.VSR`, `VIS.FGR`, `ATT.SEL` | `ATT.VIS`, `LNG.VOC` | Flutter | M |
| 9 | Complete the missing picture | `ENG.MISSING_PART` | F1 Choice / F3 | tap, drag | `VIS.CLO` | `VIS.DSC`, `COG.REL` | Flutter | M |
| 10 | Drag and drop puzzles | `ENG.DRAG_PUZZLE` | F3 Slots | drag | `COG.PRB`, `VIS.SPA` | `MOT.DND`, `MOT.FIN`, `COG.PLN` | Flutter (Flame optional) | M |
| 11 | Trace paths and shapes | `ENG.TRACE` | F5 Path | trace | `MOT.TRC`, `MOT.FNG`, `MOT.HEC`, `ACA.WRR` | `MOT.FIN`, `ACA.LET`, `ACA.NUM`, `VIS.SHP` | Flame candidate | L |
| 12 | Recognize facial emotions | `ENG.EMOTION_FACES` | F1 Choice | tap, audio | `SOC.EMR` | `SOC.SIT`, `LNG.VOC` | Flutter | S |
| 13 | Arrange daily routines | `ENG.ROUTINE_ORDER` | F3 Slots | drag (tap) | `DLS.RTN`, `COG.SEQ` | `DLS.HYG`, `DLS.DRS`, `SOC.DLY`, `LNG.STO`, `MOT.DND` | Flutter | M |
| 14 | Follow audio instructions | `ENG.AUDIO_INSTRUCTIONS` | F4 Scene + audio | audio, tap, drag | `AUD.INS`, `LNG.INS` | `ATT.AUD`, `AUD.MEM`, `LNG.REC`, `VIS.SPA`, `VIS.COL`, `VIS.SHP` | Flutter | M |
| 15 | Remember and repeat sequences | `ENG.REPEAT_SEQUENCE` | F6 Recall | tap, audio | `AUD.SEQ`, `AUD.MEM`, `VIS.MEM`, `COG.MEM` | `ATT.AUD`, `ATT.SUS`, `ACA.PHO` | Flutter | S |
| 16 | Identify missing objects | `ENG.WHAT_IS_MISSING` | F6 Recall | tap | `VIS.MEM`, `COG.MEM` | `ATT.VIS`, `LNG.VOC` | Flutter | S |
| 17 | Compare sizes and quantities | `ENG.COMPARE` | F1 Choice | tap (drag) | `ACA.MTH`, `COG.LOG` | `ACA.CNT`, `VIS.DSC`, `LNG.VOC` | Flutter | S |
| 18 | Build sentences using pictures | `ENG.SENTENCE_BUILDER` | F3 Slots | drag (tap), audio | `LNG.SEN` | `LNG.EXP`, `LNG.DES` (non-spoken), `LNG.VOC`, `ACA.RDR` | Flutter | M |
| 19 | Identify appropriate social behavior | `ENG.SOCIAL_CHOICE` | F1 Choice | tap, audio | `SOC.RSP`, `SOC.SIT`, `SOC.DLY` | `DLS.SAF`, `DLS.HYG`, `SOC.COM` (knowledge) | Flutter | S |
| 20 | Interactive educational stories | `ENG.STORY` | F7 Story (embeds F1/F3) | tap, audio | `LNG.STO`, `LNG.QST`, `LNG.REC` | `SOC.SIT`, `COG.CAE`, `ACA.RDR`, `ATT.AUD` | Flutter | L |
| 21 | Identify objects by their functions | `ENG.OBJECT_FUNCTION` | F1 Choice | tap, audio | `COG.REL`, `LNG.VOC` | `DLS.SAF`, `DLS.HYG`, `LNG.QST` | Flutter | S |
| 22 | Visual maze activities | `ENG.MAZE` | F5 Path | drag, trace | `COG.PLN`, `VIS.SPA` | `MOT.HEC`, `MOT.PLN`, `COG.PRB`, `MOT.FNG` | Flame candidate | L |
| 23 | Spot the differences | `ENG.SPOT_DIFFERENCE` | F4 Scene | tap | `VIS.DSC`, `ATT.VIS` | `ATT.VSR`, `ATT.SUS` | Flutter | M |
| 24 | Identify colors and shapes | `ENG.COLORS_SHAPES` | F1 Choice | tap, audio | `VIS.COL`, `VIS.SHP` | `LNG.VOC`, `ACA.MTH` | Flutter | S |
| 25 | Interactive counting activities | `ENG.COUNTING` | F1 Choice / F3 | tap, drag, audio | `ACA.CNT`, `ACA.NUM` | `ACA.MTH`, `ATT.VIS`, `MOT.FNG` | Flutter | M |

Totals [Suggestion]: 11 S, 11 M, 3 L (but see section 5: with shared families most S engines become presets).

### 4.2 Engine details

Common to all engines (not repeated below): `questionCount`, `distractorCount`, `timeLimit`, hint ladder levels 1 and 4 (replay, model), reinforcement, accessibility settings (2.9), pictures without text, audio instructions in Egyptian Arabic and English. "Error codes" are engine-specific `errorType` values for the result event [Suggestion]; they describe what happened, not the child.

#### 1 · Memory matching cards – `ENG.MEMORY_CARDS`
- Description: cards face down; the child turns two at a time to find pairs.
- Params: `pairCount`, `pairType` (identical · related · picture–word · picture–sound), `previewSeconds` (show all first, 0 = off), `flipBackDelayMs`, `layout` (auto grid).
- Difficulty: number of pairs; similarity of pictures; preview time; pair type (identical → related).
- Hints: briefly show where the matching card is; reveal one pair; fewer cards.
- Error codes: `mismatch`, `repeat_mismatch` (same wrong pair turned again).
- RTL: grid is shuffled, so no direction meaning; focus/scanning order follows reading direction.
- Assets: one picture per pair (+ related picture or audio per locale for other pair types); card back.

#### 2 · Find the odd one out – `ENG.ODD_ONE_OUT`
- Description: N items shown; the child taps the one that does not belong.
- Params: `itemsPerTrial`, `basis` (colour · shape · size · orientation · category · function), `askWhy` (optional second step: pick the reason picture).
- Difficulty: number of items; how close the odd item is to the others; perceptual → conceptual basis.
- Hints: name the items (audio); dim one item that belongs; highlight the shared feature of the others.
- Error codes: `chose_member` (+ which item).
- RTL: option order randomised; none.
- Assets: item sets with tags (category, colour, shape, size).

#### 3 · Complete the sequence – `ENG.SEQUENCE_COMPLETE`
- Description: a row with a pattern or ordered series; the child fills the missing place(s).
- Params: `sequenceType` (repeating pattern · growing pattern · number · size order · event steps), `visibleLength`, `missingPositions` (end · middle · several), `answerMode` (tap option · drag into slot), `optionsCount`.
- Difficulty: pattern complexity (AB → ABC → AABB); number and position of gaps; distractor similarity.
- Hints: replay the pattern with rhythm/audio; highlight the repeating unit; fewer options.
- Error codes: `wrong_element`, `wrong_position`.
- RTL: the row runs from the start edge (right in Arabic); "next" is towards the end edge; numerals per config (Q3).
- Assets: pattern elements (many can be drawn in code), number audio per locale.

#### 4 · Match identical objects – `ENG.MATCH_IDENTICAL`
- Description: the child matches each target with the identical picture among options.
- Params: `targetsPerScreen`, `optionsPerTarget`, `matchMode` (drag · tap–tap), `distractorVariation` (colour · rotation · size · detail).
- Difficulty: number of options; distractor similarity; rotation or size change of the target; several targets at once.
- Hints: gentle pulse on the correct option; fewer options.
- Error codes: `near_identical` (chose a variant), `unrelated`.
- RTL: targets at the start edge, options at the end edge (layout mirrors); letter/word content in Arabic is RTL.
- Assets: picture sets **with near-identical variants** (specific asset requests needed); letters/numerals can be rendered as text.

#### 5 · Match related objects – `ENG.MATCH_RELATED`
- Description: the child links items that belong together (cup–saucer, animal–home, part–whole).
- Params: `relationType` (use · belonging · part–whole · association · same category), `pairsPerScreen`, `matchMode`.
- Difficulty: closeness of the relation; number of distractors; photo-like → icon (abstraction).
- Hints: audio naming the relation ("what do we drink from?"); highlight; fewer options.
- Error codes: `wrong_relation`, `visual_lure` (chose a look-alike instead of the related item).
- RTL: same as 4.
- Assets: item pairs tagged with relation type; culturally familiar items (specialist review).

#### 6 · Match sounds with pictures – `ENG.SOUND_PICTURE`
- Description: a sound or spoken word plays; the child taps the matching picture.
- Params: `soundType` (environmental · spoken word · letter sound · first sound · rhyme · same/different pair), `optionsCount`, `replayLimit`, `autoplay`, `showTextLabel` (off for pre-readers).
- Difficulty: number of options; acoustic similarity of options; category closeness; label on/off.
- Hints: replay; replay slower (spoken); fewer options.
- Error codes: `acoustic_lure`, `semantic_lure`, `unrelated`.
- RTL: options randomised. Letter-sound and rhyme content is locale-specific, not translated.
- Assets: **audio heavy**: environmental sounds (locale-neutral), spoken words in Egyptian Arabic and English, letter sounds per locale; pictures.

#### 7 · Sort objects into categories – `ENG.CATEGORY_SORT`
- Description: items appear; the child drags each into the right bin.
- Params: `binCount`, `itemsCount`, `sortBasis` (perceptual · conceptual), `binLabel` (picture · picture + audio), `tapToPlace`, `ruleChange` (see section 6 gap options).
- Difficulty: number of bins and items; abstraction of the basis; items that could fit two bins (only if the specialist wants); bin label support.
- Hints: say the item name; highlight the right bin; place one example.
- Error codes: `wrong_bin` (+ which bin).
- RTL: bins ordered from the start edge; item tray position mirrors.
- Assets: items tagged by category/colour/shape; bin pictures.

#### 8 · Find hidden objects – `ENG.HIDDEN_OBJECTS`
- Description: a scene; the child finds and taps listed targets.
- Params: `sceneId`, `targets[]` (hit regions), `targetCount`, `showTargetStrip`, `zoomPan`, `clutterVariant`.
- Difficulty: number of targets; target size and contrast; scene clutter; partial hiding.
- Hints: spotlight a quarter of the scene; brief flash of the target; audio cue.
- Error codes: `miss_tap` (logged only as a count; no feedback beyond a soft cue).
- RTL: target strip from the start edge; scene not mirrored.
- Assets: illustrated scenes with hotspot data, **low-clutter variant for low-stimulation mode**; high asset cost.

#### 9 · Complete the missing picture – `ENG.MISSING_PART`
- Description: a picture with a missing part; the child picks or drags the piece that completes it.
- Params: `missingRegion`, `missingSize`, `optionsCount`, `answerMode` (tap · drag into gap).
- Difficulty: size of the missing part; similarity of wrong pieces; number of options.
- Hints: outline of the missing shape; fewer options.
- Error codes: `shape_lure`, `content_lure`.
- RTL: none (images not mirrored).
- Assets: one picture; pieces can be cut at runtime by masks [Suggestion]; distractor pieces from other pictures.

#### 10 · Drag and drop puzzles – `ENG.DRAG_PUZZLE`
- Description: a picture split into pieces; the child drags pieces into place.
- Params: `pieceCount`, `pieceShape` (strips · grid · jigsaw), `rotation`, `ghostImageOpacity`, `snapTolerance`, `tapToPlace`.
- Difficulty: number and shape of pieces; rotation; ghost image strength; similar-looking pieces.
- Hints: show ghost image; highlight the slot of the held piece; place one piece.
- Error codes: `wrong_slot`, `dropped_outside`.
- RTL: piece tray at the start edge; picture not mirrored.
- Assets: one picture per puzzle (pieces generated at runtime).

#### 11 · Trace paths and shapes – `ENG.TRACE`
- Description: the child traces a line, shape, number or letter with a finger.
- Params: `pathId` (vector strokes with order and direction), `tolerance`, `guidance` (dotted · faded · start dot only · none), `showArrows`, `strokeOrderEnforced`.
- Difficulty: tolerance width; guidance level; path complexity; stroke order enforced or not.
- Hints: animated demo stroke; arrows; wider tolerance.
- Error codes: `off_path`, `wrong_start`, `wrong_direction`, `wrong_order`; metrics: completion and deviation.
- RTL: Arabic letters use Arabic stroke direction and order, and letter forms by position (isolated, initial, medial, final); the source must be a teacher/specialist [Unverified]. Numerals per Q3.
- Assets: vector path data per shape, letter (ar, en) and numeral; low asset cost, high data-authoring cost.
- Note: brief section 4F – digital tracing complements physical motor training; results are "screen motor practice" (taxonomy 4.3).

#### 12 · Recognize facial emotions – `ENG.EMOTION_FACES`
- Description: the child picks the face that shows an emotion, or the emotion for a face or situation.
- Params: `emotionSet`, `stimulus` (face illustration · situation picture · voice tone), `taskMode` (word → face · face → word picture · face → face · situation → face), `optionsCount`.
- Difficulty: number of emotions; clear → subtle expressions; context needed.
- Hints: audio label; show the situation; fewer options.
- Error codes: `confused_with` (+ which emotion).
- RTL: none.
- Assets: original illustrated faces of a consistent character set, several intensities; no photos of real children; cultural appropriateness checked by a specialist.

#### 13 · Arrange daily routines – `ENG.ROUTINE_ORDER`
- Description: the child puts the steps of a routine (washing hands, getting dressed) in order.
- Params: `steps[]` (ordered), `stepsShown`, `prefilledSteps`, `layout` (row · column), `tapToPlace`.
- Difficulty: number of steps; prefilled steps; similar-looking steps; picture only vs picture + audio.
- Hints: play the audio of the next step; highlight the next slot; place one step.
- Error codes: `order_swap` (adjacent), `order_wrong`.
- RTL: in a row layout the first slot is at the start edge (right in Arabic); a column layout (top to bottom) avoids direction issues [Suggestion].
- Assets: step pictures with a consistent character; audio per step (ar, en); routines that fit Egyptian family life (specialist review).

#### 14 · Follow audio instructions – `ENG.AUDIO_INSTRUCTIONS`
- Description: the child hears an instruction ("touch the red ball", "put the cup on the table") and does it in a scene.
- Params: `steps` (1–n), `actionType` (tap · drag to place · tap in order), `concepts` (colour · size · position · quantity), `replayLimit`, `showText` (off by default: auditory task).
- Difficulty: number of steps; concepts per step; distractors sharing features; replay allowed.
- Hints: replay; replay step by step; highlight.
- Error codes: `wrong_object`, `wrong_place`, `wrong_order`, `partial` (some steps done).
- RTL: spatial words are the child's real left/right, never mirrored; scene not mirrored.
- Assets: scenes with objects; **many spoken instructions per locale**. Recording every combination is costly; options: recorded phrase parts joined at runtime, or text-to-speech (Egyptian Arabic TTS quality [Unverified]) – Q6.

#### 15 · Remember and repeat sequences – `ENG.REPEAT_SEQUENCE`
- Description: pads light up and/or play sounds in order; the child repeats the order.
- Params: `modality` (visual · auditory · both), `sequenceLength`, `padCount`, `playbackIntervalMs`, `direction` (forward · backward), `growWithinActivity`.
- Difficulty: length; speed; number of pads; modality; backward recall.
- Hints: replay; show the first item; slower replay.
- Error codes: `wrong_item_at` (position), `order_swap`, `omission`.
- RTL: pads in a grid have no direction; a sequence shown as a row follows the reading direction.
- Assets: pad pictures, tones or sounds (mostly locale-neutral), optional spoken items.

#### 16 · Identify missing objects – `ENG.WHAT_IS_MISSING`
- Description: items are shown, covered, one or more removed; the child picks what is missing.
- Params: `itemsShown`, `studySeconds`, `removedCount`, `answerMode` (choose from options · tap the empty place), `shuffleAfter`.
- Difficulty: number of items; study time; items removed; positions shuffled; item similarity.
- Hints: show the original again briefly; fewer options; outline the empty place.
- Error codes: `chose_present_item`, `unrelated`.
- RTL: none.
- Assets: item pictures (shared with other engines).

#### 17 · Compare sizes and quantities – `ENG.COMPARE`
- Description: the child picks the bigger/smaller/more/less/same, or orders items by size.
- Params: `dimension` (size · length · height · quantity), `question` (more · less · bigger · smaller · same), `itemsCount`, `mode` (select one · order by drag), `representation` (objects · dots · numerals).
- Difficulty: how close the items are (closer = harder); number of items; objects → dots → numerals.
- Hints: line items up side by side; count aloud; fewer items.
- Error codes: `reversed` (chose the opposite), `distracted_by_size` (quantity task, larger objects chosen).
- RTL: ordering starts at the start edge; direction of number lines is an open question (Q3).
- Assets: few; sizes are scaled at runtime.

#### 18 · Build sentences using pictures – `ENG.SENTENCE_BUILDER`
- Description: the child drags word/picture cards into slots to build a sentence for a scene; the app reads it back.
- Params: `targetSentence` (cards with picture, text, audio), `acceptedOrders[]`, `localeOrders` (more right orders in one language, e.g. verb first in Arabic; BK-146), `distractorCards`, `scene`, `readBack`, `showText`.
- Difficulty: number of words; distractor cards; picture support vs text; grammar elements.
- Hints: play the model sentence; highlight the next card; place the first card.
- Error codes: `wrong_card`, `order_wrong`.
- RTL: Arabic slots fill from the right; Arabic may allow more than one correct word order, so the config lists `acceptedOrders`; Egyptian colloquial or Modern Standard Arabic for the cards is an open question (Q7).
- Assets: word cards (picture + audio per word), full-sentence audio, scenes; language-specific, not translated.
- Note: building a sentence by cards is non-spoken; it is not a measure of spoken expressive language (taxonomy 4.3).

#### 19 · Identify appropriate social behavior – `ENG.SOCIAL_CHOICE`
- Description: a short scenario (picture or simple animation with narration); the child picks the fitting response.
- Params: `scenario` (panels + narration), `options[]` (picture + audio), `explanation` per option (gentle, no "bad child" judgement), `multipleAcceptable`.
- Difficulty: scenario complexity; number of options; subtlety of differences.
- Hints: replay the scenario; repeat the question; fewer options.
- Error codes: `chose_option` (+ option tag, e.g. `unsafe`, `unkind`; tags defined by the specialist).
- RTL: multi-panel scenarios read from the start edge.
- Assets: scenario illustrations and narration per locale; content needs specialist and cultural review.

#### 20 · Interactive educational stories – `ENG.STORY`
- Description: illustrated pages with narration, optional tap-to-explore, and questions between pages.
- Params: `pages[]` (picture, narration audio, text, optional word timing), `hotspots[]`, `questions[]` (each is an embedded config of the Choice or Slots family), `readAlong`, `autoAdvance`.
- Difficulty: story length; question type (who/what/where → why/what next); text visible or not; vocabulary.
- Hints: replay the page; go back to the page that has the answer; fewer options.
- Error codes: from the embedded question engine.
- RTL: page turn and read-along highlight follow the locale (Arabic book direction).
- Assets: **heaviest content**: multi-page illustrations, narration in Egyptian Arabic and English, text.

#### 21 · Identify objects by their functions – `ENG.OBJECT_FUNCTION`
- Description: "Which one do we use to …?" or "What is this used for?"; the child picks the picture.
- Params: `questionMode` (function → object · object → function picture), `category`, `optionsCount`, `notTogether` (pairs of functions whose objects would both be a fair answer, e.g. soap and bathtub; BK-146).
- Difficulty: number of options; relatedness of distractors; abstraction.
- Hints: show the action (picture or short animation); fewer options.
- Error codes: `related_lure`, `unrelated`.
- RTL: none.
- Assets: object and action pictures; question audio per locale.

#### 22 · Visual maze activities – `ENG.MAZE`
- Description: the child guides a character from start to goal through a maze.
- Params: `maze` (grid or vector; can be generated from a seed), `start`, `goal`, `input` (drag character · trace path · tap next cell), `pathWidth`, `deadEnds`, `wallBehaviour` (stop, no penalty).
- Difficulty: maze size; number of dead ends; path width; branching.
- Hints: arrow for the next step; light up a path segment; wider path.
- Error codes: `dead_end_entered`, `wall_contact` (count only).
- RTL: mazes are spatial and not mirrored; start position is a config value.
- Assets: tile theme and character; mazes can be generated, so content is nearly free.

#### 23 · Spot the differences – `ENG.SPOT_DIFFERENCE`
- Description: two similar pictures; the child taps the differences.
- Params: `imagePair`, `differences[]` (regions), `differenceCount`, `layout` (side by side · stacked · toggle for small phones).
- Difficulty: number of differences; size and subtlety; picture clutter.
- Hints: spotlight a quarter; brief flash.
- Error codes: `miss_tap` (count only).
- RTL: the "original" picture at the start edge.
- Assets: picture pairs with exact region data. AI image tools may not reproduce a picture with only controlled changes [Unverified]; editing layers of one picture is safer [Suggestion].

#### 24 · Identify colors and shapes – `ENG.COLORS_SHAPES`
- Description: the child finds the colour or shape that is named, or matches by colour/shape.
- Params: `colours[]`, `shapes[]`, `taskMode` (find colour · find shape · both attributes · match), `render` (drawn in code · objects), `optionsCount`.
- Difficulty: number of options; similar hues or shapes; combined attributes; plain shapes → real objects.
- Hints: audio name; fewer options; highlight.
- Error codes: `colour_confusion` (+ pair), `shape_confusion` (+ pair).
- RTL: none.
- Assets: minimal (shapes drawn in code); colour and shape names as audio per locale.
- Note: high-contrast mode cannot remove colour from a colour task; how to handle children with colour-vision differences is Q12.

#### 25 · Interactive counting activities – `ENG.COUNTING`
- Description: the child counts objects (tapping each), then picks the numeral, or puts N objects in a box.
- Params: `countRange`, `layout` (line · scattered · groups), `answerMode` (tap numeral · give N by drag · count by tapping), `numeralStyle`, `countAloud`.
- Difficulty: quantity; scattered vs line layout; distractor objects; "give N" vs "how many".
- Hints: count aloud with highlight; mark counted objects; fewer numeral options.
- Error codes: `off_by_one`, `double_count`, `skipped`, `numeral_confusion`.
- RTL: a line of objects is counted from the start edge; numeral style per config (Q3).
- Assets: object pictures (shared); number audio per locale.

### 4.3 Added after the 25 engines of the brief (BK-130) [Suggestion]

`docs/23-critica-app.md` C21: the 25 engines are nearly all "look and tap the right card". These three have another gesture and another rhythm. Numbers go on after the gap engines #26–#28 (6.2). They are **not** gap engines under a new name (D29 keeps those out of the child app until after the pilot): in none of them does the child have to hold back a tap (`ENG.TAP_ONLY`), change rule (`ENG.RULE_SWITCH`) or press something to see an effect (`ENG.CAUSE_EFFECT`). Skills, parameters and difficulty are a draft for the clinical owner [Assumption – pending D6].

| # | Name | Engine ID [Suggestion] | Family | Interaction | Primary skills | Secondary skills | Framework | Size |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 29 | Pop the bubbles | `ENG.BUBBLES` | F8 Bubbles | tap moving targets | `ATT.SEL`, `ATT.VIS`, `ATT.VSR` | `VIS.COL`, `LNG.VOC` | Flutter | S |
| 30 | Colour the picture | `ENG.COLORING` | F9 Coloring | tap a colour, tap a part | `VIS.COL`, `VIS.DSC`, `MOT.HEC`, `MOT.FIN` | `ATT.VIS` | Flutter | M |
| 31 | Build it in steps | `ENG.BUILD_STEPS` | F10 Build | tap, drag | `COG.SEQ`, `COG.PLN`, `DLS.DRS` | `COG.CLS`, `MOT.DND` | Flutter | M |

#### 29 · Pop the bubbles – `ENG.BUBBLES`
- Description: a few calm bubbles float slowly, each with a picture inside; the child pops every bubble with the asked thing. One question is one sky. No time limit; a bubble that floats out comes back, so none is ever missed.
- Params: `askTag` (a tag of the items), `asks[]` (its values, one per sky), `askLabels{}` (the word of each value, spoken after the instruction; required with more than one ask), `targetCount` 1–5, `otherCount` 1–7 (8 bubbles at most), `pace` 0–2 (0 = still).
- Difficulty: number of bubbles and of targets; pace; how alike the others are.
- Hints: 2 the other bubbles fade; 3 the others leave; 4 the bubbles to pop glow.
- Error codes: `popped_other` (the bubble stays, nothing is lost).
- Calm: in low-stimulation mode, with animations off and during switch scanning the bubbles stand still. Bubbles are at least 64 dp and never touch each other.
- RTL: the example card is at the start edge.
- Assets: item pictures (shared) or shapes drawn in code.
- Not `ENG.TAP_ONLY`: all pictures are visible together from the start (visual search); nothing flashes up one by one and no response has to be held back.

#### 30 · Colour the picture – `ENG.COLORING`
- Description: a large simple picture in outlines; the child taps a colour, then a part of the picture, which fills. `model`: like the small coloured picture beside it. `free`: any colour anywhere, any change, and the child decides when it is finished.
- Params: `mode` (model · free), `pictures[]` (items with a drawing), `pots` 2–6 (free: at most 5).
- Difficulty: number of parts; number of colours, with or without colours the model does not use.
- Hints (model): 2 the next part that differs from the model lights up; 3 its colour too; 4 the colour is taken for the child, only the part is tapped. Free colouring has only "hear it again".
- Error codes: `part_differs` (model only: the whole picture is coloured and a part is not like the model). Until then a part can be coloured again as often as the child likes, and nothing is counted. What is coloured stays.
- Results: free colouring has no wrong answer, so every result is "correct" and means only **the child took part**. It must not be read as accuracy; the demo activity uses the metric `participation`.
- RTL: the model is at the start edge (phone) or above the colours (tablet); the picture is not mirrored.
- Assets: none (vector parts in the content set). Every part to colour is at least 37 % of the picture wide and high, so it stays a 64 dp target on a small phone.

#### 31 · Build it in steps – `ENG.BUILD_STEPS`
- Description: the child puts one thing together on a stage – a tower, a sandwich, the clothes for a rainy day – and sees it grow. Tap a part or drag it to the stage; it finds its own place.
- Params: `builds[]` (`item` with a drawing, `extras[]` that do not belong, `anyOrder` when only the choice of the parts matters, as with clothes), `showPlace` (the place of the next part is outlined). At most 6 things in the tray.
- Difficulty: number of parts; place shown or not; extras; order needed or not.
- Hints: 2 the place of the next part; 3 the part lights up; 4 only that part can be taken.
- Error codes: `too_early`, `not_needed` (the part stays in the tray; what is built stays built).
- RTL: the model is at the start edge (phone) or above the tray (tablet), the tray at the end edge.
- Assets: none (vector parts), extras may be shared pictures.
- Not `ENG.DRAG_PUZZLE` (tiles of one cut picture, in any order, in a grid) and not `ENG.ROUTINE_ORDER` (a row of pictures of steps): here each part is a thing that lands on the ones before it.

---

## 5. Engine families and shared components [Suggestion]

D5: the user builds alone with Claude Code. Building 25 separate engines is not realistic; most brief engines share one mechanic. Proposal: build **7 core mechanics**, and define most of the 25 engines as **presets** (a mechanic + default parameters + a layout). Each preset keeps its own `engineId`, so the catalog, the content and the dashboard still show 25 engines.

### 5.1 Families

| Family | Core mechanic | Engines (brief #) | Built once, then presets |
| --- | --- | --- | --- |
| F1 Choice | Prompt (picture/audio/scene) + N options; tap one | 2, 6, 9, 12, 17, 19, 21, 24, 25 (answer step) | 9 engines on one mechanic |
| F2 Pairing | Link item A to item B (tap–tap, drag or flip) | 1, 4, 5 | 3 |
| F3 Slots | Drag (or tap-to-place) items into bins or ordered slots | 3, 7, 10, 13, 18, 25 (give N) | 6 |
| F4 Scene | Large image with hotspots; tap regions; optional audio command | 8, 14, 23 | 3 |
| F5 Path | Finger path on a canvas, collision with walls/tolerance | 11, 22 | 2 (Flame candidates) |
| F6 Recall | Show → hide → recall (order or missing item) | 15, 16 | 2 |
| F7 Story | Paged narration that embeds F1/F3 questions | 20 | 1 |
| F8 Bubbles | Pop slowly floating targets | 29 (BK-130, 4.3) | 1 |
| F9 Coloring | Pick a colour, fill a part of a drawing | 30 (BK-130, 4.3) | 1 |
| F10 Build | Parts add up on a stage | 31 (BK-130, 4.3) | 1 |

### 5.2 Shared components (in `packages/game_engine/`)

| Component | Used by |
| --- | --- |
| Activity runner + lifecycle state machine (2.4) | All |
| Config/content loader + schema validator | All |
| Prompt player (audio + text + picture; replay; autoplay) | All |
| Hint ladder (2.7) | All |
| Feedback and reinforcement (respects low-stimulation) | All |
| Result emitter + offline queue client (2.5, section 3) | All |
| Item picker (random selection, distractors by tag, no repeats) | F1, F2, F3, F6 |
| Responsive play-area grid with minimum target size (2.9) | All |
| Direction helper (start/end edge, reading order, `mirrorInRtl`) | All |
| Drag-and-drop with `tapToPlace` alternative and snap | F2, F3 |
| Hotspot hit-testing in normalised coordinates | F4, F7 |
| Difficulty policy hook (2.6) | All |
| Golden-test harness: every state × ar/en × device matrix | All |

### 5.3 Effect on build order [Suggestion]

| Step | Builds | Unlocks |
| --- | --- | --- |
| 1 | Shared components + F1 Choice | 2, 6, 12, 17, 19, 21, 24 (+ answer steps of 9, 25) |
| 2 | F2 Pairing | 1, 4, 5 |
| 3 | F3 Slots | 7, 3, 13, 18, 10 |
| 4 | F6 Recall, F4 Scene | 15, 16, 8, 14, 23 |
| 5 | F7 Story | 20 |
| 6 | F5 Path (after D3) | 11, 22 |

The MVP five (section 7) need F1, F2 and F3 only, which already unlock about 18 of the 25 engines as presets. The cost of each extra engine is then mostly **content** (pictures, Egyptian Arabic and English audio), which the project plan already names as the main risk.

---

## 6. Coverage matrix

### 6.1 Domains A–I vs engines

P = typical primary, S = secondary. From section 4.1.

| # | Engine | A COG | B ATT | C VIS | D AUD | E LNG | F MOT | G SOC | H ACA | I DLS |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Memory cards | P | S | P | | | | | | |
| 2 | Odd one out | P | S | P | | S | | | | |
| 3 | Complete the sequence | P | | S | | | | | S | |
| 4 | Match identical | | S | P | | | | | S | |
| 5 | Match related | P | | | | S | | | | S |
| 6 | Sounds with pictures | | S | | P | P | | | S | |
| 7 | Sort into categories | P | | P | | S | S | | | S |
| 8 | Hidden objects | | P | P | | S | | | | |
| 9 | Missing picture | S | | P | | | | | | |
| 10 | Drag and drop puzzles | P | | P | | | S | | | |
| 11 | Trace paths and shapes | | | S | | | P | | P | |
| 12 | Facial emotions | | | | | S | | P | | |
| 13 | Daily routines | P | | | | S | S | S | | P |
| 14 | Audio instructions | | S | S | P | P | | | | |
| 15 | Repeat sequences | P | S | P | P | | | | S | |
| 16 | Missing objects | P | S | P | | S | | | | |
| 17 | Compare sizes/quantities | P | | S | | S | | | P | |
| 18 | Build sentences | | | | | P | | | S | |
| 19 | Social behavior | | | | | | | P | | S |
| 20 | Stories | S | S | | | P | | S | S | |
| 21 | Objects by function | P | | | | P | | | | S |
| 22 | Maze | P | | P | | | S | | | |
| 23 | Spot the differences | | P | P | | | | | | |
| 24 | Colors and shapes | | | P | | S | | | S | |
| 25 | Counting | | S | | | | S | | P | |
| | **Engines with P** | 12 | 2 | 12 | 3 | 5 | 1 | 2 | 3 | 1 |

Observations [Suggestion]: domains B (attention), F (motor), G (social) and I (daily living) depend on few engines; domain I is mostly covered by **content** in engines 7, 13, 19 and 21 rather than by a dedicated engine.

### 6.2 Skills with weak or no engine coverage

| Skill(s) | Coverage now | Options [Suggestion] – not decisions |
| --- | --- | --- |
| `ATT.SHF` Attention shifting | None | A) `ruleChange` parameter in engine 7 (sort by colour, then by shape, within one activity) – no new engine. B) New engine `ENG.RULE_SWITCH` (#26). C) Secondary skill only. |
| `ATT.INH` Response inhibition | None | A) New engine `ENG.TAP_ONLY` (#27): "tap only the …", calm pace, items that should not be tapped pass by quietly, no failure sound. B) A "wait for the signal" mode in the Choice family. C) Observation only. Inhibition tasks are usually timed; the clinical owner must approve any version so it stays low-stimulation and non-punitive. |
| `COG.CAE` Cause and effect | Secondary in 20 | A) New preset `ENG.CAUSE_EFFECT` (#28) on F1/F3: "what happens next?" before/after pictures. B) Cause-and-effect questions inside stories (20). C) Two-step sequences in engine 3. |
| `ATT.SUS` Sustained attention | Secondary only | A) Indicator derived from performance across a session (brief section 9 "consistency"), labelled indicator only. |
| `ATT.AUD` Auditory attention | Secondary only (6, 14, 15, 20) | A) Accept as secondary. B) Allow as primary in 14/15 when the specialist chooses. |
| `SOC.TRN` Turn-taking | None | A) `turnMode: with_adult` in any engine: child and adult alternate on one device; events carry `context: with_adult`. B) Specialist observation only. |
| `SOC.REG`, `SOC.COM`, `DLS.IND` | Knowledge only (19, 20) | A) Observation records in the dashboard (`source: specialist_observation` / `parent_report`). B) Knowledge activities, tagged as a separate sub-skill. |
| `LNG.EXP`, `LNG.NAM`, `LNG.DES` | Receptive proxy (6, 18) | A) Picture choice now, labelled receptive. B) "Say it" step where the adult taps said / not said (no recording). C) Future Arabic speech recognition (brief section 10). D) Audio recording for specialist review – sensitive data, needs D7 first. |
| `MOT.FIN`, `MOT.HEC`, `MOT.PLN` | Screen practice (11, 22, 10) | A) Label as screen motor practice; add specialist observation for real-world motor skills (brief 4F). |
| `ACA.LET`, `ACA.PHO`, `ACA.RDR` | Content in 4, 6, 11, 15, 20 | A) Letter and sound content sets on existing engines. B) A dedicated Arabic letter engine (letter forms by position) later. |
| `MOT.DND` | Secondary in all drag engines | Depends on taxonomy question 6 (skill or interaction setting); do not record it automatically for every drag. |

If options #26–#28 were accepted, the catalog would have 28 engines, still "about 25", and all three can be presets of existing families.

---

## 7. MVP engine candidates

The project plan picks five: memory cards, odd one out, match identical, sort into categories, sound–picture match ("my pick … the center's specialists should confirm them"). **The final choice is made in BK-023 with specialist confirmation.**

| MVP engine | Family | Domains (P) | Typical primary skills |
| --- | --- | --- | --- |
| 1 Memory cards | F2 | A, C | `VIS.MEM`, `COG.MEM` |
| 2 Odd one out | F1 | A, C | `COG.CLS`, `COG.LOG`, `VIS.DSC` |
| 4 Match identical | F2 | C | `VIS.MAS`, `VIS.DSC` |
| 7 Sort into categories | F3 | A, C | `COG.CLS`, `VIS.MAS` |
| 6 Sounds with pictures | F1 | D, E | `AUD.REC`, `AUD.ENV`, `AUD.DSC`, `LNG.REC`, `LNG.VOC` |

Coverage of the five:

| Domain | Covered | How |
| --- | --- | --- |
| A Cognitive | Yes | Memory, classification, logic |
| B Attention | Secondary only | `ATT.SEL`, `ATT.VIS` as secondary |
| C Visual perception | Yes | Memory, discrimination, matching and sorting |
| D Auditory perception | Yes | Sound recognition, environmental sounds, discrimination |
| E Speech and language | Receptive only | Vocabulary and receptive language (6) |
| F Motor | Secondary only | Dragging in 7 |
| G Social and emotional | **No** | – |
| H Academic readiness | Content only | Letters/numerals as content in 4 and 6 |
| I Daily living | Content only | Sorting clothes or belongings in 7 |

Points for BK-023 [Suggestion]:

- The five need only 3 families (F1, F2, F3), so they also prove the shared framework.
- Domain G has no MVP engine. Engine 12 (facial emotions) is a preset of F1 and adds little code, mostly assets; the specialists may want to swap it in or add it.
- The MVP must include the full loop from the user's input: specialist assigns → child plays at home → center sees statistics per skill and plan (BK-023 criteria). The engine contract (section 2) and the event flow (section 3) are part of that, not only the five engines.

---

## 8. Open questions

### 8.1 For the user

| # | Question |
| --- | --- |
| Q1 | Do you agree to build ~7 core mechanics and define most of the 25 engines as presets (section 5), keeping 25 engine IDs in the catalog? |
| Q2 | Content layout: option A (full activity files per locale) or B (shared config + locale-specific text/audio) (1.3)? |
| Q3 | Numerals in Arabic activities: Western digits (0–9), Eastern Arabic digits (٠–٩), or a setting per child/activity? Which way do number lines run? (Also a question for the specialists and what local schools use [Unverified].) |
| Q4 | Is it enough that the center sees home results after the next sync (D4 option C), or is near real-time needed? |
| Q5 | Should parents see only summaries, or also per-activity details? |
| Q6 | Audio production: who records the Egyptian Arabic and English voice? Is text-to-speech acceptable for instruction-heavy engines (14), after quality testing? |
| Q7 | Sentence cards (18) and instructions: Egyptian colloquial, Modern Standard Arabic, or both? |
| Q8 | D3 (Flame or plain Flutter) – this catalog assumes option C (Flame only for 11 and 22, maybe 10). |
| Q9 | Should the catalog be extended with options #26–#28 (section 6.2), or stay at the 25 brief engines? |

### 8.2 For the clinical owner (D6)

| # | Question |
| --- | --- |
| Q10 | Success criteria and mastery: which metrics, which values, per developmental level? (No defaults are given here.) |
| Q11 | Hint ladder: which levels per skill, and what counts as an "assisted" response? Should an adult "helped" button exist? |
| Q12 | Colour tasks (24) and children with colour-vision differences: how to handle? |
| Q13 | Rewards: should stars reflect completion/effort only, or also accuracy? (Accuracy-based rewards could feel like punishment.) |
| Q14 | Time limits: allowed for any skill? If yes, which, and how is expiry shown? |
| Q15 | Automatic difficulty: may the app adjust within bounds (`auto_within_bounds`), or only recommend? Which rules? |
| Q16 | Confirm the five MVP engines; add or swap in engine 12 (emotions) for domain G? |
| Q17 | Gap skills (6.2): which options for attention shifting, response inhibition, cause and effect, turn-taking, expressive language? |
| Q18 | Are the proposed `errorType` codes useful? Which error patterns do specialists want to see? |
| Q19 | Arabic tracing: which source for stroke order and direction, and which letter forms? |
| Q20 | Emotion faces and social scenarios: style, emotion set, cultural fit; who reviews? |
| Q21 | Typical number of questions per activity and session length for the target group, as starting values in configs. |
| Q22 | Primary + secondary skills per activity (taxonomy question 15): are secondary skills recorded in progress reports, or shown only as context? |

---

## 9. Summary

| Item | Proposal |
| --- | --- |
| Engines | 25 from brief section 5, IDs `ENG.*` [Suggestion]; 3 optional gap engines (#26–#28) |
| Exercise | Engine + configuration (all brief section 6 fields) + content; pure data |
| Results | Per-trial events with skill ID, activity, plan, `source: game`, device time, offline queue; all brief section 9 metrics |
| Monitoring | Device → backend → specialist dashboard per child, skill and plan, after sync [Assumption – pending D4] |
| Families | 7 core mechanics; MVP five use 3 of them |
| Open | D3, D4, D6, D14; questions Q1–Q22 |
