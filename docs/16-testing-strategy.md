# 16 – Testing and validation strategy

- Backlog: BK-025 · Phase 1 · Batch 05
- Status: Draft for user review
- Date: 2026-12-06
- Sources: `docs/brief-center.md` (B§), `docs/brief.md` (risks), CLAUDE.md (CL§), `docs/project/DECISIONS.md` (D…), `docs/04-game-engine-catalog.md` (CAT), `docs/08-functional-requirements.md` (FR), `docs/09-non-functional-requirements.md` (NFR), `docs/11-database-model.md` (DB), `docs/12-architecture.md` (ARCH), and the current test code in `apps/benaa_app/test/` and `packages/design_system/test/`.

Labels (CL§10): **[Suggestion]** = Claude's proposal · **[Unverified]** = fact not confirmed · **[Assumption – pending Dx]** = depends on an open decision.

---

## 1. Principles

1. **Two languages, many screens, one person (D5).** Most checks must be automatic and run in CI, so the user is not the test team. Manual checks are kept for what machines cannot judge: whether children understand an activity, whether the Egyptian Arabic sounds natural, whether a specialist finds a report useful.
2. **Test the product, never the child.** No test, usability session or pilot metric judges a child's development. Game data is practice data, not a diagnosis or a validated assessment (B§9, NFR-SAFE-05, D19).
3. **Fictional data only.** No real child data in the repository, test fixtures, goldens, screenshots or test databases (CL§2, NFR-PRIV-11). Usability sessions before the D7 legal check use fictional profiles on a staging backend [Assumption – pending D7].
4. **Never claim a check that did not run** (CL§5). When the Flutter SDK or a runner is missing, the report says "Not verified – run CI on GitHub".
5. **Visual changes need user approval** (CL§6). A golden file is updated only together with a screenshot set the user approves.

---

## 2. Current state (read 2026-12-06)

| Item | What exists |
| --- | --- |
| CI | `.github/workflows/ci.yml`: one job `flutter` – Melos bootstrap, `format:check`, `analyze --fatal-infos`, `melos run test` (unit, widget, golden) on pinned Flutter 3.50.2; golden failures uploaded as artifact |
| Golden harness | `apps/benaa_app/test/helpers/devices.dart` (device matrix of CL§9 with safe-area insets, pixel ratio 2), `pump_app.dart`, `test_fonts.dart` (bundled fonts); `flutter_test_config.dart` with a tolerant comparator (0.05 % differing pixels) |
| Golden tests | `bk033_golden_test.dart` (welcome 2 × 5 × 2 orientations, child home and skills world 2 × 5 × landscape, low-stimulation and high-contrast on ipad11) and `packages/design_system/test/bk019_golden_test.dart` (design-system specimens); 84 PNG files in total |
| Widget tests | `bk033_widget_test.dart` |
| Not yet present | Unit tests for engines and sync (no such code yet), content validator, backend/RLS tests in CI, integration tests, accessibility guideline tests, performance runs |

The DB model (DB§20) records a local SQL smoke test on plain PostgreSQL 16 with stubs for Supabase `auth` and `storage`: 35 of 35 RLS checks passed. It is the seed for the backend test suite (section 3.6), not a substitute for tests on real Supabase.

---

## 3. Test levels

Overview. "CI job" names follow ARCH§12 (existing job `flutter`; proposed jobs `checks`, `content`, `backend`, `build` [Suggestion]).

