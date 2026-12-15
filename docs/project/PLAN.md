# Plan

**Current phase:** Phase 2 – Foundations, with the Phase 3 engine framework started (Batch 08). G1 scope part approved (D47); G0 closes when CI is green on GitHub. Screen work paused until the new references arrive (BK-099).
**Next:** Batch 10 after the user's OK – [Suggestion] BK-111 tablet targets (after D61), BK-057 Pairing family, BK-059 Slots family, BK-113 prompt audio; depends on D61, D63–D68.

## Phases and gates
Source: roadmap in `docs/brief.md`. Durations depend on D1 and D5.

| Phase | Goal | Gate |
| --- | --- | --- |
| P0 – Repo and tooling | Monorepo, CLAUDE.md, Melos, labels, milestones, issue templates, CI | G0: CI green on a starter Flutter app in both languages |
| P1 – Discovery docs | The 20 deliverables of the center brief (section 15) | G1: specialist approves the skill taxonomy; MVP scope frozen |
| P2 – Foundations | Design system, RTL/LTR widgets, ARB files, core models, backend and auth with 4 roles, parental consent, offline cache and sync | G2: login and child profile work end to end in both languages |
| P3 – Game engines | Engine contract and runner, 5 MVP engines, JSON content for one skill per domain, Egyptian Arabic audio | G3: new exercises created from JSON only, with no code change |
| P4 – MVP | Benaa app (Skill Building + parent area, D10), specialist dashboard | G4: specialist assigns, child plays, parent sees results per skill |
| P5 – Pilot and growth | Pilot at Benaa Center; then remaining engines, printable reports, AI, multi-center | – |

**Note:** G0 needs a starter Flutter app: BK-029, delivered in Batch 02.

## Batch plan (P0 and P1)

| Batch | Backlog | Status |
| --- | --- | --- |
| 01 | BK-001 – BK-008 | Delivered |
| 02 | BK-009 – BK-013, BK-029 | Delivered |
| 03 | BK-014 – BK-018, BK-031, BK-032 | Delivered |
| 04 | BK-019 – BK-021, then BK-033 | Delivered – awaiting approval |
| 05 | BK-022 – BK-028 → G1, plus BK-034 | Delivered – G1 scope part approved (D47) |
| 06 | BK-095 | Delivered – awaiting visual approval |
| 07 | BK-035 – BK-039, BK-096 (Phase 2, M2.1) | Delivered – M2.1 reached; visuals awaiting approval |
| Reviews | BK-097 – BK-108 (phone tests, splash, welcome, picker) | Delivered 2026-12-06 – 2026-12-08 |
| 08 | BK-050, BK-052, BK-053 (offline data, engine framework, content validator) | Delivered |
| 09 | BK-054, BK-055, BK-109, BK-110 (play components, first engine, version check, app wiring) | Delivered – BK-054, BK-055 awaiting visual approval |

Batches after G1 are planned here once D1–D5 are decided.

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

## Inputs
- ChatGPT PRD v0.1 (`docs/source/Benaa_Unified_Platform_PRD_v0.1.md`): input only; reviewed in BK-031; scope depends on D20.
