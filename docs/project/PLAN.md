# Plan

**Updated:** 2026-12-19, after a status review against the original plan. User: "Vorrei chiudere l'applicativo, non solo le MVP, a breve, quindi vai un po' spedito".
**Current state:** Phase 2 (Foundations) open; Phase 3 (Game engines) about half done; Phase 4 started on the child side only.
**Goal now:** the complete application (P4 MVP plus the P5 features that are code), not only the MVP. The pilot (BK-082) comes last and needs D6 and D7.
**How we work (since 2026-12-19):** pull requests to `main` from `binaa/<topic>` branches, one git worktree per parallel session or agent, CI on GitHub is the reference (goldens on Linux). Images and spoken Egyptian Arabic text with Codex CLI (D73, L42); everything else by Claude. Claude merges each PR when CI is green; visual approval only at the user's final test (2026-12-19).

## Phases and gates
Source: roadmap in `docs/brief.md` and `docs/15-roadmap.md`.

| Phase | Goal | Gate | Status 2026-12-19 |
| --- | --- | --- | --- |
| P0 – Repo and tooling | Monorepo, CLAUDE.md, Melos, labels, CI | G0: CI green on a starter app in both languages | Done in practice: CI green on GitHub (PR #3–#6). G0 was tied to BK-095, now superseded; to be confirmed by the user |
| P1 – Discovery docs | The 20 deliverables of the center brief | G1: specialist approves the taxonomy; MVP scope frozen | Docs done. G1-scope approved (D47); G1-clinical waits for D6 |
| P2 – Foundations | Design system, RTL/LTR, ARB, core models, backend and auth with 4 roles, consent, offline cache and sync | G2: login and child profile work end to end in both languages | About 40%: BK-035–038 and BK-114 done; BK-050 outbox on the device only; **BK-040–048 not started** |
| P3 – Game engines | Engine contract and runner, 5 MVP engines, JSON content, Egyptian Arabic audio | G3: new exercises from JSON only | About 90% (2026-12-21): all engine families (BK-055 – BK-059, BK-083, BK-084, BK-085; gap drafts BK-086); validator with manifest, TTS, budget and version checks (BK-053, BK-115); publish pipeline and the G3 test (BK-060, PR #20): a new exercise from JSON only is validated, published and played. Missing BK-061 (audio, review), voices BK-119, BK-120 (taxonomy in the database, Storage upload, D7) |
| P4 – MVP | Binaa app (Skill Building + parent area), specialist dashboard | G4: specialist assigns, child plays, parent sees results per skill | About 10%: child screens only (BK-063, BK-064, BK-065 in part) |
| P5 – Pilot and growth | Pilot; remaining engines, reports, AI, multi-center | – | Not started, except BK-083 |

## Plan to the complete application

Each track is one branch and one PR; tracks of a wave run in parallel when their paths do not overlap. A wave closes when its PRs are merged and CI is green. Visual items stay `Awaiting visual approval` until the user approves them; that does not hold up the next wave.

### Wave A – Foundations and closing P3 (started 2026-12-19)
| Track | Backlog | Notes |
| --- | --- | --- |
| A1 App identity | BK-040 sign-in by invitation and profile picker, BK-041 consent, BK-042 adult gate, BK-043 specialist PIN, BK-044 settings and sign-out purge | Supabase auth (D1) on the existing schema; development project only **[Assumption – pending D7]** |
| A2 Dashboard | BK-045 shell and staff sign-in, BK-046 users and invitations, BK-047 children, guardians, assignments, BK-048 children list and profile | New `apps/dashboard` in Flutter Web (D2). With A1 it closes **G2** |
| A3 Sync | BK-050 remote side (outbox → `ingest_events`), BK-051 sync status | Server only in development until D7 |
| A4 Content and engines (other session) | BK-083 follow-ups, BK-061 content, then BK-056 sound–picture, BK-060 publish and G3 test, BK-115 | Voices and spoken Egyptian Arabic text with Codex and TTS (D64, D73). With A4 done, **G3** |

### Wave B – MVP (P4) → Gate G4
| Track | Backlog |
| --- | --- |
| B1 Specialist | BK-068 plan and goals, BK-069 library, BK-070 assign, BK-073 specialist home, BK-074 release to parents, BK-049 assessments, BK-062 content review |
| B2 Child | BK-063 today's activities, BK-065 player and completion, BK-066 comfort settings, BK-067 achievements and avatar, BK-078 center session overlay |
| B3 Parent | BK-075 parent home, BK-076 home activities, BK-077 progress and recommendations |
| B4 Results and hardening | BK-071 aggregation, BK-072 progress view, BK-079 privacy texts, BK-080 security review, backups, error reporting (D31) |

### Wave C – Complete application (P5 features that are code)
| Track | Backlog |
| --- | --- |
| C1 Engines | BK-084 remaining presets on Choice, Pairing and Slots; BK-085 Recall, Scene, Story and Path families (Flame where needed, D3); BK-086 gap engines (needs D6); BK-094 motor access |
| C2 Reports and data | BK-088 reports and audit viewer, BK-091 retention and export, BK-087 notifications |
| C3 Specialist tools | BK-089 recommendations and AI support, BK-092 activity builder, BK-090 off-screen tasks |
| C4 Platform | BK-093 multi-center and subscriptions, BK-030 parent communication module |
| C5 Release | BK-112 rename to `binaa` (done 2026-12-22), BK-081 pilot builds, store setup (D30), BK-097 missing tokens |

### Last – Pilot
BK-082, pilot at Binaa Center. Needs D6, D7, real accounts and the privacy texts checked.

## Decisions that block (only the user decides)
| Decision | Blocks | Meanwhile |
| --- | --- | --- |
| D6 Clinical owner | G1-clinical, engine confirmation, content approval (BK-061), BK-086 | Build on [Assumption – pending D6]; content stays draft |
| D7 Hosting and data protection | Production backend, real data, final consent texts, pilot | Development Supabase project or local only |
| D21 App bundle identifier | BK-112, store builds | Decided 2026-12-22: `com.binaacenter.mobile` |
| D30 Store category | Store listing | – |
| D31 Crash reporting tool | Error reporting in BK-080 | PII-free local logging (BK-037) |

## Open items from the review (2026-12-19)
- 16 items wait for visual approval (BK-015, 016, 039, 054, 055, 057, 058, 059, 064, 083, 099, 101, 103, 110, 111, 113): one approval session on the phone.
- BK-032, BK-034, BK-095 closed as superseded (the redesign BK-099 replaced them).
- MVP question 3 (`docs/14-mvp-scope.md` section 11): with the complete application as the goal, both the emotions engine (BK-083, done) and sound–picture (BK-056) are built; no swap needed.
- Memory and emotions games have no instruction voice yet (track A4).

## Batch history (P0–P2, local batches)
| Batch | Backlog | Status |
| --- | --- | --- |
| 01 | BK-001 – BK-008 | Delivered |
| 02 | BK-009 – BK-013, BK-029 | Delivered |
| 03 | BK-014 – BK-018, BK-031, BK-032 | Delivered |
| 04 | BK-019 – BK-021, then BK-033 | Delivered |
| 05 | BK-022 – BK-028 → G1, plus BK-034 | Delivered – G1 scope part approved (D47) |
| 06 | BK-095 | Delivered – superseded by BK-099 |
| 07 | BK-035 – BK-039, BK-096 (Phase 2, M2.1) | Delivered – M2.1 reached |

After batch 07 the work went by blocks and pull requests: see `TIMELINE.md` and `CHANGELOG.md`.

## Docs map (center brief section 15 → file)

| # | Deliverable | File | Backlog |
| --- | --- | --- | --- |
| 1 | Product vision and scope | docs/00-vision-scope.md | BK-009 |
| 2 | Market and competitor analysis | docs/01-market-analysis.md | BK-010 |
| 3 | Developmental curriculum structure | docs/02-curriculum.md | BK-011 |
| 4 | Complete skill taxonomy | docs/03-skill-taxonomy.md | BK-012 |
| 5 | Activity and game engine catalog | docs/04-game-engine-catalog.md | BK-013 |
| 6 | User personas | docs/05-personas.md | BK-014 |
| 7 | User journeys | docs/06-user-journeys.md | BK-015 |
| 8 | Application sitemap | docs/07-sitemap.md | BK-016 |
| 9 | Functional requirements | docs/08-functional-requirements.md | BK-017 |
| 10 | Non-functional requirements | docs/09-non-functional-requirements.md | BK-018 |
| 11 | UX/UI design system | docs/10-design-system.md | BK-019 |
| 12 | Database model | docs/11-database-model.md | BK-020 |
| 13 | Technical architecture | docs/12-architecture.md | BK-021 |
| 14 | Epics and user stories | docs/13-epics-user-stories.md + BACKLOG.md | BK-022 |
| 15 | MVP scope | docs/14-mvp-scope.md | BK-023 |
| 16 | Development roadmap | docs/15-roadmap.md | BK-024 |
| 17 | Testing and validation strategy | docs/16-testing-strategy.md | BK-025 |
| 18 | Educational content production strategy | docs/17-content-production.md | BK-026 |
| 19 | Specialist review workflow | docs/18-specialist-review.md | BK-027 |
| 20 | Scalability and commercialization strategy | docs/19-scalability-commercialization.md | BK-028 |

What the app still lacks: `docs/23-critica-app.md` (critique of 2026-12-22, backlog BK-129 – BK-136).

## Inputs
- ChatGPT PRD v0.1 (`docs/source/Binaa_Unified_Platform_PRD_v0.1.md`): input only; reviewed in BK-031; scope depends on D20.