| # | Level | What it proves | Tools [Suggestion] | Runs | Blocking? |
| --- | --- | --- | --- | --- | --- |
| 3.1 | Unit | Logic is correct: models, event schema, engine state machine, hint ladder, scoring, item picker, direction helper, numeral formatter (D16, D43), outbox, conflict rules, override merge | `test`, fake clock | CI `flutter`, every PR | Yes |
| 3.2 | Engine contract | Every engine preset honours the shared contract (CAT§2, ARCH§8.7) | Shared suite in `game_engine/testing` | CI `flutter` | Yes |
| 3.3 | Widget | Screens behave: navigation, parental gate, specialist PIN, child switch clears state, tap alternatives, semantics | `flutter_test` with fake repositories | CI `flutter` | Yes |
| 3.4 | Golden | Screens and engine states look as approved in ar/en × device matrix × orientation × mode | Existing harness | CI `flutter` | Yes |
| 3.5 | Integration | Real app flows on a device/emulator: offline play, kill-and-restart, sync, G3 JSON-only exercise | `integration_test`, local Supabase | Before each release; CI later [Unverified – emulator on hosted runners] | Yes for release |
| 3.6 | Backend / RLS | Migrations apply; RLS denies and allows the right rows per role; idempotent ingest; triggers | SQL tests on local Supabase (pgTAP [Unverified – availability]) | CI `backend` on PRs touching `backend/` | Yes |
| 3.7 | Content validation | Every activity, content set and asset manifest is valid before it can be reviewed | Dart CLI `benaa_content:validate` (ARCH§8.4) | CI `content` on PRs touching `content/` or schemas; locally before commit | Yes |
| 3.8 | Accessibility | Target sizes, labels, contrast, text scale, tap alternatives, modes | `flutter_test` guideline matchers + goldens + manual screen-reader pass | CI (automatic part); manual before release | Automatic part yes |
| 3.9 | Performance | Start, activity open, tap feedback, frame rate on low-end devices | Profile builds, DevTools | Manual, per release candidate | Release gate |
| 3.10 | Privacy and security | No child data in logs; no ad/analytics SDKs; no secrets; RLS on every table | Marker-name test, dependency allow-list, secret scan, SQL check | CI `checks`, `backend` | Yes |
| 3.11 | Usability | Children, parents and specialists can use it | Moderated sessions (section 5) | Per milestone (G3, G4, pilot) | Feeds backlog |
| 3.12 | Pilot validation | The product works in real use at the center | Product metrics (section 6) | Phase 5 | Feeds go/no-go |

### 3.1 Unit tests

| Package | Must cover |
| --- | --- |
| `core_models` | JSON round-trip of `ActivityConfig`, content set, result event (CAT§2.5); unknown `schemaVersion` rejected; event has `childRef` only, never a name (NFR-PRIV-03) |
| `game_engine` | Lifecycle transitions (CAT§2.4) incl. `paused`, `exited_early`, `timeout` only when `timeLimit` set; hint ladder records `assisted = true` after any hint; wrong answer keeps the trial open and never removes stars (NFR-SAFE-02); item picker is deterministic with a seed; direction helper (start/end) for RTL and LTR (NFR-L10N-04) |
| `data` | Outbox writes before send; resend after lost reply creates no duplicate (`eventId`); conflict rules (NFR-OFF-06); merge order preset ← activity ← assignment ← child accessibility settings (ARCH§8.1) |
| `l10n` / formatters | Numerals per child setting (D16) and Western digits on child UI (D43); dates and mixed-direction text (NFR-L10N-07) |
| `content` (tooling) | Validator rules, each with a passing and a failing fixture (section 3.7) |

Coverage [Suggestion]: report per package in CI; higher target for `game_engine`, `data` (sync) and `content` (validator) than for UI packages (NFR-MAINT-06). The target values are set when the packages exist.

### 3.2 Engine contract tests

Every preset of the 5 MVP engines (CAT§7; final list in BK-023) passes the shared suite of ARCH§8.7: lifecycle states render in ar and en; minimum target size on `phone_small`; tap alternative for every drag; no punishment cue in `feedback_try_again`; valid events for a scripted play-through; low-stimulation and high-contrast flags honoured; `exited_early` keeps partial results. A new preset cannot be merged without passing it.

### 3.3 Widget tests

