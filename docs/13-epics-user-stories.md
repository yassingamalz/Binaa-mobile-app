# 13 – Epics and user stories

- Backlog: BK-022 · Phase 1 · Batch 05
- Status: **Draft for the user's approval at Gate G1.** All epics and stories are **[Suggestion]** until the user approves them.
- Sources: `docs/07-sitemap.md` (routes), `docs/08-functional-requirements.md` (FR), `docs/09-non-functional-requirements.md` (NFR), `docs/06-user-journeys.md` (J1–J10), `docs/05-personas.md`, `docs/04-game-engine-catalog.md`, `docs/11-database-model.md`, `docs/12-architecture.md`, `docs/project/DECISIONS.md`, `docs/project/USER_INPUT.md`.
- The stories themselves, as GitHub-ready issues in the BACKLOG template, are in `docs/project/_proposed_backlog_batch05.md` (BK-035 – BK-094). The orchestrator merges them into `BACKLOG.md`. This document holds the epics, the traceability and the story map.
- Companion documents: `docs/14-mvp-scope.md` (what is MVP and why; gates), `docs/15-roadmap.md` (order, relative size, dependencies).

Markers (CLAUDE.md section 10): **[Suggestion]** = Claude's proposal. **[Unverified]** = not confirmed. **[Assumption – pending Dx]** = follows Claude's recommended option for an open decision.

---

## 1. How the stories were cut [Suggestion]

| Rule | Why |
| --- | --- |
| One story ≈ one screen group or one technical capability that can be tested and shown on its own | Fits one batch item and one commit (`BK-0xx: <title>`), CLAUDE.md section 5 |
| Each story names the FR/NFR IDs it satisfies in its first acceptance criterion | Traceability without repeating requirement text |
| Visual stories are "Done" only with goldens (ar/en × device matrix × D8 orientation) and user approval | CLAUDE.md sections 6 and 9 |
| Engines: one story per **family** (with its first preset) plus one per extra MVP preset | D15 (about 7 families, engines are presets); each engine still gets its own screenshots and specialist review |
| No story sets clinical values | NFR-CONT-06; values come from the clinical owner (D6) |
| Later items are kept coarse (one issue per area) and split when scheduled after the pilot | Keeps the backlog workable for one person (D5) |
| Size S / M / L is relative effort only, no durations | D5: one person with Claude Code; BK-024 criteria |

**Count:** 60 stories – **48 MVP**, **12 Later**. MVP sizes: 6 S, 31 M, 11 L.

---

## 2. Epics

Phase = phase in which most of the epic's stories fall (PLAN.md). Routes from `docs/07-sitemap.md`.

