# 15 – Development roadmap

- Backlog: BK-024 · Phase 1 · Batch 05
- Status: **Draft for the user's approval at Gate G1.** Order, sizes and batch grouping are **[Suggestion]**.
- Sources: `docs/project/PLAN.md` (phases and gates), `docs/brief.md` (phases, risks), `docs/project/DECISIONS.md` (D5, D6, D7, D20, D29, D39 – D42 …), `docs/13-epics-user-stories.md`, `docs/14-mvp-scope.md`, `docs/12-architecture.md`, `docs/04-game-engine-catalog.md` section 5.3.

Markers: **[Suggestion]** = Claude's proposal · **[Unverified]** = not confirmed · **[Assumption – pending Dx]** = follows Claude's recommended option for an open decision.

---

## 1. Ground rules for this roadmap

- **No durations and no dates.** D5: "Solo io con Claude Code" – one person with Claude Code. Speed depends on the user's available time, review and approval rounds, and on people outside the project (specialists, voice, legal adviser). Dates come only from the user (TIMELINE.md).
- **Effort is relative:** S < M < L, compared with each other only. An L is roughly "several S" of work, not a fixed number of days [Suggestion].
- **Gates stay sequential** (PLAN.md): G1 → G2 → G3 → G4 → pilot. Inside a phase, work can be reordered.
- **Batches** follow CLAUDE.md section 5: 3–8 backlog items, the user's OK before each batch, screenshots for every visual item. Batch numbers below are a proposal; the orchestrator plans them in PLAN.md after G1.
- **What limits speed** is mostly outside the code: visual approval rounds (36 of 48 MVP stories are visual), specialist time (D6), recorded Egyptian Arabic voice (D18) and the legal check (D7).

---

## 2. Starting point (before Phase 2)

| Item | State | Needed before |
| --- | --- | --- |
| G0 – CI green on GitHub + approved screenshots | Open: BK-034 in progress; CI runs only after the user uploads to GitHub | Phase 2 start [Suggestion]; BK-063 builds on the BK-034 screens |
| G1 – discovery documents and MVP freeze | Batch 05 in progress (BK-022 – BK-028) | Phase 2 start |
| D39 libraries | Open | First Phase 2 code (BK-035, BK-037, BK-050) |
| D6 clinical owner | Open | Taxonomy approval (G1 clinical part), Phase 3 content |
| D7 legal check | Open ("Chiedo a un consulente") | Production data, pilot |

---

## 3. Phases after G1, milestones and epic order

### Phase 2 – Foundations → Gate G2

Goal (PLAN.md): design system, RTL/LTR widgets, ARB files, core models, backend and auth with 4 roles, parental consent, offline cache and sync.

| Milestone [Suggestion] | Stories | Epic |
| --- | --- | --- |
| M2.1 Base ready: models, schema with RLS, app skeleton, CI guards, token-based states | BK-035 (M), BK-036 (L), BK-037 (M), BK-038 (M), BK-039 (M) | E01 |
| M2.2 Access in the app: sign-in, consent, gate, PIN, settings | BK-040 (M), BK-041 (M), BK-042 (M), BK-043 (M), BK-044 (S) | E02 |
| M2.3 Dashboard and child records; offline core | BK-045 (M), BK-046 (M), BK-047 (M), BK-048 (M), BK-050 (L) | E03, E04 |
| **G2** – login and child profile end to end in ar and en | criteria in `docs/14-mvp-scope.md` 7.2 | |

Epic order: E01 → E02 → E03, with E04 (BK-050) after BK-036.

### Phase 3 – Game engines → Gate G3

Goal: engine contract and runner, 5 MVP engines, JSON content, Egyptian Arabic audio.

| Milestone [Suggestion] | Stories | Epic |
| --- | --- | --- |
| M3.1 Framework: contract, runner, schema, validator, shared play components | BK-052 (L), BK-053 (M), BK-054 (L) | E05 |
| M3.2 Five engines on three families | BK-055 (M), BK-056 (S), BK-057 (M), BK-058 (S), BK-059 (L) | E06 |
| M3.3 Content pipeline and MVP content | BK-060 (M), BK-061 (L) | E07 |
| **G3** – new exercise from JSON only | criteria in `docs/14-mvp-scope.md` 7.3 | |

Engine order follows catalog 5.3: shared components + F1 (odd one out, then sound–picture) → F2 (match identical, then memory cards) → F3 (sorting). Content work (BK-061) runs as a parallel track from the start of Phase 2 (section 6).