- Each screen with fake repositories and a fixed locale and clock.
- Role and access behaviour in the UI: parental gate before parent area and any link out (D11, NFR-SEC-05); specialist PIN and auto-lock; child switch clears the previous child's state (NFR-SEC-06). The server-side enforcement is tested in 3.6, because UI checks alone prove nothing about access (NFR-SEC-01).
- Child mode never shows time, streaks, percentages or levels as developmental levels (D23, NFR-SAFE-03): text finders assert the absence of these widgets.
- Parent area shows only what D26 allows (done/not done; released progress and notes).

### 3.4 Golden tests (ar/en × device matrix)

**Matrix.** Device IDs from CL§9 and `devices.dart`: `phone_small` 360 × 800, `iphone` 393 × 852, `tablet_android` 800 × 1280, `ipad11` 834 × 1194, `ipad13` 1032 × 1376. CL§9 asks to verify these sizes against current device specs before freezing; this has not been done in this document **[Unverified]**.

**Orientation (D8).** Skill Building (child) screens: landscape only. Parent screens: portrait on phones, both on tablets. Specialist mode and dashboard: tablet landscape and web widths.

**Rule per screen type [Suggestion]** (keeps the number of PNG files manageable for one reviewer):

| Screen type | Locales | Devices | Orientations | Modes |
| --- | --- | --- | --- | --- |
| Child screen (home, skills world, rewards) | ar, en | all 5 | landscape | standard on all; low-stimulation and high-contrast on `phone_small` and `ipad11` |
| Engine state (each of the ~9 lifecycle states of CAT§2.4 that has its own look) | ar, en | all 5 | landscape | standard on all; low-stimulation and high-contrast on `ipad11` |
| Parent screen | ar, en | all 5 | portrait on phones; portrait + landscape on tablets | standard; text scale 1.5 and 2.0 on `phone_small` (NFR-A11Y-03) |
| Specialist-mode screen in the app | ar, en | tablets | landscape | standard; high-contrast on `ipad11` |
| Dashboard (Flutter Web) | ar, en | widths 1024, 1280, 1440 [Suggestion] | – | standard; text scale 2.0 at 1280 |

**Size estimate for the engines.** 5 engines × about 9 states × 2 locales × 5 devices = **450** standard goldens, plus 5 × 9 × 2 × 2 modes on `ipad11` = **180**, about 630 PNG files for the MVP engines alone [Suggestion – count depends on the final state list]. The full set is kept as regression tests; the screenshot set sent to the user per batch contains only new or changed files.

**Rules.**
- File name `<BK-id>_<screen>_<ar|en>_<device>_<orientation>.png` (CL§6); mode suffix when not standard, e.g. `…_ipad11_landscape_lowstim.png` [Suggestion].
- Pinned Flutter version and bundled fonts (ARCH§13); the comparator tolerance stays at the current 0.05 % unless the user agrees to change it.
- `--update-goldens` is run only for intended visual changes; the commit message names the BK item; the item stays `Awaiting visual approval` until the user approves (CL§6).
- Engine goldens use fixed seeds and fictional placeholder art until assets arrive; placeholders carry their AR ID and never ship (CL§7).

### 3.5 Integration tests

| Scenario | Proves |
| --- | --- |
| Airplane-mode play of a cached assigned activity, events queued, reconnect → events reach the backend once | NFR-OFF-01, -03, -04, NFR-PERF-07 |
| App killed during play and restarted → queued events intact | NFR-OFF-02 |
| Server reply lost → resend → no duplicate row | NFR-OFF-04 |
| Assignment paused or activity version changed while offline → applied at next sync; old-version events kept with their version | NFR-OFF-06, FR-SY-06 |
| Shared center tablet: specialist PIN, switch between two fictional children, cache and state isolated | NFR-SEC-06; [Assumption – pending D40, D42] |
| **G3**: add a new activity JSON for an existing preset in a temp copy of `content/`, run validator and runner with a fake sink, events emitted, no `.dart` file changed | NFR-MAINT-03, Gate G3 (ARCH§8.5) |
| Logout / child removed → local cache purged | NFR-OFF-10 |
| Low-stimulation setting changed on one device → applies on another after sync | NFR-A11Y-06 |