| Epic | Name | Goal | FR | NFR (main) | Routes | Phase | Stories (MVP / Later) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| E01 | Foundations | Shared models, backend schema with RLS, app skeleton, CI guards and token-based screens, so every later story builds on the same base | FR-RA-01 (event schema), FR-RA-11 | NFR-SEC-01 – 04, NFR-SEC-09, NFR-SEC-10, NFR-PRIV-04, -05, -11, NFR-MAINT-01 – 09, NFR-L10N-02, NFR-REL-04, -07 | – (BE), standard states for all routes | P2 | BK-035 – BK-039 (5 / 0) |
| E02 | Identity, access and consent | Invited adults sign in, see only their roles; guardian consent per child; child mode locked by adult gate and specialist PIN | FR-ID-01 – 11, FR-CS-01, FR-CM-17, FR-LC-01 | NFR-SEC-05, -06, NFR-PRIV-01, NFR-OFF-09, -10, NFR-A11Y-15 | A01 – A07, S01 | P2 | BK-040 – BK-044 (5 / 0) |
| E03 | Dashboard: admin and child records | Admin manages accounts, children, guardians and case assignment; specialist opens a child profile and records assessments and observations | FR-AD-01 – 05, FR-CP-01 – 11, FR-LC-05 | NFR-SEC-09, -11, NFR-PRIV-06, -07 (MVP part), NFR-A11Y-04 | W02, W03, W08, W09, W11 | P2 (BK-049 in P4) | BK-045 – BK-049 (5 / 0) |
| E04 | Offline cache and sync | Assigned activities play offline; results reach the center after sync; everyone sees sync status | FR-SY-01 – 07, FR-CM-18 | NFR-OFF-01 – 10, NFR-PERF-07, -09, NFR-REL-01, -06 | BE; P01, S01, W02, W03 (status) | P2 (BK-051 in P4) | BK-050 – BK-051 (2 / 0) |
| E05 | Game engine framework | One contract, registry, runner, schema and shared play components, so engines are data-driven (core principle, USER_INPUT 2026-12-06) | FR-LIB-01, -02, -08, FR-CM-05 – 08, FR-CM-12, FR-RA-01, FR-AS-05 (fixed + lock) | NFR-MAINT-03, -04, NFR-A11Y-01, -06 – 09, -11, NFR-L10N-04, -05, -09, NFR-DEV-05, NFR-SAFE-02 | C05 (player internals) | P3 | BK-052 – BK-054 (3 / 0) |
| E06 | MVP engines | The 5 proposed MVP engines on families F1, F2, F3 [Assumption – pending D6: specialists confirm] | FR-LIB-03 (MVP part) | NFR-L10N-09, NFR-CONT-06, NFR-SAFE-02 | C05 | P3 | BK-055 – BK-059 (5 / 0) |
| E07 | Content pipeline and MVP content | Validated JSON published as immutable versions; reviewed MVP content set; review/publish screen | FR-LIB-06, -07, -09 – 11, FR-AD-04, FR-LC-02 | NFR-CONT-01 – 07, NFR-L10N-05, -10, NFR-PERF-05, NFR-SAFE-09 | W10 | P3 (BK-062 in P4) | BK-060 – BK-062 (3 / 0) |
| E08 | Child mode – Skill Building | Child plays assigned activities at home or in the center, with comfort modes and rewards without competition | FR-CM-01 – 04, FR-CM-09 – 19, FR-AS-08 (child side), FR-PA-06, FR-LC-03 | NFR-SAFE-01 – 04, -07, NFR-A11Y-05 – 07, NFR-DEV-03, NFR-PERF-01 – 03 | C01 – C09, P05 | P4 | BK-063 – BK-067 (5 / 0) |
| E09 | Plans and assignment | Specialist writes the individual plan, finds activities and assigns them with place, frequency and difficulty | FR-PL-01 – 04, -07, -08, FR-LIB-04, -05, FR-AS-01 – 08, -10 | NFR-CONT-06, NFR-SEC-09 | W04, W05, W06 | P4 | BK-068 – BK-070 (3 / 0) |
| E10 | Results, monitoring and control | Center sees statistics per child, skill and plan, and changes plan and activities (USER_INPUT, "control" confirmed) | FR-RA-02 – 11, FR-MON-01 – 12, FR-PL-05, -06, FR-PA-05, FR-RP-01, -05, FR-NT-01 | NFR-SAFE-05, -06, NFR-A11Y-13, NFR-PERF-08, NFR-SEC-09 | W01, W02, W07 | P4 | BK-071 – BK-074 (4 / 0) |
| E11 | Parent area | Parent follows home activities and released progress, in plain words | FR-PA-01 – 04, -08, -09, FR-AS-06 (parent side) | NFR-PRIV-13, NFR-DEV-07, NFR-A11Y-03, -12 | P01 – P04 | P4 | BK-075 – BK-077 (3 / 0) |
| E12 | Center session | Center results tagged and assisted trials marked on the shared tablet | FR-CS-02, -03 | NFR-SAFE-06 | S02 | P4 | BK-078 (1 / 0) |
| E13 | Pilot readiness | Legal texts, security review, backups, builds and the pilot itself | – | NFR-PRIV-08 – 10, NFR-SEC-07, -08, -14, NFR-REL-02 – 04, NFR-DEV-06, NFR-PERF-01 – 08 | A05, A06 (texts) | P4 – P5 | BK-079 – BK-082 (4 / 0) |
| E14 | Growth after the pilot | Remaining engines, gap engines, notifications, reports, AI, builder, multi-center, motor access | FR-LIB-03 (rest), FR-NT-02, -03, FR-RP-02 – 04, FR-AD-06, -07, FR-AI-01 – 06, FR-AS-09, FR-PA-07, -10 | NFR-PRIV-07 (Later part), -12, NFR-SAFE-08, NFR-A11Y-10, -14 | A08, later routes | P5 | BK-083 – BK-094 (0 / 12) |

Not given new IDs (already in the backlog or deferred by decision): communication module (**BK-030**, D9/D10); center operations – reception, appointments, finance (**D20**, after the pilot; needs its own discovery); full live session management (FR-CS-04).

---

## 3. Story index

Scope = MVP or Later [Suggestion]. Size = relative effort (S < M < L) [Suggestion]. V = Visual (screenshots + approval).