### Phase 4 – MVP → Gate G4

Goal: Benaa app (Skill Building + parent area) and specialist dashboard closing the loop.

| Milestone [Suggestion] | Stories | Epic |
| --- | --- | --- |
| M4.1 Specialist can plan and assign | BK-068 (L), BK-069 (M), BK-070 (L), BK-062 (M) | E09, E07 |
| M4.2 Child plays assigned activities (center and home) | BK-063 (M), BK-064 (M), BK-065 (M), BK-066 (M), BK-078 (S) | E08, E12 |
| M4.3 Center sees and controls (the user's core request) | BK-071 (L), BK-072 (L), BK-073 (M), BK-074 (M), BK-051 (S) | E10, E04 |
| M4.4 Parent area, clinical records, rewards | BK-075 (M), BK-076 (M), BK-077 (M), BK-049 (M), BK-067 (L) | E11, E03, E08 |
| M4.5 Pilot hardening | BK-079 (S), BK-080 (M) | E13 |
| **G4** – full loop in ar and en | criteria in `docs/14-mvp-scope.md` 7.4 | |

Epic order: E09 → E08 → E10 → E11; E12 with E08; E13 last. Reason: the loop is "assign → play → see → control"; building it in that order lets each milestone be demonstrated end to end with fictional data. M4.3 is the milestone that proves the user's main request (USER_INPUT 2026-12-06).

### Phase 5 – Pilot and growth

| Milestone [Suggestion] | Stories | Blocked by |
| --- | --- | --- |
| M5.1 Pilot entry: builds, distribution, performance check | BK-081 (M) | D7, D21, D30, D31 |
| M5.2 Pilot run and report | BK-082 (M) | D6 |
| M5.3 Post-pilot planning: choose from E14, split into issues | BK-083 – BK-094 (Later) | pilot report; D29 for BK-086; D20 for center operations; BK-030 for communication |

[Suggestion] Post-pilot order, to be revisited with the pilot report: (1) fixes from the pilot; (2) emotions engine and more presets on F1–F3 (BK-083, BK-084 – mostly content, little code); (3) notifications and reports (BK-087, BK-088); (4) remaining families (BK-085) and gap engines (BK-086, D29); (5) AI support (BK-089), builder (BK-092), multi-center (BK-093), communication module (BK-030), center operations (D20).

---

## 4. Dependencies between epics

```mermaid
flowchart LR
    G1{{"G1"}} --> E01["E01 Foundations"]
    E01 --> E02["E02 Access and consent"]
    E01 --> E03["E03 Dashboard and child records"]
    E01 --> E04["E04 Offline and sync"]
    E01 --> E05["E05 Engine framework"]
    E02 --> G2{{"G2"}}
    E03 --> G2
    E04 --> G2
    E05 --> E06["E06 MVP engines"]
    E05 --> E07["E07 Content pipeline"]
    CONT["Content track: pictures, voice, review"] --> E07
    E06 --> G3{{"G3"}}
    E07 --> G3
    G2 --> E09["E09 Plans and assignment"]
    G3 --> E08["E08 Child mode"]
    E09 --> E08
    E08 --> E10["E10 Monitoring and control"]
    E09 --> E10
    E10 --> E11["E11 Parent area"]
    E08 --> E12["E12 Center session"]
    E11 --> G4{{"G4"}}
    E12 --> G4
    E10 --> G4
    G4 --> E13["E13 Pilot readiness"]
    LEGAL["D7 legal check"] --> E13
    E13 --> PILOT{{"Pilot"}}
    PILOT --> E14["E14 Growth - Later"]
```

Note [Suggestion]: E05 depends only on BK-035 (the engine package has no backend dependency, `docs/12-architecture.md` 5.2). The framework could therefore start during Phase 2. See option B in section 8.

---

## 5. Story sequence with dependencies (MVP)

| Order | Story | Size | Depends on (stories) | Depends on (decisions) |
| --- | --- | --- | --- | --- |
| 1 | BK-035 Core models | M | – | D39 |
| 2 | BK-036 Schema, RLS, SQL tests | L | BK-035 | D7, D40, D41, D42 |
| 3 | BK-037 App foundations | M | – | D39, D21, D31 |
| 4 | BK-038 CI guard checks | M | BK-036 | – |
| 5 | BK-039 Tokens and standard states | M | BK-034 | – |
| 6 | BK-040 Sign-in and profile picker | M | BK-036, BK-037 | – |
| 7 | BK-041 Consent | M | BK-040 | D7 |
| 8 | BK-042 Adult gate | M | BK-040 | – |
| 9 | BK-043 Specialist PIN | M | BK-040, BK-036 | D40, D42 |
| 10 | BK-044 Settings | S | BK-040, BK-039 | – |
| 11 | BK-045 Dashboard shell | M | BK-036, BK-037 | – |
| 12 | BK-046 Users and invitations | M | BK-045 | – |
| 13 | BK-047 Children and guardians | M | BK-046, BK-041 | D7 |
| 14 | BK-048 Child profile | M | BK-045, BK-047 | D41 |
| 15 | BK-050 Cache, outbox, sync | L | BK-035, BK-036 | D39, D40 |
| – | **G2** | | | |
| 16 | BK-052 Engine contract and runner | L | BK-035 | – |
| 17 | BK-053 Schema and validator | M | BK-052 | – |
| 18 | BK-054 Shared play components | L | BK-052, BK-039 | – |
| 19 | BK-055 Choice + odd one out | M | BK-054 | D6 (confirm) |
| 20 | BK-056 Sound–picture | S | BK-055 | D6 |
| 21 | BK-057 Pairing + match identical | M | BK-054 | D6 |
| 22 | BK-058 Memory cards | S | BK-057 | D6 |
| 23 | BK-059 Slots + sorting | L | BK-054 | D6 |
| 24 | BK-060 Publish pipeline + G3 test | M | BK-053, BK-036 | – |
| 25 | BK-061 MVP content set | L | BK-053, BK-026, BK-027 | **D6**, voice (D18) |
| – | **G3** | | | |
| 26 | BK-068 Plan and goals | L | BK-048 | D6 (criteria are entered by specialists) |
| 27 | BK-069 Library and preview | M | BK-060, BK-045, BK-055 | – |
| 28 | BK-070 Assign and configure | L | BK-068, BK-069, BK-050 | – |
| 29 | BK-062 Review and publish screen | M | BK-060, BK-045 | – |
| 30 | BK-063 Child home and today | M | BK-034, BK-050, BK-042 | – |
| 31 | BK-064 Skills world | M | BK-063, BK-070 | – |
| 32 | BK-065 Details, player, completion | M | BK-063, BK-055, BK-050 | – |
| 33 | BK-066 Comfort settings | M | BK-063, BK-039, BK-050 | – |
| 34 | BK-078 Center session overlay | S | BK-043, BK-065 | – |
| 35 | BK-071 Results aggregation | L | BK-036, BK-050, BK-052 | – |
| 36 | BK-072 Progress and results view | L | BK-071, BK-068 | – |
| 37 | BK-073 Specialist home, review list | M | BK-071, BK-048 | – |
| 38 | BK-074 Control actions, release | M | BK-072, BK-070 | – |
| 39 | BK-051 Sync status | S | BK-050, BK-048 | – |
| 40 | BK-075 Parent home | M | BK-040, BK-050, BK-051 | – |
| 41 | BK-076 Home activities | M | BK-075, BK-070 | – |
| 42 | BK-077 Parent progress and notes | M | BK-075, BK-074 | – |
| 43 | BK-049 Clinical records and suggestions | M | BK-048, BK-071 | D6 (banned terms) |
| 44 | BK-067 Achievements, rewards, progress | L | BK-065 | assets (ARs) |
| 45 | BK-079 Privacy texts | S | BK-041 | **D7** |
| 46 | BK-080 Pilot hardening | M | BK-036, BK-037 | **D7**, D31 |
| – | **G4** | | | |
| 47 | BK-081 Pilot builds | M | BK-080 | **D7, D21, D30** |
| 48 | BK-082 Pilot run | M | BK-081 | **D6** |

---

## 6. Parallel tracks outside the code

These tracks are owned by the user and the center, not by Claude Code. They decide the pace more than the code does [Suggestion].

| Track | What | Owner | Must be ready by |
| --- | --- | --- | --- |
| Clinical | Name the clinical owner (D6); approve taxonomy; confirm 5 engines; levels, starting parameters, banned terms; review every MVP activity | User + center | Taxonomy: G1 (or G1-clinical, `docs/14-mvp-scope.md` 7.1); engines and content: G3 |
| Content | Picture bank via asset requests (D25); environmental sounds with licences; recorded Egyptian Arabic voice (D18); English decision | User (images, voice talent) + Claude Code (prompts, JSON) | G3 (activities for the G4 test), pilot (all MVP content) |
| Legal | Legal check (D7): hosting region, consent text, licences, retention; then D30 store category | User + legal adviser | Pilot entry; earlier is better because it can change hosting (D14 region) |
| Release | Bundle ID (D21), store/test accounts, signing keys kept out of the repo | User | First test-distribution upload (BK-081) |
| GitHub/CI | Upload each batch so CI and goldens run on GitHub | User | Every batch (G0 needs it already) |

[Suggestion] Start the content track at the start of Phase 2 (project plan, Risks: "Start content production in Phase 2"), because recording and review are slow and do not depend on the code.

---

## 7. Critical path

**Code critical path [Suggestion]:**
G1 → BK-035 → BK-036 → BK-040 → BK-045 → BK-047 → BK-048 → **G2** → BK-052 → BK-054 → BK-055 → BK-060 → **G3** → BK-068 → BK-070 → BK-063 → BK-065 → BK-071 → BK-072 → BK-074 → BK-077 → **G4** → BK-080 → BK-081 → BK-082.

BK-050 (sync) joins before BK-063 and BK-070; BK-057/BK-059 (other families) join before G3.

**Overall critical path (likely) [Suggestion]:** not the code but the external tracks:
1. **D6 → engine confirmation + MVP content approval (BK-061) → G3.** Without a clinical owner, G3 cannot be passed honestly.
2. **Recorded Egyptian Arabic voice (D18)** for released content → G3/G4 demo with real activities.
3. **D7 legal check → BK-079, BK-080, BK-081 → pilot.** Without it, no real child data and no pilot.

---

## 8. Proposed batch grouping after G1 [Suggestion]

Each batch 3–8 items, delivered with the usual report, zips and screenshots. Numbers assume Batch 05 closes G1; BK-034 (G0) may need its own small batch first.

**Option A – phases in PLAN.md order (recommended):**

| Batch | Phase | Items | Ends with |
| --- | --- | --- | --- |
| 06 | P2 | BK-035, BK-036, BK-037, BK-038, BK-039 | M2.1 |
| 07 | P2 | BK-040, BK-041, BK-042, BK-043, BK-044 | M2.2 |
| 08 | P2 | BK-045, BK-046, BK-047, BK-048, BK-050 | M2.3 → **G2** |
| 09 | P3 | BK-052, BK-053, BK-054 | M3.1 |
| 10 | P3 | BK-055, BK-056, BK-057, BK-058, BK-059 | M3.2 |
| 11 | P3 | BK-060, BK-061 | M3.3 → **G3** |
| 12 | P4 | BK-068, BK-069, BK-070, BK-062 | M4.1 |
| 13 | P4 | BK-063, BK-064, BK-065, BK-066, BK-078 | M4.2 |
| 14 | P4 | BK-071, BK-072, BK-073, BK-074, BK-051 | M4.3 |
| 15 | P4 | BK-075, BK-076, BK-077, BK-049, BK-067 | M4.4 |
| 16 | P4 | BK-079, BK-080 | M4.5 → **G4** |
| 17 | P5 | BK-081, BK-082 | Pilot |

**Option B – engine framework early:** swap Batch 09 before Batch 07 (only BK-035 is needed). Pro: the core principle (engines) is proven earlier, and the specialists see real engines sooner, which can help get D6 moving. Con: G2 comes later; two areas are open at the same time for one person.

Batches with up to 5 visual items produce many screenshots (ar/en × 5 devices × orientations); a batch can be split if approval rounds become long.

---

## 9. Open decisions that block phases

| Decision | Blocks | How work proceeds meanwhile |
| --- | --- | --- |
| **D39** Libraries (Riverpod, go_router, drift + SQLCipher) | Start of Phase 2 code (BK-035, BK-037, BK-050) | [Assumption – pending D39] option A; changing later means rework in all app code |
| **D40** Shared-tablet upload | BK-036 RLS, BK-043, BK-050 | [Assumption – pending D40] option A |
| **D41** Purpose for admin clinical reads | BK-036, BK-048 | [Assumption – pending D41] option A |
| **D42** PIN hash storage | BK-036, BK-043 | [Assumption – pending D42] option A |
| **D6** Clinical owner | G1 clinical part (taxonomy approval); Phase 3: engine confirmation, BK-061 content approval → **G3**; Phase 4: banned terms (BK-049), real criteria in demos; Phase 5: pilot review | Families can be built; content stays `draft`; G3 not signed |
| **D7** Hosting and data protection | Real child data at any time; BK-079, BK-080, BK-081 → **pilot**; may change the Supabase region/hosting (D14) | Fictional data only; dev/staging projects; placeholder texts |
| **D21** Bundle ID | First store or test-distribution upload (BK-081) | [Assumption – pending D21] in flavors |
| **D30** Store category | Pilot distribution (BK-081), later store release; notifications/links rules (BK-087) | Build to Kids/Families rules; private/unlisted pilot |
| **D31** Crash reporting | Pilot builds (BK-080) | Option A in dev builds |
| **D29** Gap engines | BK-086 (decided: after the pilot, with clinical-owner approval → also needs D6) | Later |
| **D20** Center operations | Any reception/appointment/finance work (decided: after the pilot) | Not planned in the MVP |
| BK-030 Communication module | Messaging (scope to define with the user) | Later |

---

## 10. Risks

| Risk | Impact | Mitigation [Suggestion] |
| --- | --- | --- |
| Clinical owner not named (D6) | G1 clinical part and G3 cannot be signed; clinically weak content | G1 split proposal; ask for one owner with a fixed review slot (brief.md, Risks); prepare short review packets (BK-027) |
| Content bottleneck: pictures, Egyptian Arabic voice, English | Engines ready but empty | Content track from Phase 2; one shared picture bank; generic audio; Arabic first; decide English early |
| Legal check late or forcing a hosting change (D7) | Pilot delayed; migration of the backend region | Ask early; keep infrastructure as code (migrations, seed) so a new project/region is reproducible |
| One person (D5): availability, illness, context loss | Everything slows down | Small batches, one commit per item, full-repo zip per batch, CLAUDE.md + ADRs as memory |
| Many visual approval rounds (36 visual MVP stories) | Long waits between batches | Group screens per batch; approve design patterns early (BK-039, BK-054) so later screens reuse them |
| Scope creep (PRD, new ideas, 25 engines) | MVP never ships | Freeze at G1 with change control (`docs/14-mvp-scope.md` section 9) |
| RTL bugs in drag/sequence engines | Confusing for children | Direction helper, goldens in both locales (BK-054, BK-059) |
| Offline sync complexity (conflicts, lost events) | Home data missing; loss of trust | Append-only idempotent events, integration tests (BK-050), sync status visible (BK-051) |
| Supabase features assumed but not verified (MFA, backups, encryption at rest, regions) [Unverified] | Rework or extra cost | Verify in BK-036 / BK-080 against provider docs for the chosen plan |
| CI only runs after manual upload to GitHub | Late discovery of failing goldens | Run `melos` checks locally when the SDK is available; upload every batch |
| AI-generated code drifting from architecture | Hard to maintain | CLAUDE.md rules, ADRs, CI guard checks (BK-038) |
| Store rules for children's apps [Unverified details] | Rejection or late changes | Build to Kids/Families rules from the start; private pilot distribution (D30) |

---

## 11. Relative effort summary (MVP)

| Phase | Stories | S | M | L | Visual |
| --- | --- | --- | --- | --- | --- |
| P2 Foundations | 15 | 1 | 12 | 2 | 10 |
| P3 Game engines | 10 | 2 | 4 | 4 | 7 |
| P4 MVP | 21 | 3 | 13 | 5 | 19 |
| P5 Pilot (MVP part) | 2 | 0 | 2 | 0 | 0 |
| **Total MVP** | **48** | **6** | **31** | **11** | **36** |
| Later (E14) | 12 | 2 | 5 | 5 | 11 |

P4 is the largest phase; the content track (not counted here) is likely the largest external effort.

---

## 12. Open questions

1. Option A (phases in order) or option B (engine framework early) for the batches after G1?
2. Should BK-034 (G0) close before Phase 2 starts, or run alongside Batch 06?
3. Who owns the content and legal tracks in practice (names are not needed in the repo, only that someone is responsible)?
4. Does the user want milestone reviews (M2.1, M3.1, …) as extra checkpoints, or only the gates?

## 13. Assumptions

- [Assumption – pending D39, D40, D41, D42] Recommended options, so Phase 2 can start.
- [Assumption – pending D6] Five engines as proposed; content stays draft until a clinical owner reviews it.
- [Assumption – pending D7] Fictional data until the legal check; pilot waits for it.
- Sizes are Claude's estimates relative to each other, based on the architecture and catalog sizes (catalog 4.1, 5.1); they are not commitments.