Where: Android emulator and one iOS simulator locally; on GitHub-hosted runners only if the emulator setup proves reliable **[Unverified]**. Until then integration tests are a release gate run by the user with the exact commands listed in the batch report.

### 3.6 Backend and RLS tests

- Run against local Supabase in Docker (ARCH§12 `backend` job) **[Unverified – Docker on hosted runners to be confirmed]**; start from the DB§20 smoke test and extend it.
- **One test file per role** (admin, specialist, guardian, `anon`) with fictional users, plus **denial cases**: other family's child, unassigned specialist, other center (NFR-SEC-03, NFR-SEC-04).
- Decision-specific cases: admin clinical reads only through the audited function, writing `clinical.read` with a purpose (D32; [Assumption – pending D41] for the purpose list); guardian can change comfort settings only (D33); guardian sees only released items (D26); free practice visibility (D27).
- Triggers not yet tested in DB§20: immutability of approved versions, assignment only of assignable versions (section on states in `docs/18-specialist-review.md`), TTS blocks approval (D18, FR-LIB-10), history and audit rows.
- `ingest_events`: idempotent on `eventId`; rejects events for a child the caller may not write; `ingest.rejected` count logged without payload.
- Structural checks: every table in `public` has RLS enabled (NFR-SEC-02); every tenant table has `center_id not null` (DB§14); migrations apply on an empty database and on a fictional-data copy (NFR-REL-07).

### 3.7 Content JSON validation

The validator (ARCH§8.4) runs locally and in CI. Each rule has a fixture that passes and one that fails:

1. JSON Schema of the common activity fields (CAT§2.2) for the declared `schemaVersion`.
2. `engineParams` against the preset's `paramsSchema`; `engineId` exists.
3. Primary skill exists in the taxonomy and is eligible for the engine (FR-LIB-03).
4. Every referenced item, image and audio file exists for each declared locale; an activity that declares `en` has English audio (NFR-L10N-05, -10, NFR-CONT-03).
5. Asset budgets (NFR-PERF-05) and formats (see `docs/17-content-production.md`).
6. TTS audio only with review status `draft` (D18, NFR-CONT-04).
7. Every asset has origin and licence notes (NFR-CONT-05).
8. No visible text outside text keys; IDs unique; `version` incremented when content changed.
9. No default success criteria: `successCriteria.value` stays `null` unless set by a specialist (NFR-CONT-06).
10. Naming conventions of `docs/17-content-production.md` [Suggestion].

The same validator runs on the device before play (defence in depth, ARCH§8.4).

### 3.8 Accessibility

| Check | How | Auto/manual |
| --- | --- | --- |
| Touch targets ≥ 48 dp; child elements ≥ 64 dp [Suggestion]; never smaller on `phone_small` | `flutter_test` guideline matchers (`androidTapTargetGuideline`, `iOSTapTargetGuideline`) plus a custom 64 dp check for child elements | Auto |
| Labels on tappable controls | `labeledTapTargetGuideline`; semantics finders | Auto |
| Text contrast on adult screens (WCAG 2.2 AA target, NFR-A11Y-04) | `textContrastGuideline` on widget tests; contrast check on design tokens | Auto |
| Text scale 1.0 / 1.5 / 2.0 on adult screens | Goldens (3.4) and overflow check (`tester.takeException()`) | Auto |
| Tap alternative for every drag | Engine contract (3.2) | Auto |
| Low-stimulation and high-contrast modes | Goldens + contract | Auto |
| Reduced motion honoured | Widget test with the platform flag | Auto |
| TalkBack / VoiceOver reading order in RTL and LTR (adult screens) | Checklist on one Android and one iOS device | Manual, per release |
| Parental gate usable by low-literacy adults (NFR-A11Y-15) | Usability session (section 5) | Manual |