| ID | Story | Epic | Phase | Size | Scope | V | Routes | FR |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| BK-035 | Core domain models package | E01 | P2 | M | MVP | no | – | FR-RA-01 (schema) |
| BK-036 | Supabase schema, RLS and SQL tests | E01 | P2 | L | MVP | no | BE | FR-RA-11, D32, D33 rules |
| BK-037 | App foundations: flavors, routing, state, errors, PII-free logging | E01 | P2 | M | MVP | no | – | – |
| BK-038 | CI guard checks | E01 | P2 | M | MVP | no | – | – |
| BK-039 | Design tokens in every screen and standard states | E01 | P2 | M | MVP | yes | all | – |
| BK-040 | Sign-in by invitation and role-based profile picker | E02 | P2 | M | MVP | yes | A01 – A04 | FR-ID-01 – 05, -11 |
| BK-041 | Guardian consent per child | E02 | P2 | M | MVP | yes | A05, A06 | FR-ID-09 |
| BK-042 | Adult gate and protected child mode | E02 | P2 | M | MVP | yes | A07 | FR-ID-06, -07, FR-CM-17 |
| BK-043 | Specialist PIN and fast child switching | E02 | P2 | M | MVP | yes | S01 | FR-ID-08, FR-CS-01 |
| BK-044 | Settings, language and sign-out purge | E02 | P2 | S | MVP | yes | A06 | FR-ID-10, FR-LC-01 |
| BK-045 | Dashboard shell, staff sign-in, account settings | E03 | P2 | M | MVP | yes | W11 | FR-ID-04, FR-LC-05 |
| BK-046 | Admin: users and invitations | E03 | P2 | M | MVP | yes | W08 | FR-AD-01, FR-ID-01 |
| BK-047 | Admin: children, guardians, specialist assignment, center settings | E03 | P2 | M | MVP | yes | W09 | FR-CP-01 – 03, -11, FR-AD-02, -03, -05 |
| BK-048 | Children list and child profile | E03 | P2 | M | MVP | yes | W02, W03 | FR-CP-04, -06, -09, -10 |
| BK-049 | Assessment records, observations, staff-only suggestions | E03 | P4 | M | MVP | yes | W03 | FR-CP-05, -07, -08 |
| BK-050 | Encrypted local cache, outbox and sync worker | E04 | P2 | L | MVP | no | BE | FR-SY-01, -02, -05, -06 |
| BK-051 | Sync status for families and staff | E04 | P4 | S | MVP | yes | P01, S01, W02, W03 | FR-SY-03, -04, -07 |
| BK-052 | Engine contract, registry, runner, result emitter | E05 | P3 | L | MVP | no | C05 | FR-CM-05, FR-RA-01, FR-AS-05 |
| BK-053 | Activity schema, content validator, CI content job | E05 | P3 | M | MVP | no | – | FR-LIB-01, -02, -08 |
| BK-054 | Shared play components | E05 | P3 | L | MVP | yes | C05 | FR-CM-06 – 08, -12 |
| BK-055 | Choice family + "Find the odd one out" | E06 | P3 | M | MVP | yes | C05 | FR-LIB-03 |
| BK-056 | "Match sounds with pictures" (Choice preset) | E06 | P3 | S | MVP | yes | C05 | FR-LIB-03 |
| BK-057 | Pairing family + "Match identical objects" | E06 | P3 | M | MVP | yes | C05 | FR-LIB-03 |
| BK-058 | "Memory matching cards" (Pairing preset) | E06 | P3 | S | MVP | yes | C05 | FR-LIB-03 |
| BK-059 | Slots family + "Sort objects into categories" | E06 | P3 | L | MVP | yes | C05 | FR-LIB-03 |
| BK-060 | Publish pipeline, activity versions, Gate G3 test | E07 | P3 | M | MVP | no | BE | FR-LIB-06, -07, -09 – 11 |
| BK-061 | MVP content set (pictures, Egyptian Arabic and English audio) | E07 | P3 | L | MVP | yes | – | FR-LC-02 |
| BK-062 | Content review and publish screen | E07 | P4 | M | MVP | yes | W10 | FR-AD-04, FR-LIB-07, -09 |
| BK-063 | Child home and today's activities from the plan | E08 | P4 | M | MVP | yes | C01, C03 | FR-CM-01, -02, -18 |
| BK-064 | Skills world: assigned activities and free practice | E08 | P4 | M | MVP | yes | C02 | FR-CM-03, FR-AS-08 |
| BK-065 | Activity details, player and completion | E08 | P4 | M | MVP | yes | C04 – C06 | FR-CM-04 – 10, FR-RA-10 |
| BK-066 | Comfort settings: guardian edits, child mode applies | E08 | P4 | M | MVP | yes | P05, C* | FR-CM-11, -12, -19, FR-PA-06, FR-LC-03 |
| BK-067 | Achievements, rewards, avatar and my progress | E08 | P4 | L | MVP | yes | C07 – C09 | FR-CM-13 – 16 |
| BK-068 | Individual plan and goals with versions | E09 | P4 | L | MVP | yes | W04 | FR-PL-01 – 04, -07, -08 |
| BK-069 | Activity library and preview | E09 | P4 | M | MVP | yes | W05 | FR-LIB-04, -05 |
| BK-070 | Assign and configure activities | E09 | P4 | L | MVP | yes | W06, W04 | FR-AS-01 – 08, -10 |
| BK-071 | Results aggregation per skill | E10 | P4 | L | MVP | no | BE | FR-RA-02 – 06, -08, -10, -11, FR-PL-05 |
| BK-072 | Progress and results view | E10 | P4 | L | MVP | yes | W07 | FR-MON-02 – 05, FR-RA-07, -09, FR-RP-01, -05 |
| BK-073 | Specialist home and ready-for-review list | E10 | P4 | M | MVP | yes | W01, W02 | FR-MON-01, -10, -11, FR-NT-01 |
| BK-074 | Control actions and release to parents | E10 | P4 | M | MVP | yes | W07, W03 | FR-MON-06 – 09, -12, FR-PL-06, FR-PA-05 |
| BK-075 | Parent home and child switcher | E11 | P4 | M | MVP | yes | P01 | FR-PA-01 |
| BK-076 | Home activities and weekly plan | E11 | P4 | M | MVP | yes | P02 | FR-PA-02, -09, FR-AS-06 |
| BK-077 | Progress and recommendations for parents | E11 | P4 | M | MVP | yes | P03, P04 | FR-PA-03, -04, -08 |
| BK-078 | Center session overlay and adult-assisted tag | E12 | P4 | S | MVP | yes | S02 | FR-CS-02, -03 |
| BK-079 | Privacy policy and consent texts ar/en | E13 | P4 | S | MVP | yes | A05, A06 | – (NFR-PRIV-10) |
| BK-080 | Pilot hardening: security review, backups, error reporting | E13 | P4 | M | MVP | no | – | – (NFR-SEC-14, NFR-REL-02 – 04) |
| BK-081 | Pilot builds, distribution, performance check | E13 | P5 | M | MVP | no | – | – (NFR-DEV-06, NFR-PERF) |
| BK-082 | Pilot at Benaa Center: run and feedback | E13 | P5 | M | MVP | no | – | – |
| BK-083 | "Recognize facial emotions" (Choice preset) | E14 | P5 | S | Later* | yes | C05 | FR-LIB-03 |
| BK-084 | Remaining presets on Choice, Pairing, Slots | E14 | P5 | L | Later | yes | C05 | FR-LIB-03 |
| BK-085 | Remaining families: Recall, Scene, Story, Path | E14 | P5 | L | Later | yes | C05 | FR-LIB-03 |
| BK-086 | Gap engines #26–#28 | E14 | P5 | M | Later | yes | C05 | – (D29) |
| BK-087 | Guardian notifications | E14 | P5 | M | Later | yes | A08 | FR-NT-02, -03 |
| BK-088 | Reports: printable, parent export, admin usage, audit viewer | E14 | P5 | M | Later | yes | W07, W08 | FR-RP-02 – 04, FR-AD-06 |
| BK-089 | Difficulty recommendations and AI support | E14 | P5 | L | Later | yes | W05, W07 | FR-AI-01 – 06 |
| BK-090 | Off-screen tasks and parent guidance content | E14 | P5 | S | Later* | yes | W06, P02 | FR-AS-09, FR-PA-07, -10 |
| BK-091 | Automated retention and data export | E14 | P5 | M | Later | no | BE | – (NFR-PRIV-07) |
| BK-092 | Activity builder in the dashboard | E14 | P5 | L | Later | yes | (new W route) | FR-LIB-09 (Later) |
| BK-093 | Multi-center and subscriptions | E14 | P5 | L | Later | yes | (new routes) | FR-AD-07 |
| BK-094 | Motor-access accommodations | E14 | P5 | M | Later | yes | C05 | – (NFR-A11Y-10, -14) |

\* Candidates the user may move into the MVP at G1: BK-083 (if the specialists want domain G in the MVP, catalog Q16) and BK-090 (FR Q7). Each move should swap out an item of similar size (see `docs/14-mvp-scope.md` section 9).

---

## 4. Coverage checks

### 4.1 Every MVP FR has a story

All FRs with priority MVP in `docs/08-functional-requirements.md` map to at least one MVP story in section 3. FRs or FR parts with priority Later map to E14. The only FRs without a new story are:

| FR | Why |
| --- | --- |
| FR-CS-04 | Later (full live session management); depends on center operations (D20) |
| FR-AD-08 | Out of scope until after the pilot (D20) |
| FR-PA-11 | Future communication module, existing BK-030 |
| FR-NT-04 | A rule ("no notifications to the child, no nudges"); checked in BK-063 and BK-087 |
| FR-LC-04 | A rule (staff free text stored as written); checked in BK-049 and BK-068 |

### 4.2 Routes

All 34 MVP routes of `docs/07-sitemap.md` (A01 – A07, C01 – C09, P01 – P05, S01 – S02, W01 – W11) are covered. A08 (candidate) is Later in BK-087 [Suggestion].

### 4.3 User input (USER_INPUT.md, 2026-12-06)

| User input | Stories |
| --- | --- |
| Reusable engines; new exercises from JSON | BK-052, BK-053, BK-060 (G3 test), BK-055 – BK-059 |
| Child plays assigned games on the phone at home | BK-050, BK-063, BK-065, BK-070 |
| Center sees statistics of the games and of the plan | BK-071, BK-072, BK-073, BK-051 |
| "Control" = change the plan and assigned activities (confirmed) | BK-074, BK-070 |
| Child without a center diagnosis can play; suggestions only for staff (D19) | BK-048, BK-049 |