The guideline matchers named above exist in `flutter_test`; their exact behaviour on the pinned Flutter version is to be confirmed when the first test is written **[Unverified]**.

### 3.9 Performance on low-end devices

- **Reference devices [Suggestion]:** one low-end Android phone (the `phone_small` class, an older model with little RAM), one low-end Android tablet, and one iPad. Which physical devices are available is a question for the user (section 9, Q1). Emulators are not used for timing.
- **Measured in profile mode:** cold start (NFR-PERF-01, target about 3 s [Suggestion]); cached activity open (NFR-PERF-02, about 1 s); tap-to-feedback (NFR-PERF-03, about 100 ms); jank and frame rate during feedback animations and Flame scenes (NFR-PERF-04); sync of a large fictional queue without UI freeze (NFR-PERF-09); first content download size for one child's assignments (NFR-PERF-06).
- **Recorded** in a short table per release candidate (device, OS, app version, result). Regressions above an agreed margin block the release [Suggestion].
- Asset size budgets are checked automatically in 3.7, which prevents most regressions before they reach a device.

### 3.10 Privacy and security checks

- Marker-name test: a fictional child named e.g. `ZZ_TEST_NAME` goes through key flows; the name never appears in logs or error payloads (ARCH§6.6, NFR-PRIV-04).
- Dependency allow-list: no analytics or advertising SDKs (NFR-PRIV-05).
- Secret scan (NFR-SEC-10) and fictional-data scan (NFR-PRIV-11).
- RLS-enabled check (3.6).
- Security review (threat model + RLS review) before the pilot uses real child data (NFR-SEC-14).

---

## 4. What runs in CI

| When | Job | Content |
| --- | --- | --- |
| Every PR and push to `main` | `flutter` (exists) | Format, analyze, unit, contract, widget, golden, automatic accessibility checks |
| Every PR [Suggestion] | `checks` | ARB key parity (NFR-L10N-02), no hex outside `design_system` (NFR-MAINT-05), package dependency rules (ARCH§5.2), dependency allow-list, secret scan, fictional-data scan |
| PR touching `content/` or schemas [Suggestion] | `content` | Validator over the whole `content/` (3.7) |
| PR touching `backend/` [Suggestion] | `backend` | Local Supabase, migrations, RLS and trigger tests, RLS-enabled check |
| Tag `v*` [Suggestion] | `build` | Android App Bundle, iOS build, dashboard web build |
| Not in CI (manual, listed in each batch report) | – | Integration tests (until runners are proven), performance, screen readers, usability, listening check of audio |

The user moves code to GitHub manually (CL§1), so CI runs after each batch upload. Locally, Claude Code runs `melos run analyze` and `melos run test` when the SDK is available, and writes "Not verified – run CI on GitHub" when it is not.

---

## 5. Usability testing with children, parents and specialists

### 5.1 Purpose and limits

- Goal: find what in the **app** is confusing, tiring, too stimulating or hard to reach. Not to measure a child's abilities.
- Results are written as **app problems** ("the replay button was not found"), never as child traits ("child X cannot…").
- No diagnostic or clinical claims are made or implied, in session notes, reports or communication with families (NFR-SAFE-05).

### 5.2 Ethics and consent [Suggestion – to be reviewed by the legal consultant (D7) and the clinical owner (D6)]