### 4.4 Journeys → stories

| Journey (`docs/06-user-journeys.md`) | Stories |
| --- | --- |
| J1 Onboarding by invitation | BK-046, BK-047, BK-040, BK-041 |
| J2 Intake → profile → goals → assignment | BK-048, BK-049, BK-068, BK-069, BK-070 |
| J3 Center session on a shared tablet | BK-043, BK-063 – BK-065, BK-078 |
| J4 Home play offline, then sync | BK-050, BK-063, BK-065, BK-042 |
| J5 Specialist review and plan change | BK-073, BK-072, BK-074 |
| J6 Parent follows progress | BK-075 – BK-077 |
| J7 Low-stimulation child | BK-066, BK-054, BK-039 |
| J8 Leaving child mode | BK-042, BK-043 |
| J9 Publishing a reviewed activity | BK-053, BK-060, BK-062 |
| J10 Errors and edge cases | BK-039, BK-054, BK-065 |

---

## 5. Definition of Done for every story [Suggestion]

Taken from CLAUDE.md and the NFRs; applies to all stories, so it is not repeated in each issue:

1. Acceptance criteria checked; FR/NFR named in the story verified by the method in `docs/09-non-functional-requirements.md` (GT, WT, UT, IT, DB …).
2. Strings in ARB (ar + en); RTL and LTR both work; tokens only, no hex.
3. Visual stories: goldens on the device matrix in both languages, orientations per D8, user approval (`Awaiting visual approval` until then).
4. `flutter analyze` and tests pass, or the batch report says "Not verified – run CI on GitHub".
5. No child data in logs, tests, goldens; fictional data only.
6. One local commit `BK-0xx: <title>`.

---

## 6. Open questions

1. Accept the new labels `scope:mvp` / `scope:later`, or keep the MVP/Later split only in `docs/14-mvp-scope.md`?
2. Should BK-083 (emotions) or BK-090 (off-screen tasks) move into the MVP? (decide at G1, with a swap)
3. BK-067 bundles C07, C08 and C09. Sitemap Q1 asks whether C09 stays its own screen; if merged into C07 the story gets smaller.
4. Later items are coarse on purpose. Split them only after the pilot report (BK-082)?

## 7. Assumptions

- [Assumption – pending D6] The 5 MVP engines of E06 are the project plan's pick; specialists may swap one (see `docs/14-mvp-scope.md` section 4).
- [Assumption – pending D7] No real child data before the legal check; BK-041, BK-047, BK-079, BK-080, BK-081 carry placeholders until then.
- [Assumption – pending D39] Riverpod, go_router, drift + SQLCipher (BK-035, BK-037, BK-050).
- [Assumption – pending D40, D41, D42] Recommended options in RLS and PIN storage (BK-036, BK-043, BK-048).
- [Assumption – pending D21, D30, D31] Bundle ID, pilot distribution and error reporting per the recommendations (BK-037, BK-080, BK-081).
- D24, D26, D27, D28, D29, D33 are now decided; the stories follow the decided options (the sitemap and FR documents still show them as assumptions).