| Topic | Rule |
| --- | --- |
| Guardian consent | Written, informed consent from a legal guardian before the session, in Arabic (English on request): purpose, what happens, what is noted, that participation is voluntary and can stop at any time without effect on the child's care at the center |
| Child assent | The child is asked in simple words (and with a picture if useful) whether they want to play; any sign of unwillingness or distress ends the session; no persuasion |
| Who is present | A specialist the child knows, and the guardian if they wish; the facilitator never leaves the child alone with the device |
| Length | Short sessions, set by the specialist for each child; breaks on request |
| Recording | No video or audio of the child by default; notes only, using a participant code (P01…), no names; if screen recording is ever wanted, it records the screen only, with separate consent, and is deleted after analysis |
| Data | Fictional profiles on a staging backend; no real child data in the app before the D7 legal check [Assumption – pending D7] |
| Results | Kept by the center; not published. If the center ever wants to publish findings as research, ethics committee approval may be required **[Unverified]** – to be checked before such sessions start |
| Low-stimulation | Session room calm; device in the child's usual sound and animation settings |
| Payment / rewards | No incentives that pressure participation [Suggestion]; a thank-you for families is a center decision |

### 5.3 Who and when [Suggestion]

| Round | When | Participants | Focus |
| --- | --- | --- | --- |
| R1 – prototype | Before G3 (first engine playable) | 2–3 specialists; 3–5 children chosen by specialists across personas (`docs/05-personas.md`) | Can a child start, understand the audio instruction without reading, use hint and replay, recover after a wrong answer, finish? Signs of overstimulation |
| R2 – MVP loop | Before G4 | Specialists, 3–5 parents (incl. at least one with low literacy), children | Parent gate, parent area, understanding of "practice data, not a diagnosis"; specialist assigns and reads results |
| R3 – pilot start | Phase 5 week 1 | Pilot families and staff | Install, login, offline at home, sync |

Participant numbers are planning values, not statistical samples.

### 5.4 Methods

- **Children:** observation with a task list; the facilitator notes where the child hesitates, taps wrong areas, looks for help, or shows stress; the specialist judges when to stop.
- **Parents:** short tasks + think-aloud; a few plain-language questions afterwards (Arabic); a comprehension check that the parent understands results are practice data, not a diagnosis.
- **Specialists:** tasks in the dashboard (find child, assign activity, override difficulty, read per-skill results) + questions on usefulness.
- Any questionnaire is a simple project questionnaire, not a validated instrument, and is not presented as one.

### 5.5 Output

Each round produces a list of findings with severity (blocks task / slows / cosmetic) [Suggestion], each linked to a new or existing backlog item. Findings about content go into the content review (see `docs/18-specialist-review.md`).

---

## 6. Pilot validation metrics (product, not clinical)

The pilot (Phase 5, PLAN.md) checks whether the **product works** at Benaa Center. It does **not** test whether children improve, and no result is reported as clinical effectiveness.

| Area | Metric [Suggestion] | Source |
| --- | --- | --- |
| Loop works | Share of assigned home activities whose results reach the dashboard; median time from play to arrival (sync delay) | Events: `deviceTimestamp` vs server receive time |
| Reliability | Crash-free sessions; sync errors (`ingest.rejected` counts); devices with unsent data older than the threshold | Error records (D31 pending), audit counts |
| Engines and content quality | Early exits per activity version; hint use per item (outliers point to unclear items or pictures); items where many children choose the same wrong option (possible bad distractor) | Aggregated events, never per-child comparisons |
| Specialist efficiency | Time to assign an activity; share of specialists using the dashboard weekly; rating of per-skill reports as useful for plan review (short survey, VIS§6.2) | Dashboard usage counts, survey |
| Family use | Share of families with at least one completed home activity per week (VIS§6.3) – reported without pushing play time (B§11) | Events |
| Content pipeline | Share of assigned activities that passed specialist review (target 100 %, VIS§6.2); defects found after publish | Review records |
| Trust and safety | Consent recorded for every child; zero third-party SDKs; parent comprehension of the "not a diagnosis" statement | Consent records, build check, R2/R3 sessions |
| Accessibility | Open accessibility issues by severity | Backlog |

Rules:
- Metrics are aggregates over activity versions, engines or devices; no ranking of children, specialists or families.
- The purpose "product improvement" must be covered by the consent text before real data is used for it [Assumption – pending D7].
- Targets are set by the user and the clinical owner before the pilot (VIS§6); none are given here.

---

## 7. Definition of Done per item type

Common to all: acceptance criteria met; one commit per item (`BK-xxx: <title>`); tracking files updated by the orchestrator; open decisions and assumptions listed; checks that did not run are reported as "Not verified".

| Item type | Done when |
| --- | --- |
| **Doc** | Markdown in `docs/`; labels [Suggestion]/[Unverified]/[Assumption] used; sources linked; no invented facts; cross-references valid |
| **UI screen / widget** | Strings from ARB (ar + en); tokens only; responsive by width class; widget tests; goldens per section 3.4; automatic a11y checks pass; screenshots delivered and **approved by the user** (CL§6); RTL mirroring per D46 |
| **Engine preset** | Contract suite passes (3.2); unit tests of params and error codes; goldens of every state; at least one valid example activity in `content/` passing the validator; tap alternative; events validated; screenshots approved |
| **Activity / content set** | Validator passes (3.7); assets present for every declared locale; recorded audio for release (D18); review state `approved` by the clinical reviewer and `published` (see `docs/18-specialist-review.md`) [Assumption – pending D6]; preview checked on `phone_small` and one tablet in each declared locale |
| **Asset (image / audio)** | Request in `ASSET_REQUESTS.md` (images); file matches spec (format, size, transparency, loudness); origin and licence notes; style and no-text check; status `Integrated` |
| **Backend change (migration, RLS, function)** | Migration applies on empty DB and fictional copy; RLS tests incl. denial cases; RLS-enabled check; audit rows where required; docs/11 updated by the orchestrator |
| **Bug fix** | A failing test that reproduces the bug is added first and passes after the fix |
| **Release candidate** | All CI jobs green; integration tests run; performance table filled on reference devices; screen-reader checklist done; privacy checks done; changelog |

---

## 8. Test data

- Fictional children, guardians and specialists with clearly fake names (e.g. prefix `ZZ_`), random UUIDs, birth month/year only (DB§15).
- Seed file in `backend/supabase/` and fixture builders in `core_models` testing utilities [Suggestion].
- Golden tests use placeholder or approved fictional art only; no photos of real people.

---

## 9. Open questions (candidate decisions)

| # | Question | Options | Recommendation |
| --- | --- | --- | --- |
| Q1 | Which physical reference devices are available for performance and screen-reader tests? | A) User's own devices B) Center tablets C) Buy one low-end Android phone | A + B, plus C if no low-end Android exists [Suggestion] |
| Q2 | Who facilitates usability sessions with children (D5: user alone)? | A) Clinical owner with the user B) Another specialist | A [Assumption – pending D6] |
| Q3 | Consent form for usability sessions: who drafts and approves it? | A) Claude drafts, legal consultant and center approve B) Center's own form | A [Assumption – pending D7] |
| Q4 | Run integration tests on GitHub-hosted emulators or only locally before release? | A) Local only B) CI after a trial | A for the MVP [Suggestion] |
| Q5 | Accept the reduced golden matrix for modes (section 3.4) instead of every mode on every device? | A) Accept B) Full matrix | A [Suggestion] |

## 10. Assumptions

- [Assumption – pending D6] Clinical owner approves content and co-facilitates sessions with children.
- [Assumption – pending D7] No real child data in any environment before the legal check; usability sessions use fictional data; consent wording reviewed by the consultant.
- [Assumption – pending D31] Crash-free metric uses the first-party error records proposed in ARCH§14.3.
- [Assumption – pending D39] Riverpod overrides are used for fakes in widget and golden tests.
- Engine state list and preset list follow CAT§2.4 and CAT§7; the final MVP engine list comes from BK-023.
