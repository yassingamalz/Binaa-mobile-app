# Backlog

GitHub-ready issues. IDs are never reused. Status values: To do | In progress | Awaiting visual approval | Done | Blocked.

## Batch 01 – Phase 0

### BK-001 – Repository structure
- Phase: P0 · Batch: 01 · Status: Done
- Visual: no
- Labels: phase:0, type:docs
- Story: As the orchestrator, I want repository folders per plan, adapted to D10, each with a README, so that the repository is ready for the next batches.
- Acceptance criteria:
  - [x] apps/binaa_app, apps/dashboard, packages/*, backend, content, design, assets, docs/decisions exist with READMEs
- Depends on: D10

### BK-002 – Tracking files
- Phase: P0 · Batch: 01 · Status: Done
- Visual: no
- Labels: phase:0, type:docs
- Story: As the orchestrator, I want pLAN, TIMELINE, BACKLOG, DECISIONS, CHANGELOG, ASSET_REQUESTS in docs/project/, so that the repository is ready for the next batches.
- Acceptance criteria:
  - [x] All six files exist; D1–D13 recorded; user answers word for word
- Depends on: D9, D10, D11, D12, D13

### BK-003 – ADR template
- Phase: P0 · Batch: 01 · Status: Done
- Visual: no
- Labels: phase:0, type:docs
- Story: As the orchestrator, I want docs/decisions/0000-template.md, so that the repository is ready for the next batches.
- Acceptance criteria:
  - [x] Template links to DECISIONS.md and the backlog
- Depends on: –

### BK-004 – GitHub issue templates
- Phase: P0 · Batch: 01 · Status: Done
- Visual: no
- Labels: phase:0, type:docs
- Story: As the orchestrator, I want feature, Engine, Content batch, Bug issue forms, config.yml, PR template, so that the repository is ready for the next batches.
- Acceptance criteria:
  - [x] Templates valid YAML; PR checklist covers tests, docs, l10n, tokens, RTL/LTR, screenshots
- Depends on: –

### BK-005 – Labels and milestones
- Phase: P0 · Batch: 01 · Status: Done
- Visual: no
- Labels: phase:0, type:docs
- Story: As the orchestrator, I want .github/labels.yml, manual label sync workflow, .github/MILESTONES.md, so that the repository is ready for the next batches.
- Acceptance criteria:
  - [x] Labels from the project plan; milestones M0–M5 with gates
- Depends on: –

### BK-006 – CI workflow
- Phase: P0 · Batch: 01 · Status: Done
- Visual: no
- Labels: phase:0, type:docs
- Story: As the orchestrator, I want .github/workflows/ci.yml: format, analyze, test (incl. goldens) via Melos; skipped while no Dart packages exist, so that the repository is ready for the next batches.
- Acceptance criteria:
  - [x] Valid YAML; not run (no GitHub access, no packages)
- Depends on: BK-007

### BK-007 – Melos configuration
- Phase: P0 · Batch: 01 · Status: Done
- Visual: no
- Labels: phase:0, type:docs
- Story: As the orchestrator, I want root pubspec.yaml (pub workspace, Melos scripts) and analysis_options.yaml, so that the repository is ready for the next batches.
- Acceptance criteria:
  - [x] Valid YAML; scripts format:check, analyze, test, goldens:update
- Depends on: –

### BK-008 – Align CLAUDE.md with D10 and D13
- Phase: P0 · Batch: 01 · Status: Done
- Visual: no
- Labels: phase:0, type:docs
- Story: As the orchestrator, I want folder name benaa/, single modular app, decisions D1–D13, so that the repository is ready for the next batches.
- Acceptance criteria:
  - [x] CLAUDE.md references benaa/ and D1–D13
- Depends on: D10, D13

## Phase 1 – Discovery docs (Batches 02–05)

### BK-009 – Product vision and scope
- Phase: P1 · Batch: 02 · Status: Done
- Visual: no
- Labels: phase:1, type:docs
- Story: As the center director, I want a clear vision and scope, so that everyone builds the same product.
- Acceptance criteria:
  - [x] `docs/00-vision-scope.md` written in Markdown
  - [x] Vision, goals, non-goals, users, in/out of scope; reflects D9/D10; no Facebook analysis (D12)
  - [x] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
  - [x] States the core principle from USER_INPUT.md (2026-12-06): reusable engines (~25) → thousands of exercises by skill, level and individual plan; center monitors home play
- Depends on: D9, D10, D12

### BK-010 – Market and competitor analysis
- Phase: P1 · Batch: 02 · Status: Done
- Visual: no
- Labels: phase:1, type:docs
- Story: As the product owner, I want to know comparable products, so that Benaa offers something distinct.
- Acceptance criteria:
  - [x] `docs/01-market-analysis.md` written in Markdown
  - [x] Every claim has a source link or is marked [Unverified]; Arabic-language market covered
  - [x] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: –

### BK-011 – Developmental curriculum structure
- Phase: P1 · Batch: 02 · Status: Done (draft – specialist approval at Gate G1)
- Visual: no
- Labels: phase:1, type:docs, needs-specialist-review
- Story: As a specialist, I want a curriculum structure by domain and level, so that activities follow a progression.
- Acceptance criteria:
  - [x] `docs/02-curriculum.md` written in Markdown
  - [x] 9 domains from the brief; levels by functional/developmental level, not age only
  - [x] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: D4, D6, D11

### BK-012 – Complete skill taxonomy
- Phase: P1 · Batch: 02 · Status: Done (draft – specialist approval at Gate G1)
- Visual: no
- Labels: phase:1, type:docs, needs-specialist-review
- Story: As a specialist, I want a complete skill taxonomy with IDs, so that progress is tracked per skill.
- Acceptance criteria:
  - [x] `docs/03-skill-taxonomy.md` written in Markdown
  - [x] All skills of brief section 4 with stable IDs; open points for the clinical owner; label needs-specialist-review
  - [x] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: D6

### BK-013 – Activity and game engine catalog
- Phase: P1 · Batch: 02 · Status: Done (draft – specialist approval at Gate G1)
- Visual: no
- Labels: phase:1, type:docs, needs-specialist-review
- Story: As a content author, I want a catalog of the 25 engines with their configuration, so that new exercises need no code.
- Acceptance criteria:
  - [x] `docs/04-game-engine-catalog.md` written in Markdown
  - [x] 25 engines from brief section 5; skills mapped; config parameters (brief section 6); RTL behaviour
  - [x] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
  - [x] Engine contract makes exercises pure data (skill, level, individual plan) – USER_INPUT.md 2026-12-06
- Depends on: BK-012, D3

### BK-014 – User personas
- Phase: P1 · Batch: 03 · Status: Done
- Visual: no
- Labels: phase:1, type:docs
- Story: As the team, I want personas, so that design decisions focus on real needs.
- Acceptance criteria:
  - [x] `docs/05-personas.md` written in Markdown
  - [x] Child (several profiles), parent, specialist, admin; fictional data only
  - [x] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: BK-009

### BK-015 – User journeys
- Phase: P1 · Batch: 03 · Status: Awaiting visual approval
- Visual: yes
- Labels: phase:1, type:docs
- Story: As the team, I want user journeys, so that the main flows are clear before design.
- Acceptance criteria:
  - [x] `docs/06-user-journeys.md` written in Markdown
  - [x] Includes the brief section 8 workflow; center and home use
  - [x] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: BK-014

### BK-016 – Application sitemap
- Phase: P1 · Batch: 03 · Status: Awaiting visual approval
- Visual: yes
- Labels: phase:1, type:docs
- Story: As the team, I want a sitemap of the Benaa app and dashboard, so that navigation is defined.
- Acceptance criteria:
  - [x] `docs/07-sitemap.md` written in Markdown
  - [x] Single modular app (D10) with Skill Building module and roles; dashboard; diagram
  - [x] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: D10, D11

### BK-017 – Functional requirements
- Phase: P1 · Batch: 03 · Status: Done
- Visual: no
- Labels: phase:1, type:docs
- Story: As the team, I want numbered functional requirements, so that features are testable.
- Acceptance criteria:
  - [x] `docs/08-functional-requirements.md` written in Markdown
  - [x] Requirements with IDs, traced to brief sections
  - [x] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
  - [x] Requirements for the center to view and manage statistics of activities played at home and plan progress – USER_INPUT.md 2026-12-06
- Depends on: BK-016

### BK-018 – Non-functional requirements
- Phase: P1 · Batch: 03 · Status: Done
- Visual: no
- Labels: phase:1, type:docs
- Story: As the team, I want non-functional requirements, so that quality, privacy and accessibility are measurable.
- Acceptance criteria:
  - [x] `docs/09-non-functional-requirements.md` written in Markdown
  - [x] Accessibility, RTL, performance, offline, privacy (brief section 13), devices
  - [x] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: D4, D7, D11

### BK-019 – UX/UI design system
- Phase: P1 · Batch: 04 · Status: Done – approved by the user 2026-12-06 ("Approvato")
- Visual: yes
- Labels: phase:1, type:docs
- Story: As a designer, I want a design system from the logo palette, so that the app looks consistent.
- Acceptance criteria:
  - [ ] `docs/10-design-system.md` written in Markdown
  - [ ] Tokens, typography ar/en, components, low-stimulation and high-contrast modes; design/asset-style.md drafted
  - [ ] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: AR-001

### BK-020 – Database model
- Phase: P1 · Batch: 04 · Status: Done
- Visual: no
- Labels: phase:1, type:docs
- Story: As a developer, I want a data model, so that per-skill progress and plans are stored correctly.
- Acceptance criteria:
  - [ ] `docs/11-database-model.md` written in Markdown
  - [ ] Entities, relations, multi-tenant readiness, data minimisation
  - [ ] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
  - [ ] Every result records its source (game data, specialist observation, parent report) – from BK-012 open question 7
- Depends on: D1, D7

### BK-021 – Technical architecture
- Phase: P1 · Batch: 04 · Status: Done
- Visual: no
- Labels: phase:1, type:docs
- Story: As a developer, I want a technical architecture, so that the code stays modular.
- Acceptance criteria:
  - [ ] `docs/12-architecture.md` written in Markdown
  - [ ] Alternatives evaluated (brief section 14); assumptions marked pending D1–D4
  - [ ] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
  - [ ] Game engine framework is the central architectural component; results from home devices reach the dashboard (sync per D4) – USER_INPUT.md 2026-12-06
- Depends on: D1, D2, D3, D4

### BK-022 – Epics and user stories
- Phase: P1 · Batch: 05 · Status: Done – Gate G1 scope part approved 2026-12-06 (D47)
- Visual: no
- Labels: phase:1, type:docs
- Story: As the product owner, I want epics and stories in BACKLOG.md, so that development can be planned.
- Acceptance criteria:
  - [ ] `docs/13-epics-user-stories.md` written in Markdown
  - [ ] Epics documented; stories added to BACKLOG.md with new BK IDs
  - [ ] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: BK-017

### BK-023 – MVP scope
- Phase: P1 · Batch: 05 · Status: Done – Gate G1 scope part approved 2026-12-06 (D47)
- Visual: no
- Labels: phase:1, type:docs
- Story: As the product owner, I want a frozen MVP scope, so that the MVP ships.
- Acceptance criteria:
  - [ ] `docs/14-mvp-scope.md` written in Markdown
  - [ ] In/out list; 5 MVP engines to be confirmed by specialists; Gate G1
  - [ ] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
  - [ ] MVP includes the loop: specialist assigns → child plays on phone/tablet at home → center sees statistics per skill and plan – USER_INPUT.md 2026-12-06
- Depends on: BK-022, D6

### BK-024 – Development roadmap
- Phase: P1 · Batch: 05 · Status: Done – Gate G1 scope part approved 2026-12-06 (D47)
- Visual: no
- Labels: phase:1, type:docs
- Story: As the product owner, I want a roadmap, so that I can plan resources.
- Acceptance criteria:
  - [ ] `docs/15-roadmap.md` written in Markdown
  - [ ] Phases after G1; durations only once D1 and D5 are decided
  - [ ] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: D1, D5

### BK-025 – Testing and validation strategy
- Phase: P1 · Batch: 05 · Status: Done – Gate G1 scope part approved 2026-12-06 (D47)
- Visual: no
- Labels: phase:1, type:docs
- Story: As the team, I want a testing strategy, so that quality is verified in both languages and devices.
- Acceptance criteria:
  - [ ] `docs/16-testing-strategy.md` written in Markdown
  - [ ] Unit, widget, golden (ar/en, device matrix), usability with children; no diagnostic claims
  - [ ] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: –

### BK-026 – Educational content production strategy
- Phase: P1 · Batch: 05 · Status: Done – Gate G1 scope part approved 2026-12-06 (D47)
- Visual: no
- Labels: phase:1, type:docs
- Story: As the content team, I want a production strategy, so that engines are not empty.
- Acceptance criteria:
  - [ ] `docs/17-content-production.md` written in Markdown
  - [ ] Images, Egyptian Arabic audio, English audio; asset manifests; capacity
  - [ ] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: D5

### BK-027 – Specialist review workflow
- Phase: P1 · Batch: 05 · Status: Done – Gate G1 scope part approved 2026-12-06 (D47)
- Visual: no
- Labels: phase:1, type:docs, needs-specialist-review
- Story: As a specialist, I want a review workflow, so that every activity (and AI content) is checked before use.
- Acceptance criteria:
  - [ ] `docs/18-specialist-review.md` written in Markdown
  - [ ] States, roles, checklist; AI content review
  - [ ] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: D6

### BK-028 – Scalability and commercialization strategy
- Phase: P1 · Batch: 05 · Status: Done – Gate G1 scope part approved 2026-12-06 (D47)
- Visual: no
- Labels: phase:1, type:docs
- Story: As the center director, I want a scalability plan, so that other centers can use Benaa later.
- Acceptance criteria:
  - [ ] `docs/19-scalability-commercialization.md` written in Markdown
  - [ ] Multi-center, multi-tenant, subscriptions (future); claims sourced or [Unverified]
  - [ ] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: BK-021

## Proposed, not yet scheduled

### BK-029 – Starter Flutter app for Gate G0
- Phase: P0 · Batch: 02 · Status: Done – technical scope (CI, l10n, goldens); its home screen was replaced by BK-032 (visual not approved 2026-12-06)
- Visual: yes
- Labels: phase:0, type:feature, area:child, lang:ar, lang:en
- Story: As the team, I want a minimal Benaa app with Arabic and English and one golden test, so that CI can go green and Gate G0 can close.
- Acceptance criteria:
  - [x] apps/binaa_app runs with Arabic (RTL) default and English (LTR)
  - [x] One golden test per language on phone and tablet
  - [x] `melos run analyze` and `melos run test` pass in CI
- Depends on: BK-006, BK-007; scheduled in Batch 02 by the user on 2026-12-06 ("Subito, nella Batch 02")

### BK-030 – Communication module (parents)
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – D81 (2026-12-22, "Tutto il modulo"); files on a real server and a real phone not verified
- Visual: yes
- Labels: type:feature, area:parent, lang:ar, lang:en
- Story: As the center, I want to communicate different things to parents in the Benaa app, so that one app serves the center and families.
- Acceptance criteria:
  - [x] Scope defined with the user (2026-12-22): center announcements, parent–specialist messages, appointments, documents and forms
  - [ ] Module built
- Depends on: D10, BK-023

### BK-031 – Critical review of the ChatGPT PRD
- Phase: P1 · Batch: 03 · Status: Done
- Visual: no
- Labels: phase:1, type:docs
- Story: As the product owner, I want the PRD proposal reviewed against our decisions and docs, so that I keep the good ideas and avoid scope I cannot deliver.
- Acceptance criteria:
  - [x] `docs/20-prd-review.md`: what to adopt, adapt, defer, drop; conflicts with D1, D5, D9–D19 and Batch 02 docs
  - [x] Screen inventory consolidated as input for BK-016 (sitemap)
  - [x] Own proposals marked [Suggestion]
- Depends on: D20

### BK-032 – Welcome, child home and skills world from the user's references
- Phase: P0 · Batch: 03 · Status: Superseded (2026-12-19) – changes went to BK-033, then the redesign BK-099
- Visual: yes
- Labels: phase:0, type:feature, area:child, area:design, lang:ar, lang:en
- Story: As the product owner, I want the home screen to follow my visual reference, so that the app looks the way the center wants.
- Origin: BK-029 screenshots not approved on 2026-12-06; user: "Ti passo io il reference da chatgpt"
- Acceptance criteria:
  - [x] Reference stored in `design/references/BK-032/` (read-only)
  - [x] Home rebuilt with design-system tokens and ARB strings, not as an image
  - [x] Golden screenshots (ar/en, 5 devices, orientations per D8) delivered next to the reference, with a list of intentional differences
- Scope (user, 2026-12-06): "Benvenuto + home bambino + mondo abilità (Recommended)" – references BK-032_01, _03, _05; other references later (after BK-016, BK-019)
  - [x] D22 (roles from account), D23 (no streak, no time shown to child, level renamed as journey stage), D8 (child screens landscape), RTL mirroring (nav rail on the start side, progress fills from the start side)
  - [x] Illustrations as labelled placeholders until AR-003 – AR-006 are delivered
- Depends on: BK-029, AR-001, AR-003 – AR-006

### BK-033 – Rework welcome, child home and skills world (BK-032 changes)
- Phase: P0 · Batch: 04 · Status: Done for testing – user 2026-12-06: "Vanno bene ora per testare ma devono essere modificate per avvicinare al ref"; changes in BK-034
- Visual: yes
- Labels: phase:0, type:feature, area:child, area:design, lang:ar, lang:en
- Story: As the product owner, I want the three screens to match my references with the real logo and illustrations, so that I can approve them.
- Origin: BK-032 not approved on 2026-12-06. Reasons selected by the user: "Troppo diverso dal reference", "Logo su riquadro nero", "Mancano le illustrazioni", "Ordine arabo da destra". User chose: "Aspetto le immagini".
- Acceptance criteria:
  - [ ] Closer fidelity to references 01, 03, 05 (spacing, sizes, card shapes, colours)
  - [ ] Layout order as in the references in Arabic (D34): rail on the left, tiles from the left
  - [ ] Transparent logo (AR-001) and illustrations AR-003 – AR-006 integrated and checked against the requests
  - [ ] Tagline «احنا بنبني مع بعض» (D35)
  - [ ] New goldens next to the references, with a list of intentional differences
- Depends on: BK-032, AR-001, AR-003 – AR-006, D34, D35

### BK-034 – Child screens: closer to the references and full RTL (BK-033 changes)
- Phase: P0 · Batch: 05 · Status: Superseded (2026-12-19) – changes went to BK-095, then the redesign BK-099
- Visual: yes
- Labels: phase:0, type:feature, area:child, area:design, lang:ar, lang:en
- Story: As the product owner, I want the three screens closer to my references and fully mirrored in Arabic, so that I can approve them.
- Origin: BK-033 review 2026-12-06 (D46). Areas chosen by the user: "Proporzioni e spazi", "Icone e dettagli", "Bambino più grande", "Colori pastello delle tessere".
- Acceptance criteria:
  - [ ] Full RTL in Arabic (D46): menu on the right, tiles from the right, arrows, page dots and pointing boy mirrored; English is the opposite
  - [ ] Card, text and spacing sizes as in references 01, 03, 05
  - [ ] Menu icons closer to the reference; rays/sparkles around world icons; painted sky in the training card (new asset request if needed)
  - [ ] Bigger boy: head out of the card on child home; reference size on skills world
  - [ ] One pastel per world tile as in reference 03 (new world-tile tokens in the design system)
  - [ ] Western digits (D43); goldens updated with compare images
- Depends on: BK-033, D43, D46

## Stories from BK-022 (merged 2026-12-06; proposed until Gate G1)
Source: docs/13-epics-user-stories.md, docs/14-mvp-scope.md, docs/15-roadmap.md. 60 issues BK-035 – BK-094 (48 MVP, 12 Later). Each is a [Suggestion] until the user approves the MVP scope at Gate G1. Every `Visual: yes` item needs goldens ar/en on the device matrix and the user's approval. Clinical values come from the clinical owner (D6).

## Epic E01 – Foundations

### BK-035 – Core domain models package
- Phase: P2 · Batch: 07 · Status: Done
- Visual: no
- Labels: phase:2, type:feature, area:backend, scope:mvp
- Story: As the developer, I want shared pure-Dart models for child, skill, activity, assignment, plan, result event and role, so that the app, the dashboard, the engines and the content tools use one definition.
- Acceptance criteria:
  - [ ] `packages/core_models` created (no Flutter import, no repo dependency – docs/12-architecture.md 5.2)
  - [ ] Models and JSON (de)serialization for the entities of docs/11-database-model.md used by the clients; skill IDs follow docs/03-skill-taxonomy.md
  - [ ] Result event schema matches docs/04-game-engine-catalog.md 2.5 (eventId, childRef, activityVersion, source, context, device time + offset, appVersion)
  - [ ] Unit tests for serialization round trips and enum values (`source`, `context`)
- Depends on: BK-020, BK-021, D39 [Assumption – pending D39]

### BK-036 – Supabase schema, row-level security and SQL tests
- Phase: P2 · Batch: 07 · Status: Done
- Visual: no
- Labels: phase:2, type:feature, area:backend, scope:mvp
- Story: As the center, I want children's data stored with access enforced on the server, so that each role sees only what it is entitled to.
- Acceptance criteria:
  - [ ] Versioned migrations in `backend/supabase/` for the core tables of docs/11-database-model.md section 11 (tenancy, people, child, links, consent, content, plans, assignments, devices, sessions, events, releases, audit)
  - [ ] RLS enabled on every table with child, plan or result data; policies per docs/11-database-model.md section 12 (NFR-SEC-01 – 04), including D32 (admin reads clinical data, audit-logged) and D33 (guardian edits comfort settings only)
  - [ ] SQL tests per role (guardian, specialist, admin, unlinked user) incl. negative tests; idempotent event ingest on `eventId` (NFR-OFF-04)
  - [ ] Seed data fictional only (NFR-PRIV-11); no real child data in any project [Assumption – pending D7]
  - [ ] Shared-tablet upload, admin purpose and PIN storage follow the recommended options [Assumption – pending D40, D41, D42]
- Depends on: BK-035, BK-020, D14, D7, D40, D41, D42

### BK-037 – App foundations: flavors, routing, state, errors and PII-free logging
- Phase: P2 · Batch: 07 · Status: Done – except error reporting into Supabase in dev builds [Assumption – pending D31]; native Android flavors and iOS schemes added with BK-081 (2026-12-22; iOS not built yet)
- Visual: no
- Labels: phase:2, type:feature, area:child, area:parent, scope:mvp
- Story: As the developer, I want a common app skeleton with flavors, routing, state management and safe logging, so that every module is built the same way and never leaks child data.
- Acceptance criteria:
  - [ ] Flavors dev / staging / prod with separate Supabase projects; bundle ID per flavor [Assumption – pending D21]
  - [ ] Router, state management and DI per docs/12-architecture.md section 6 [Assumption – pending D39]; one feature flag per module so unfinished modules never ship
  - [ ] Error zone and log wrapper: no child names, notes or free text in logs (NFR-PRIV-04); marker-name test proves it
  - [ ] Error reporting into Supabase in dev builds [Assumption – pending D31]
- Depends on: BK-029, D39, D21, D31

### BK-038 – CI guard checks
- Phase: P2 · Batch: 07 · Status: Done
- Visual: no
- Labels: phase:2, type:feature, area:backend, scope:mvp
- Story: As the product owner, I want CI to block common rule breaks automatically, so that a one-person team does not depend on manual review for them.
- Acceptance criteria:
  - [ ] ARB key parity ar/en (NFR-L10N-02); no hex colours outside `design_system` (NFR-MAINT-05)
  - [ ] Package dependency rules of docs/12-architecture.md 5.2; dependency allow-list with no analytics/ads SDKs (NFR-PRIV-05)
  - [ ] Secret scan (NFR-SEC-10) and fictional-data scan (NFR-PRIV-11)
  - [ ] `backend` job runs migrations and RLS tests on a local Supabase [Unverified – Docker on GitHub runners to be confirmed]
- Depends on: BK-006, BK-036

### BK-039 – Design tokens in every screen and standard screen states
- Phase: P2 · Batch: 07 · Status: Visual UI approved 2026-12-06; final approval after a test on the phone
- Visual: yes
- Labels: phase:2, type:feature, area:design, lang:ar, lang:en, scope:mvp
- Story: As a child or adult user, I want every screen to follow the chosen mode (standard, low-stimulation, high contrast) and to show calm loading, empty, error and offline states, so that the app is predictable and accessible.
- Acceptance criteria:
  - [ ] Existing app widgets read `BenaaTokens.of(context)` instead of fixed colours (docs/10-design-system.md section 13)
  - [ ] Reusable state widgets: loading, empty, error with retry, offline ("will sync later", D4), permission denied – adult and child (picture-based, no technical errors) variants (docs/07-sitemap.md section 1)
  - [ ] Golden sheets for the state widgets in the three modes
- Depends on: BK-019, BK-034

## Epic E02 – Identity, access and consent

### BK-040 – Sign-in by invitation and role-based profile picker
- Phase: P2 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #9 (2026-12-19); invitation links `binaa://invite` and acceptance with the dashboard token in PR #22, admin card for people with several roles in the PR from binaa/bk-040-044-050-account (2026-12-22)
- Visual: yes
- Labels: phase:2, type:feature, area:child, area:parent, lang:ar, lang:en, scope:mvp
- Story: As a guardian or specialist invited by the center, I want to sign in and see only my own roles and linked children, so that I reach the right area without choosing a role I do not have.
- Acceptance criteria:
  - [ ] FR-ID-01, FR-ID-02, FR-ID-03, FR-ID-04, FR-ID-05, FR-ID-11 met (A01 splash, A02 welcome, A03 sign in incl. invitation and password recovery, A04 profile picker)
  - [ ] A04 shows only the account's roles and linked children (D22); admin-only account sees "use the web dashboard" and sign out
  - [ ] No sign-up form without an invitation; used or expired invitation is rejected
  - [ ] Widget and integration tests with fictional accounts
- Depends on: BK-036, BK-037, BK-034, D22

### BK-041 – Guardian consent per child
- Phase: P2 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #9 (2026-12-19); consent text placeholder [Assumption – pending D7]
- Visual: yes
- Labels: phase:2, type:feature, area:parent, lang:ar, lang:en, scope:mvp
- Story: As a guardian, I want to give, see and withdraw consent for each of my children, so that the center processes my child's data only with my agreement.
- Acceptance criteria:
  - [ ] FR-ID-09 and NFR-PRIV-01 met: consent recorded per child with text version and date at first guardian sign-in (A05); view and withdraw in A06
  - [ ] A child without consent cannot be opened in child mode on a guardian device and has no synced results
  - [ ] Consent text is a placeholder clearly marked as such until the legal check [Assumption – pending D7]
- Depends on: BK-040, D7

### BK-042 – Adult gate and protected child mode
- Phase: P2 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #9 (2026-12-19)
- Visual: yes
- Labels: phase:2, type:feature, area:child, area:parent, lang:ar, lang:en, scope:mvp
- Story: As a guardian, I want my child to stay inside child mode until an adult passes a gate, so that the child cannot reach settings, the parent area or links out.
- Acceptance criteria:
  - [ ] FR-ID-06, FR-ID-07, FR-CM-17, NFR-SEC-05 met (A07): every exit from child mode, the rail "Settings" item and system back/gestures open the gate or return to C01
  - [ ] Gate works for low-literacy adults (NFR-A11Y-15) and in both languages
  - [ ] Widget tests: failed or cancelled gate returns to C01
- Depends on: BK-040, D11

### BK-043 – Specialist PIN and fast child switching on center tablets
- Phase: P2 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #9 (2026-12-19)
- Visual: yes
- Labels: phase:2, type:feature, area:child, lang:ar, lang:en, scope:mvp
- Story: As a specialist working with several children on one center tablet, I want to unlock with a PIN and switch child quickly, so that sessions start fast and each child's data stays separate.
- Acceptance criteria:
  - [ ] FR-ID-08, FR-CS-01, NFR-SEC-06 met (S01): PIN set per specialist; only assigned children listed
  - [ ] Switching child clears the previous child's state from memory (widget test)
  - [ ] PIN hash storage and queued-event upload follow the recommended options [Assumption – pending D42, D40]
- Depends on: BK-040, BK-036, D11, D40, D42

### BK-044 – Settings, language and sign-out data purge
- Phase: P2 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #9 (2026-12-19); "Send now" in the sign-out dialog in the PR from binaa/bk-040-044-050-account (2026-12-22)
- Visual: yes
- Labels: phase:2, type:feature, area:parent, lang:ar, lang:en, scope:mvp
- Story: As a guardian or specialist, I want to change language and app settings and to sign out safely, so that the app fits me and no child data stays on a device I leave.
- Acceptance criteria:
  - [ ] A06 per docs/07-sitemap.md 2.1: language, sound, animation, low-stimulation, high contrast, profile, help, about, sign out (FR-LC-01)
  - [ ] Sign out removes cached child data from the device (FR-ID-10, NFR-OFF-10); test proves it
  - [ ] Language switch flips RTL/LTR without restart
- Depends on: BK-040, BK-039

## Epic E03 – Dashboard: admin and child records

### BK-045 – Dashboard shell, staff sign-in and account settings
- Phase: P2 · Batch: TBD · Status: Done – approved by the user 2026-12-19 (interactive question, verbatim: "Approvate, ritocchi dopo"); built in PR #10 (2026-12-19); real Supabase backend [Unverified] until D7
- Visual: yes
- Labels: phase:2, type:feature, area:dashboard, lang:ar, lang:en, scope:mvp
- Story: As a specialist or admin, I want to sign in to a bilingual web dashboard with a menu for my roles, so that I can do my work from the center's computers and tablets.
- Acceptance criteria:
  - [ ] `apps/dashboard` (Flutter Web, D2) with sign-in, role-based menu (FR-ID-04), W11 account settings (FR-LC-05)
  - [ ] Staff session expiry (NFR-SEC-11 MVP part); MFA only if verified as available [Unverified]
  - [ ] Layout for web and tablet landscape; goldens at dashboard sizes in ar/en
- Depends on: BK-036, BK-037, D2

### BK-046 – Admin: users and invitations
- Phase: P2 · Batch: TBD · Status: Done – approved by the user 2026-12-19 (interactive question, verbatim: "Approvate, ritocchi dopo"); built in PR #10 (2026-12-19); invitation e-mail pending D7 (link copied by the admin)
- Visual: yes
- Labels: phase:2, type:feature, area:dashboard, lang:ar, lang:en, scope:mvp
- Story: As the center admin, I want to invite, resend and deactivate accounts with the fixed roles, so that only people the center knows can use Benaa.
- Acceptance criteria:
  - [ ] FR-AD-01, FR-ID-01 met (W08): 4 fixed roles, no role editor
  - [ ] Account and role changes written to the audit log (NFR-SEC-09)
  - [ ] Invitation link single-use and expiring (integration test)
- Depends on: BK-045

### BK-047 – Admin: children, guardians, specialist assignment and center settings
- Phase: P2 · Batch: TBD · Status: Done – approved by the user 2026-12-19 (interactive question, verbatim: "Approvate, ritocchi dopo"); built in PR #10 (2026-12-19)
- Visual: yes
- Labels: phase:2, type:feature, area:dashboard, lang:ar, lang:en, scope:mvp
- Story: As the center admin, I want to create child records, link guardians and assign specialists, so that each child is connected to the right family and team.
- Acceptance criteria:
  - [ ] FR-CP-01, FR-CP-02, FR-CP-03, FR-AD-02, FR-AD-03, FR-AD-05 met (W09): minimal child fields, siblings, several guardians, case assignment, consent overview, center defaults (locale, numeral style – D16, D43)
  - [ ] FR-CP-11 deactivation; deletion on request per NFR-PRIV-07 (MVP part) [Assumption – pending D7]
  - [ ] Only fictional children in tests and goldens
- Depends on: BK-046, BK-041, D7

### BK-048 – Children list and child profile
- Phase: P2 · Batch: TBD · Status: Done – approved by the user 2026-12-19 (interactive question, verbatim: "Approvate, ritocchi dopo"); built in PR #10 (2026-12-19); with BK-040 this is the child-profile part of Gate G2
- Visual: yes
- Labels: phase:2, type:feature, area:dashboard, lang:ar, lang:en, scope:mvp
- Story: As a specialist, I want to see my assigned children and open a child's profile with settings and accommodations, so that I know who I work with before I build a plan.
- Acceptance criteria:
  - [ ] W02 lists assigned children only; W03 overview tab with developmental profile, settings and accommodations (FR-CP-04, FR-CP-06, FR-CP-09, FR-CP-10)
  - [ ] A child with an empty profile and no assessment can still be opened and later assigned (D19)
  - [ ] Admin access to the profile is audit-logged (D32) [Assumption – pending D41 for the purpose prompt]
  - [ ] This is the "child profile end to end" of Gate G2
- Depends on: BK-045, BK-047, D19, D32, D41

### BK-049 – Assessment records, observations and staff-only suggestions
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #13 (2026-12-19); banned-terms list draft [Assumption – pending D6]
- Visual: yes
- Labels: phase:4, type:feature, area:dashboard, lang:ar, lang:en, needs-specialist-review, scope:mvp
- Story: As a specialist, I want to record assessments and observations and see suggestions derived from play, so that I keep clinical notes next to practice data without the app making a diagnosis.
- Acceptance criteria:
  - [ ] FR-CP-05, FR-CP-07, FR-CP-08 met (W03 tabs): assessments are specialist entries only; observations private or releasable (D26)
  - [ ] Suggestions visible only to assigned specialists (and audit-logged admin, D32); negative authorization tests for guardian accounts
  - [ ] Wording reviewed against the clinical owner's banned-terms list (FR Q9) [Assumption – pending D6]
- Depends on: BK-048, BK-071, D6, D19

## Epic E04 – Offline cache and sync

### BK-050 – Encrypted local cache, outbox and sync worker
- Phase: P2 · Batch: 2026-12-14 engines · Status: Awaiting visual approval (final test) – remote side PR #8, server pull of the plan and comfort settings PR #15 (2026-12-21); real backend after D7; sign-out clears every copy of child data, also answers still on their way (2026-12-22)
- Visual: no
- Labels: phase:2, type:feature, area:backend, scope:mvp
- Story: As a child playing at home without internet, I want my assigned activities to work offline and my results to reach the center later, so that home practice is never lost.
- Acceptance criteria:
  - [ ] `packages/data`: encrypted local DB, cache of assignments, content bundles, assets and child settings (FR-SY-01, NFR-OFF-01) [Assumption – pending D39]
  - [ ] Append-only outbox; sent on reconnect and app foreground with retry; idempotent by `eventId` (FR-SY-02, NFR-OFF-02 – 05, NFR-OFF-07)
  - [ ] Server-authoritative pull of plan, assignment and setting changes; conflict rules of NFR-OFF-06; results keep their activity and plan version (FR-SY-05, FR-SY-06)
  - [ ] Integration tests: airplane-mode play, kill-and-restart with pending queue, resend after lost reply
- Progress (2026-12-14): first slice in `packages/data`: drift database (schema v1, migration test), append-only outbox idempotent by eventId, backoff with jitter, `SyncWorker` through a `RemoteResultApi` interface with a fake; encrypted opener refuses to open without a cipher. 27 tests (2 cipher-only tests skipped on plain SQLite). Wired in the app (2026-12-14, after D72 "SQLCipher (Recommended)"): root `hooks` line `source: sqlcipher`, key in `flutter_secure_storage`, file in the app support folder (`path_provider`); the player writes every result event into the encrypted outbox (if the device cannot store it, the event stays in memory for the session, nothing is logged). The APK contains libsqlcipher.so. Open: the real remote and the sync worker after D7; device test of the encrypted database not done yet.
- Depends on: BK-035, BK-036, D4, D39, D40

### BK-051 – Sync status for families and staff
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – card in P01, S01 and A06, last sync and stale warning in the dashboard (W01 – W03) (2026-12-22)
- Visual: yes
- Labels: phase:4, type:feature, area:parent, area:dashboard, lang:ar, lang:en, scope:mvp
- Story: As a specialist, I want to see when a child's device last synced and whether results are pending, so that I know whether "no home activity" means no play or no sync.
- Acceptance criteria:
  - [ ] FR-SY-03, FR-SY-04, FR-SY-07, NFR-REL-06 met: "last synced" and pending count on P01 and S01; last sync and stale warning (threshold chosen by staff) in W02/W03
  - [ ] Child mode never shows sync errors (FR-CM-18)
- Depends on: BK-050, BK-048

## Epic E05 – Game engine framework

### BK-052 – Engine contract, registry, runner and result emitter
- Phase: P3 · Batch: D71 first game (2026-12-09) · Status: Done (PR #20, 2026-12-21)
- Visual: no
- Labels: phase:3, type:feature, area:engine, scope:mvp
- Story: As the developer, I want one engine contract with a registry, a lifecycle runner and a result emitter, so that about 25 engines can be added as presets of a few families without changing the app.
- Acceptance criteria:
  - [ ] `packages/game_engine` per docs/12-architecture.md 8.2–8.3 and docs/04-game-engine-catalog.md 2.1, 2.4, 2.5: registry by `engineId`, lifecycle state machine, scoring hooks, difficulty hook (fixed + lock only in MVP, FR-AS-05)
  - [ ] Results leave only through a `ResultSink` interface (no dependency on `data`); events of FR-RA-01
  - [x] Shared contract test suite that every preset must pass (docs/12-architecture.md 8.7); golden harness for engine states × ar/en × devices
- Progress (2026-12-09, D71): `packages/game_engine` built: ActivityConfig/ContentSet readers, EnginePreset contract, EngineRegistry (engine, schema, eligible skill, content set checks), ActivityRunner state machine (hints, modelling, pause, early exit), ResultSink with FR-RA-01 events (`MemoryResultSink` only; the outbox comes with BK-050). 14 runner tests. Open: shared contract test suite for every preset, difficulty hook.
- Progress (2026-12-21, PR #20): `apps/binaa_app/test/engine_contract_test.dart` runs every activity in `content/` (no list in the code) through the app registry and the dashboard preview registry: planned trials = questionCount with a fixed seed, `answerOf` correct, every wrong option incorrect, a full run into a `MemoryResultSink` with the FR-RA-01 events in order; every registered engine has an activity (ENG.SOUND_PICTURE since BK-119); gap drafts refused by the child app. 75 tests. Engine golden harness: the goldens per engine and device already in the app. The first two criteria were met in D71 and wave C3.
- Depends on: BK-035, D3, D15

### BK-053 – Activity schema, content validator and CI content job
- Phase: P3 · Batch: 2026-12-19 parallel sessions · Status: Done (PR #4, merged 2026-12-19)
- Visual: no
- Labels: phase:3, type:feature, area:engine, scope:mvp
- Story: As a content author, I want activity JSON checked automatically against a versioned schema, so that a broken exercise never reaches a child.
- Acceptance criteria:
  - [x] Versioned JSON schema for activity config and content set (FR-LIB-01, FR-LIB-02 – all brief section 6 metadata; D17 shared config + per-locale text/audio, FR-LIB-08) – `tool/content/schemas/activity.v1`, `content-set.v1`, `locale-strings.v1`
  - [x] Validator CLI: schema, engine params, skill IDs, asset presence per listed locale – in Python at `tool/content/validate.py` instead of Dart in `packages/content` (D74). TTS flag vs review status and asset budgets: not yet, no TTS flag, manifest or budget exists → BK-115 (NFR-MAINT-04, NFR-L10N-05, NFR-CONT-04)
  - [x] CI `content` job fails with exact field errors (`.github/workflows/content.yml`)
- Progress (2026-12-19): 44 tests; existing content 0 errors, 0 warnings; missing audio is a warning, a missing picture an error (D75). When merged with BK-058 the orchestrator added `ENG.MEMORY_CARDS` to the validator's engine list (pairType, pairCount, flipBackDelayMs, questionCount a multiple of pairCount), 3 more tests, and made the test copy keep a stub for every picture so content with pictures still resolves (47 tests). Rule for engine authors: a new engine goes into `ENGINES` in `tool/content/validate.py` in the same PR; the drift test fails until it does.
- Depends on: BK-052, D17, D18, D28

### BK-054 – Shared play components
- Phase: P3 · Batch: D71 first game (2026-12-09) · Status: Awaiting visual approval
- Visual: yes
- Labels: phase:3, type:feature, area:engine, lang:ar, lang:en, scope:mvp
- Story: As a child, I want every game to give instructions by voice, hints, kind feedback and big targets in the same way, so that new games feel familiar and never punish me.
- Acceptance criteria:
  - [ ] Prompt player with audio autoplay and always-visible replay (FR-CM-06, NFR-A11Y-08); hint ladder (FR-CM-07); feedback and reinforcement that honour low-stimulation and sound settings (NFR-A11Y-06, -07)
  - [ ] No punishment: neutral "try again", no lost stars, no buzzer (FR-CM-08, NFR-SAFE-02)
  - [ ] Tap-to-place alternative for every drag (FR-CM-12, NFR-A11Y-09); direction helper for RTL/LTR (NFR-L10N-04); responsive play grid with child targets ≥ 64 dp [Suggestion] (NFR-A11Y-01, NFR-DEV-05)
  - [ ] Goldens of hint, correct and try-again states in the three modes
- Progress (2026-12-09, D71): AnswerCard (correct, try again, faded, hidden, shown answer), PromptBar with replay, ProgressDots, FeedbackBanner, BenaaPlayPalette for the three modes. Goldens BK-055_* cover hint, correct, try again in standard mode; low-stimulation and high-contrast goldens on the first question. Open: tap-to-place for drag (no drag engine yet).
- Visual review (2026-12-09): user: "Provo prima sul telefono" – stays Awaiting visual approval until the phone test.
- Depends on: BK-052, BK-039

## Epic E06 – MVP engines (proposal, to be confirmed by specialists – D6)

### BK-055 – Choice family and "Find the odd one out" engine
- Phase: P3 · Batch: D71 first game (2026-12-09) · Status: Awaiting visual approval
- Visual: yes
- Labels: phase:3, type:feature, area:engine, lang:ar, lang:en, needs-specialist-review, scope:mvp
- Story: As a specialist, I want a "find the odd one out" game driven by JSON, so that I can train classification and logic with many content sets.
- Acceptance criteria:
  - [ ] Family F1 Choice in `packages/engines/choice` with preset `ENG.ODD_ONE_OUT` (docs/04-game-engine-catalog.md 4.2 #2)
  - [ ] Passes the contract suite; goldens for start, play, hint, correct, try again, end in ar/en, phone and tablet landscape (D8)
  - [ ] Parameters (items, distractors, attempts) come from config; no clinical defaults in code (NFR-CONT-06)
- Progress (2026-12-09, D71): preset `ENG.ODD_ONE_OUT` in `packages/engines/choice`, activities ACT-ODD_SHAPE-0001 and ACT-ODD_COLOR-0001 on CS-SHAPES-01 (shapes drawn in Flutter); 50 goldens BK-055_*; 9 engine tests, 18 player tests. [Assumption – pending D6: the activities are demo placeholders until specialists confirm the engine and the content.] Real objects: AR-028.
- Visual review (2026-12-09): user: "Provo prima sul telefono" – stays Awaiting visual approval until the phone test.
- Depends on: BK-054, D6 [Assumption – pending D6: engine confirmed by specialists]

### BK-056 – "Match sounds with pictures" engine (Choice preset)
- Phase: P3 · Batch: 2026-12-21 sound, odd, WebP (PR) · Status: In progress – engine done, awaiting visual approval (final test); playable activities wait for the voices (BK-119)
- Visual: yes
- Labels: phase:3, type:feature, area:engine, lang:ar, lang:en, needs-specialist-review, scope:mvp
- Story: As a specialist, I want a sound-to-picture game, so that I can train auditory recognition and receptive vocabulary with Egyptian Arabic audio.
- Acceptance criteria:
  - [x] Preset `ENG.SOUND_PICTURE` on F1 (catalog #6): audio prompt, replay, picture options
  - [x] Works with sound off only through a visible notice to the adult, never as a failure for the child [Suggestion]
  - [x] Contract suite and goldens as in BK-055
  - [x] Demo activities with the recorded words (BK-119; own set CS-WORDS-01)
- Progress (PR binaa/bk-056-116-117-sound-odd-webp, 2026-12-21): user answers (interactive questions) block "BK-056 + BK-116 + BK-117 (Recommended)", sound "Parola parlata (Recommended)". Mode `soundType: "spoken_word"` with `optionsCount` 2–4, `showTextLabel`, `distractors` (`any` | `same_group`); error codes `semantic_lure` (same group) and `unrelated`, chosen item in `errorDetail`; `acoustic_lure`, `replayLimit` and `autoplay` not yet. Content items get per-locale `audio` (already in the content-set schema); presets get `promptAudio`; the player plays instruction + word on the first trial, the word on each next trial, instruction + word on replay and hint 1; the round «listen» button replays the word; with sound off it shows a muted speaker and the word for the adult. On a short phone play area the button sits beside the cards, on tablets above them [Suggestion]. Validator mirrors the preset (`ENGINES`). Egyptian Arabic words and the instruction written with Codex CLI (`design/explorations/2026-12-21_bk056_words/words.json`), with the Gemini TTS script; the voices come later (user: "in una chat futura faremo tutte le voci"), so no sound activity is bundled yet. Goldens BK-056_sound_word_* (8, Linux CI) from a demo activity served in the test.
- Depends on: BK-055, D6, D18

### BK-057 – Pairing family and "Match identical objects" engine
- Phase: P3 · Batch: 2026-12-14 engines · Status: Awaiting visual approval
- Visual: yes
- Labels: phase:3, type:feature, area:engine, lang:ar, lang:en, needs-specialist-review, scope:mvp
- Story: As a specialist, I want a "match identical objects" game, so that I can train visual matching and discrimination.
- Acceptance criteria:
  - [ ] Family F2 Pairing in `packages/engines/pairing` with preset `ENG.MATCH_IDENTICAL` (catalog #4); tap–tap and drag with tap-to-place
  - [ ] Contract suite and goldens as in BK-055
- Progress (2026-12-14): preset `ENG.MATCH_IDENTICAL` in `packages/engines/pairing` (tap, tap target then option, drag the target; tap-to-place always works), demo ACT-MATCH_SHAPE-0001 «اختر الشكل المطابق» with voice; 28 engine tests, app tests and 34 goldens BK-057_*. Open: catalog names the parameters `optionsPerTarget`, `matchMode`, `distractorVariation` and the error codes `near_identical`/`unrelated`; the engine uses `itemsPerTrial`, `basis`, `chose_distractor` – to align with specialists [Assumption – pending D6]. Several targets at once not built.
- Depends on: BK-054, D6

### BK-058 – "Memory matching cards" engine (Pairing preset)
- Phase: P3 · Batch: 2026-12-19 memory and worlds (PR) · Status: Awaiting visual approval
- Visual: yes
- Labels: phase:3, type:feature, area:engine, lang:ar, lang:en, needs-specialist-review, scope:mvp
- Story: As a specialist, I want a memory cards game, so that I can train visual memory with a configurable number of pairs.
- Acceptance criteria:
  - [ ] Preset `ENG.MEMORY_CARDS` on F2 (catalog #1): flip mode, pairs from config, calm flip animation off in low-stimulation
  - [ ] Contract suite and goldens as in BK-055
- Progress (2026-12-19): `ENG.MEMORY_CARDS` in packages/engines/pairing (one trial = one pair found; hint ladder 1 replay, 2 glow, 3 fade others, 4 show the pair; instant flip in low stimulation). Demo ACT-MEMORY_ANIMAL-0001 (COG.MEM, 4 pairs) on the new CS-ANIMALS-01 with the AR-029 animals (lion, elephant, turtle, butterfly, generated with Codex CLI, D73), like reference BK-032_04; ACT-MEMORY_SHAPE-0001 kept as a test activity on CS-SHAPES-01. No instruction voice yet (user: voices "Later"). [Assumption – pending D6] values and trial definition. Open: wrong pairs count as attempts (specialists, D6).
- Depends on: BK-057, D6

### BK-059 – Slots family and "Sort objects into categories" engine
- Phase: P3 · Batch: 2026-12-14 engines · Status: Awaiting visual approval
- Visual: yes
- Labels: phase:3, type:feature, area:engine, lang:ar, lang:en, needs-specialist-review, scope:mvp
- Story: As a specialist, I want a sorting game with bins defined in JSON, so that I can train classification with everyday content (food, clothes, animals).
- Acceptance criteria:
  - [ ] Family F3 Slots in `packages/engines/slots` with preset `ENG.CATEGORY_SORT` (catalog #7); drag with snap and tap-to-place
  - [ ] Bin order follows reading direction (NFR-L10N-04); goldens in ar and en show the mirrored order
  - [ ] Contract suite and goldens as in BK-055
- Progress (2026-12-14): preset `ENG.CATEGORY_SORT` in `packages/engines/slots` (drag the item into a bin, tap a bin, or tap the item then a bin; bins in reading order), demo ACT-SORT_COLOR-0001 «ضع كل شكل في سلة لونه» (blue / orange) with voice; 24 engine tests, app tests and 34 goldens BK-059_*. Bins are labelled cards for now (basket pictures can come later). Not built: spoken bin labels, rule change, several items at once [Assumption – pending D6].
- Depends on: BK-054, D6

## Epic E07 – Content pipeline and MVP content

### BK-060 – Publish pipeline, activity versions and the Gate G3 test
- Phase: P3 · Batch: 2026-12-21 G3 block · Status: Done (PR #20, 2026-12-21) – upload to the hosted Storage and the taxonomy in the database go to BK-120 (D7)
- Visual: no
- Labels: phase:3, type:feature, area:backend, area:engine, scope:mvp
- Story: As the product owner, I want approved JSON activities published as immutable versions, so that a new exercise reaches children without any code change.
- Acceptance criteria:
  - [x] Bundle builder and publish function: uploads assets, inserts immutable `activity_version` (FR-LIB-06, FR-LIB-07, FR-LIB-09, FR-LIB-11, D28)
  - [x] Publishing blocked for TTS audio or a non-approved review status (FR-LIB-10, NFR-CONT-01, NFR-CONT-04)
  - [x] G3 integration test: a new activity JSON for an existing preset is validated, published to a local backend and played with a fake sink, with no `.dart` change (docs/12-architecture.md 8.5, NFR-MAINT-03)
- Progress (2026-12-21, PR #20): `tool/content/publish.py` builds the bundle of `tool/content/BUNDLE_FORMAT.md` (activity, content set, texts per locale, used assets with sha256, files stored by hash `global/<sha256>.<ext>`), after the validator; refuses non-approved and TTS. Migration `20261222100001_publish_bundle.sql`: activity ID check accepts the repository IDs (`ACT-ODD_OBJECT-0001`), `import_content_bundle` (admin or service role; refuses non-approved, TTS, a changed config for an existing version; identical bundle → unchanged; inserts the version `in_review` for the W10 review), `review_content_set` (an activity cannot be approved before its content set; there was no function for it), approved content set versions frozen. G3: fictional activity ACT-ODD_OBJECT-0901 (existing preset ENG.ODD_ONE_OUT) validated and published by `test_g3_publish.py`, imported, approved and published in SQL test 96, played from its bundle by `g3_json_only_test.dart` (plays every bundle in the folder; no `.dart` change for a new one). `ActivityBundle` reader in `packages/game_engine`. The actual upload to Supabase Storage is not done: no hosted project yet (D7).
- Depends on: BK-053, BK-036, D28, D18

### BK-061 – MVP content set: pictures, Egyptian Arabic and English audio
- Phase: P3 · Batch: 2026-12-19 content (PR) · Status: In progress – pictures and demo activities awaiting visual approval; audio and specialist review open
- Visual: yes
- Labels: phase:3, type:content, area:engine, lang:ar, lang:en, needs-specialist-review, scope:mvp
- Story: As a specialist, I want a small, reviewed set of activities for each MVP engine, so that the pilot children have real exercises to play.
- Acceptance criteria:
  - [ ] Content minimum of docs/14-mvp-scope.md section 5 authored as JSON (D17): per MVP engine at least 2 activities on its primary MVP skill [Suggestion]
  - [ ] Shared picture bank via asset requests (ARs with ChatGPT prompts, D25); environmental sounds with a licence note (NFR-CONT-05)
  - [ ] Arabic audio recorded Egyptian Arabic for released versions; TTS only in drafts (D18); English per docs/14-mvp-scope.md section 5
  - [ ] Levels and criteria filled by the clinical owner; every activity `approved` by a specialist before publishing [Assumption – pending D6]
- Progress (2026-12-19, PR binaa/bk-083-followups-bk-061-content): user answers (interactive questions) images "Vestiti (Recommended),Oggetti di casa (Recommended),Verdure e cibo,Veicoli", activities "≥2 per motore, oggetti veri (Recommended)". Shared picture bank CS-OBJECTS-01: 36 pictures in six groups (fruit and home animals from AR-028; clothes, home things, vegetables and food, vehicles from AR-031 – AR-034, generated with Codex CLI, D73), tags `group`, `kind`, `name`. Six new demo activities: ACT-ODD_OBJECT-0001 (COG.CLS, basis `kind`), ACT-MATCH_OBJECT-0001 (VIS.MAS), ACT-SORT_FRUIT_ANIMAL-0001 and ACT-SORT_CLOTHES_HOME-0001 (COG.CLS), ACT-MEMORY_FRUIT-0001 (COG.MEM), ACT-EMOTION_FACE-0002 (SOC.EMR, four faces, D2). With the earlier ones: 13 activities, every MVP engine but ENG.SOUND_PICTURE (not built, BK-056) has at least two; 12 in the demo list. [Assumption – pending D6] groups, item names, levels and values are placeholders; every activity stays `draft`. Not done: audio (voices "later"), environmental sounds, specialist review, item names spoken. Follow-up found in the screenshots: ENG.ODD_ONE_OUT repeats one member item (three identical buses + cheese); with real objects three different members of the kind would train classification better → BK-116.
- Progress (PR binaa/bk-056-116-117-sound-odd-webp, 2026-12-21): ACT-ODD_OBJECT-0001 now uses different members of one kind (BK-116, version 2); new ACT-ODD_OBJECT-0002 (three fruits and one other food, D2); content pictures bundled as 512 px WebP (BK-117).
- Depends on: BK-053, BK-026, BK-027, D6, D18, D25

### BK-062 – Content review and publish screen (W10)
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #13 (2026-12-19)
- Visual: yes
- Labels: phase:4, type:feature, area:dashboard, lang:ar, lang:en, scope:mvp
- Story: As the admin or a specialist reviewer, I want to see each activity version's review status and publish approved ones, so that only reviewed content can be assigned.
- Acceptance criteria:
  - [ ] FR-AD-04, FR-LIB-07, FR-LIB-09 met (W10); no builder UI (D28)
  - [ ] Publish and approval actions audit-logged (NFR-SEC-09)
  - [ ] Staging preview of a version before approval
- Depends on: BK-060, BK-045, D28

## Epic E08 – Child mode: Skill Building

### BK-063 – Child home and today's activities from the plan
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #15 (2026-12-21)
- Visual: yes
- Labels: phase:4, type:feature, area:child, lang:ar, lang:en, scope:mvp
- Story: As a child, I want to see my avatar and today's activities and start with one big button, so that I know what to do without reading.
- Acceptance criteria:
  - [ ] FR-CM-01, FR-CM-02, FR-CM-18 met (C01, C03) on top of the approved BK-034 screens, now fed by the cached plan
  - [ ] Daily list ends with "done for today" (NFR-SAFE-04); no time, no streak, journey stage instead of level (D23)
  - [ ] Works fully offline with cached data
- Depends on: BK-034, BK-050, BK-042

### BK-064 – Skills world: assigned activities and free practice
- Phase: P4 · Batch: 2026-12-19 memory and worlds (PR) · Status: Awaiting visual approval
- Visual: yes
- Labels: phase:4, type:feature, area:child, lang:ar, lang:en, scope:mvp
- Story: As a child, I want to open the skill worlds and find my activities, so that I can practise what my specialist chose for me.
- Acceptance criteria:
  - [ ] FR-CM-03 met (C02): 9 worlds = 9 domains; assigned activities shown; unassigned hidden, not locked
  - [ ] Free practice only when switched on for this child; results tagged `free_practice` (FR-AS-08, D27)
- Progress (2026-12-19): a C02 tile opens its world (route C02-WORLD `/child/:childRef/skills/:world`, rail on Skills): C03-style cards of the assigned activities whose `domain` matches the world, «العب» opens C05 and leaving returns to the world; calm empty state with «عوالم أخرى». [Assumption – pending D27] assigned = the demo list, free practice off, unassigned hidden. Open questions for the user: "done today" check on the cards, empty-state wording, return to world or home.
- Progress (2026-12-19, PR binaa/bk-083-emotions): user answers (interactive questions) "fatto oggi" "Sì, spunta leggera (Recommended)", after a game "Al mondo (Recommended)", empty state "Sì, va bene (Recommended)". A small green check «لعبتها اليوم / Played today» sits in the end corner of a world card when the activity was finished today on this device (encrypted outbox, demo child only until D27); the card stays playable.
- Depends on: BK-063, BK-070, D27

### BK-065 – Activity details, player and completion
- Phase: P4 · Batch: D71 first game (2026-12-09) · Status: Awaiting visual approval (final test) – built in PR #15 (2026-12-21)
- Visual: yes
- Labels: phase:4, type:feature, area:child, lang:ar, lang:en, scope:mvp
- Story: As a child, I want to hear what the game is about, play it, pause it and see a kind ending, so that playing feels safe and rewarding.
- Acceptance criteria:
  - [ ] FR-CM-04 – FR-CM-10 met (C04, C05, C06); player hosts any registered engine by `engineId`
  - [ ] Pause and exit through A07; early exit keeps partial results with no guilt message (FR-RA-10)
  - [ ] Completion shows stars for completing, no time, no score (D23, NFR-SAFE-03); audio per locale (FR-LC-02)
  - [ ] Result events reach the outbox (integration test with BK-050)
- Progress (2026-12-09, D71): C05 player and C06 completed built and reachable from «ابدأ التدريب» (no C04 yet); pause panel with continue / leave; early exit sends activity_ended with completed=false; gendered voice and text. Open: C04, A07 lock, outbox integration (BK-050).
- Depends on: BK-063, BK-055, BK-050, BK-042

### BK-066 – Comfort settings: guardian edits, child mode applies
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #15 (2026-12-21)
- Visual: yes
- Labels: phase:4, type:feature, area:child, area:parent, lang:ar, lang:en, scope:mvp
- Story: As a guardian, I want to switch on low-stimulation, high contrast and adjust sound and animation for my child, so that play suits my child's sensory needs.
- Acceptance criteria:
  - [ ] FR-CM-11, FR-CM-12, FR-CM-19, FR-PA-06, FR-LC-03 met (P05 and all child screens); NFR-A11Y-05 – 07
  - [ ] Guardian edits comfort settings only; specialist accommodations read-only (D33)
  - [ ] Numeral setting per child for content (D16); child-screen UI digits Western (D43)
  - [ ] Settings sync to every device of the child
- Depends on: BK-063, BK-039, BK-050, D16, D33, D43

### BK-067 – Achievements, rewards, avatar and my progress
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #15 (2026-12-21)
- Visual: yes
- Labels: phase:4, type:feature, area:child, area:design, lang:ar, lang:en, scope:mvp
- Story: As a child, I want badges, avatar items and a picture journey of what I did, so that I feel my effort is seen without being compared.
- Acceptance criteria:
  - [ ] FR-CM-13 – FR-CM-16 met (C07, C08, C09): rewards unlock automatically at milestones, no store (D24); no consecutive-days badge (D23)
  - [ ] My progress shows worlds visited and activities done, no percentages or scores (D19, D23)
  - [ ] Reward art via asset requests; placeholders labelled until delivered (CLAUDE.md section 7)
- Depends on: BK-065, D23, D24

## Epic E09 – Plans and assignment

### BK-068 – Individual plan and goals with versions (W04)
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #13 (2026-12-19)
- Visual: yes
- Labels: phase:4, type:feature, area:dashboard, lang:ar, lang:en, needs-specialist-review, scope:mvp
- Story: As a specialist, I want to write a plan with goals per skill and my own mastery criteria, so that practice and review are tied to the child's individual plan.
- Acceptance criteria:
  - [ ] FR-PL-01, FR-PL-02, FR-PL-03, FR-PL-04, FR-PL-07, FR-PL-08 met (W04)
  - [ ] Criteria fields are empty by default; "criteria not yet set" allowed (NFR-CONT-06)
  - [ ] Every save creates a version with author, date and reason; concurrent-edit warning
- Depends on: BK-048, D6

### BK-069 – Activity library and preview (W05)
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #13 (2026-12-19); preview silent (D77)
- Visual: yes
- Labels: phase:4, type:feature, area:dashboard, lang:ar, lang:en, scope:mvp
- Story: As a specialist, I want to search approved activities and try them myself, so that I pick the right exercise before assigning it.
- Acceptance criteria:
  - [ ] FR-LIB-04, FR-LIB-05 met (W05): filters by domain, skill ID, level, engine, locale
  - [ ] Preview plays the engine in the dashboard and records no child data
- Depends on: BK-060, BK-045, BK-055

### BK-070 – Assign and configure activities (W06)
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #13 (2026-12-19); delivery to the device waits for the BK-050 server pull
- Visual: yes
- Labels: phase:4, type:feature, area:dashboard, lang:ar, lang:en, scope:mvp
- Story: As a specialist, I want to assign an activity to a child for the center or home with frequency, difficulty and parent guidance, so that the child practises the right thing at the right place.
- Acceptance criteria:
  - [ ] FR-AS-01 – FR-AS-07 and FR-AS-10 met (W06 side panel, W04 list); difficulty mode `fixed` with lock (FR-AS-05 MVP part)
  - [ ] Free-practice switch per child, off by default (FR-AS-08, D27 option B)
  - [ ] Pause, resume, replace, end reach the device at the next sync (integration test)
- Depends on: BK-068, BK-069, BK-050

## Epic E10 – Results, monitoring and control

### BK-071 – Results aggregation per skill
- Phase: P4 · Batch: TBD · Status: Done – PR #11 (2026-12-19); goal criteria format [Assumption – pending D6]
- Visual: no
- Labels: phase:4, type:feature, area:backend, scope:mvp
- Story: As a specialist, I want results summarised per skill, goal and context, so that I can read home and center practice without raw logs.
- Acceptance criteria:
  - [ ] FR-RA-02 – FR-RA-06, FR-RA-08 (MVP part), FR-RA-10 met: brief section 9 metrics captured or derived per docs/08-functional-requirements.md 10.1
  - [ ] Independent vs assisted never merged; source and context kept; no single overall score
  - [ ] Criteria-met computation for "ready for review" (FR-PL-05) uses only the specialist's criteria
  - [ ] RLS: raw trial data only for assigned specialists (FR-RA-11)
- Depends on: BK-036, BK-050, BK-052

### BK-072 – Progress and results view (W07)
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #14
- Visual: yes
- Labels: phase:4, type:feature, area:dashboard, lang:ar, lang:en, scope:mvp
- Story: As a specialist, I want to see a child's progress per skill and per goal with drill-down to sessions and trials, so that I can decide how to update the plan.
- Acceptance criteria:
  - [ ] FR-MON-02 – FR-MON-05, FR-RA-07, FR-RA-09, FR-RP-01, FR-RP-05 met: per skill, per goal, home vs center, home adherence, trends over a chosen period
  - [ ] Labelled "practice results / indicators"; no norms or diagnosis wording (NFR-SAFE-05, NFR-SAFE-06)
  - [ ] Charts readable in RTL and LTR without colour-only meaning (NFR-A11Y-13)
- Depends on: BK-071, BK-068

### BK-073 – Specialist home and ready-for-review list (W01)
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #13 (2026-12-19)
- Visual: yes
- Labels: phase:4, type:feature, area:dashboard, lang:ar, lang:en, scope:mvp
- Story: As a specialist, I want a start page listing new home results and goals ready for review, so that I see quickly which children need my attention.
- Acceptance criteria:
  - [ ] FR-MON-01, FR-MON-10, FR-MON-11, FR-PL-05, FR-NT-01 met (W01, W02 columns)
  - [ ] Mark reviewed with optional note; items leave the list
- Depends on: BK-071, BK-048

### BK-074 – Control actions and release to parents
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #13 (2026-12-19); device and parent sides as demo stand-ins until BK-050 pull and BK-077
- Visual: yes
- Labels: phase:4, type:feature, area:dashboard, lang:ar, lang:en, scope:mvp
- Story: As a specialist, I want to change the plan, reassign activities, override difficulty and accommodations, and release summaries to parents from the results view, so that the center controls home practice.
- Acceptance criteria:
  - [ ] FR-MON-06 – FR-MON-09, FR-MON-12, FR-PL-06 met; every action audit-logged
  - [ ] Release action for per-skill summaries and notes (FR-PA-05, D26)
  - [ ] Changes reach the child's device at the next sync (integration test)
- Depends on: BK-072, BK-070, D26

## Epic E11 – Parent area

### BK-075 – Parent home and child switcher (P01)
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #11 (2026-12-19)
- Visual: yes
- Labels: phase:4, type:feature, area:parent, lang:ar, lang:en, scope:mvp
- Story: As a parent, I want a home screen per child with a short weekly summary, so that I see at a glance what my child did.
- Acceptance criteria:
  - [ ] FR-PA-01 met (P01); sibling switcher; portrait on phone, both on tablet (D8)
  - [ ] Plain words for low-literacy guardians; passes on `phone_small` (NFR-DEV-07)
- Depends on: BK-040, BK-050, BK-051

### BK-076 – Home activities and weekly plan (P02)
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #11 (2026-12-19)
- Visual: yes
- Labels: phase:4, type:feature, area:parent, lang:ar, lang:en, scope:mvp
- Story: As a parent, I want to see this week's home activities with "how to help" guidance and start child mode from there, so that I can support practice at home.
- Acceptance criteria:
  - [ ] FR-PA-02 and FR-AS-06 (parent side) met (P02): frequency, guidance, "start child mode" → C01
  - [ ] Guardians cannot change plans, assignments or difficulty (FR-PA-09)
- Depends on: BK-075, BK-070

### BK-077 – Progress and recommendations for parents (P03, P04)
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #11 (2026-12-19)
- Visual: yes
- Labels: phase:4, type:feature, area:parent, lang:ar, lang:en, scope:mvp
- Story: As a parent, I want to see which activities are done and the summaries and notes my child's specialist released, so that I follow progress without raw scores.
- Acceptance criteria:
  - [ ] FR-PA-03, FR-PA-04, FR-PA-08 met (P03, P04): done / not done automatic after sync; per-skill progress and notes only after release (D26)
  - [ ] No raw trial data, staff-only suggestions, private observations or free-practice results for guardians (negative tests, NFR-PRIV-13)
- Depends on: BK-075, BK-074, D26

## Epic E12 – Center session

### BK-078 – Center session overlay and adult-assisted tag (S02)
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – app side PR #15, W07 center-session tag and adult-helped marks PR #16 (2026-12-21)
- Visual: yes
- Labels: phase:4, type:feature, area:child, lang:ar, lang:en, scope:mvp
- Story: As a specialist in a session, I want results tagged as center session and to mark a trial as adult-assisted with one tap, so that center and home data stay apart and assisted answers are not counted as independent.
- Acceptance criteria:
  - [ ] FR-CS-02, FR-CS-03 met (S02 over C05)
  - [ ] Tag visible in W07 (FR-RA-06)
- Depends on: BK-043, BK-065

## Epic E13 – Pilot readiness

### BK-079 – Privacy policy and consent texts in Arabic and English
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #14; texts are DRAFT, legal review and publication wait for D7
- Visual: yes
- Labels: phase:4, type:feature, area:parent, lang:ar, lang:en, scope:mvp
- Story: As a guardian, I want to read the privacy policy and consent text in my language inside the app, so that I understand what the center does with my child's data.
- Acceptance criteria:
  - [ ] NFR-PRIV-10 met: policy and consent texts from the legal check, versioned, shown in A05 and A06
  - [ ] Text supplied by the user / legal adviser, never written by Claude as legal advice
- Depends on: BK-041, D7

### BK-080 – Pilot hardening: security review, backups and error reporting
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #14
- Visual: no
- Labels: phase:4, type:feature, area:backend, scope:mvp
- Story: As the center, I want a security and RLS review, tested backups and privacy-safe error reporting before real children use Benaa, so that the pilot is safe.
- Acceptance criteria:
  - [ ] Threat model and RLS review report (NFR-SEC-14); findings fixed or accepted by the user
  - [ ] Backups and one restore test (NFR-REL-02); recovery expectations agreed (NFR-REL-03)
  - [ ] Error reporting without PII per the chosen tool (NFR-REL-04) [Assumption – pending D31]
  - [ ] Production project in the region allowed by the legal check (NFR-PRIV-08, NFR-PRIV-09) [Assumption – pending D7]
- Depends on: BK-036, BK-037, D7, D31

### BK-081 – Pilot builds, distribution and performance check
- Phase: P5 · Batch: TBD · Status: In progress – part without accounts done (2026-12-22, PR from binaa/bk-081-release, `docs/release.md`); open: iOS build on a Mac, signed builds, distribution, dashboard hosting, performance check
- Visual: no
- Labels: phase:5, type:feature, area:child, area:dashboard, scope:mvp
- Story: As the product owner, I want signed pilot builds on the center's and families' devices and a deployed dashboard, so that the pilot can start.
- Acceptance criteria:
  - [ ] Android and iOS pilot builds with the final bundle ID (D21); distribution channel per D30 (recommended: private/unlisted for the pilot)
  - [ ] Minimum OS and browsers fixed (NFR-DEV-06); performance targets benchmarked on reference devices (NFR-PERF-01 – 04, -07, -08)
  - [ ] Dashboard deployed to the hosting allowed by D7
- Depends on: BK-080, D21, D30, D7

### BK-082 – Pilot at Benaa Center: run and feedback
- Phase: P5 · Batch: TBD · Status: To do
- Visual: no
- Labels: phase:5, type:docs, needs-specialist-review, scope:mvp
- Story: As the center director, I want a short, structured pilot with a few specialists and families, so that we learn what works before adding engines and modules.
- Acceptance criteria:
  - [ ] Pilot plan: participants chosen by the center, consent collected, success indicators of docs/00-vision-scope.md section 6 accepted or changed by the user
  - [ ] Feedback collected from specialists and guardians; bugs and requests logged as new backlog items
  - [ ] Pilot report with the decision on what comes next (docs/15-roadmap.md P5)
- Depends on: BK-081, D6

## Epic E14 – Growth after the pilot (Later)

### BK-083 – "Recognize facial emotions" engine (Choice preset)
- Phase: P5 · Batch: 2026-12-19 emotions (PR) · Status: Awaiting visual approval
- Visual: yes
- Labels: phase:5, type:feature, area:engine, lang:ar, lang:en, needs-specialist-review, scope:later
- Story: As a specialist, I want an emotions game, so that the social and emotional domain also has practice activities.
- Acceptance criteria:
  - [ ] Preset `ENG.EMOTION_FACES` on F1 (catalog #12); emotion set and style approved by the clinical owner
  - [ ] Candidate to swap into the MVP if the specialists choose it (catalog Q16) [Assumption – pending D6]
- Progress (2026-12-19): `ENG.EMOTION_FACES` in packages/engines/choice, task mode `word_to_face` (user: "Parola → volto (Recommended)"): the emotion word (Arabic in the gender of the face, «سعيد / سعيدة») above `optionsCount` faces of the same character; error code `confused_with`, hint ladder as BK-055. Demo ACT-EMOTION_FACE-0001 (SOC.EMR, 6 questions, 3 faces) on the new CS-EMOTIONS-01 with the AR-030 faces (six emotions "6 emozioni" + "Calmo (Recommended)", boy and girl "Bambino e bambina", generated with Codex CLI, D73). In the validator's `ENGINES`. No instruction voice yet (voices "Later"). [Assumption – pending D6] emotion set, wording and values; other task modes (face → word, face → face, situation → face) later. Faces enlarged after the first screenshots (user: "Yes, bigger faces"): the picture fills 92% of the card. Open for the specialists: should the word also be spoken as a hint (audio label)? Follow-ups found in review: the result keeps errorType `confused_with` but not which emotion was chosen (`EmotionFacesPreset.chosenEmotion` exists, not yet stored: needs a result-event field); test helper `currentAnswer` does not know this play area; d71 "every demo activity passes the engine checks" only parses the JSON (BK-083's own test runs the real check). Follow-ups done 2026-12-19 (PR binaa/bk-083-followups-bk-061-content): `errorDetail` in `trial_result` carries the emotion chosen; `currentAnswer` knows `EmotionFacesPlayArea`; the d71 test runs the engine checks of every bundled activity. Second activity ACT-EMOTION_FACE-0002 (four faces, D2) for BK-061.
- Depends on: BK-055, D6

### BK-084 – Remaining presets on the Choice, Pairing and Slots families
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #19 (2026-12-21); demo activities draft [pending D6]
- Visual: yes
- Labels: phase:5, type:feature, area:engine, lang:ar, lang:en, needs-specialist-review, scope:later
- Story: As a specialist, I want the other engines that reuse the three MVP families, so that most of the brief's 25 engines are available with little new code.
- Acceptance criteria:
  - [ ] Presets for catalog #3, #5, #9, #10, #13, #17, #18, #19, #21, #24, #25 (one issue per preset when scheduled)
  - [ ] Each preset passes the contract suite and has reviewed content
- Depends on: BK-082, BK-055, BK-057, BK-059, D6

### BK-085 – Remaining engine families: Recall, Scene, Story, Path
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #19 (2026-12-21); Path family on Flame (D3); demo activities draft [pending D6]
- Visual: yes
- Labels: phase:5, type:feature, area:engine, lang:ar, lang:en, needs-specialist-review, scope:later
- Story: As a specialist, I want the remaining engine mechanics, so that all 25 brief engines exist.
- Acceptance criteria:
  - [ ] F6 Recall (#15, #16), F4 Scene (#8, #14, #23), F7 Story (#20), F5 Path with Flame (#11, #22, D3) – one issue per family when scheduled
- Depends on: BK-082, BK-052, D3, D6

### BK-086 – Gap engines #26–#28
- Phase: P5 · Batch: TBD · Status: In progress – drafts of the three gap engines in PR #19 (2026-12-21); clinical confirmation waits for D6
- Visual: yes
- Labels: phase:5, type:feature, area:engine, lang:ar, lang:en, needs-specialist-review, scope:later
- Story: As a specialist, I want activities for attention shifting, response inhibition and cause and effect, so that skills without a brief engine can be practised.
- Acceptance criteria:
  - [ ] Presets proposed in docs/04-game-engine-catalog.md 6.2, only after clinical-owner approval (D29)
- Depends on: BK-082, D29, D6

### BK-087 – Guardian notifications (A08)
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #16 (2026-12-21); in-app only, push delivery (app and server sender) waits for D30/D7
- Visual: yes
- Labels: phase:5, type:feature, area:parent, lang:ar, lang:en, scope:later
- Story: As a parent, I want to be told when new home activities or recommendations arrive, so that I do not miss them.
- Acceptance criteria:
  - [ ] FR-NT-02, FR-NT-03 met; no personal data in previews; never addressed to the child (FR-NT-04)
- Depends on: BK-077, D30

### BK-088 – Reports: printable, parent export, admin usage and audit viewer
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #16 (2026-12-21)
- Visual: yes
- Labels: phase:5, type:feature, area:dashboard, lang:ar, lang:en, scope:later
- Story: As a specialist or admin, I want printable reports and an audit viewer, so that I can share progress offline and check access.
- Acceptance criteria:
  - [ ] FR-RP-02, FR-RP-03, FR-RP-04, FR-AD-06 met; FR-RP-05 rules apply
- Depends on: BK-072, BK-082

### BK-089 – Difficulty recommendations and AI support for specialists
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #17 (2026-12-21); thresholds are placeholders [pending D6], AI support off until D7
- Visual: yes
- Labels: phase:5, type:feature, area:dashboard, lang:ar, lang:en, needs-specialist-review, scope:later
- Story: As a specialist, I want recommendations for difficulty and activities, so that I save time while I keep every decision.
- Acceptance criteria:
  - [ ] FR-AS-05 `recommend` / `auto_within_bounds`, FR-AI-01 – FR-AI-06 split into issues when scheduled; NFR-PRIV-12 and NFR-SAFE-08 apply
- Depends on: BK-082, D6, D7

### BK-090 – Off-screen tasks and parent guidance content
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #17 (2026-12-21); task and guide catalogue in draft, clinical review pending D6
- Visual: yes
- Labels: phase:5, type:feature, area:parent, area:dashboard, lang:ar, lang:en, scope:later
- Story: As a specialist, I want to assign real-world tasks and give parents general how-to-help guidance, so that practice also happens away from the screen.
- Acceptance criteria:
  - [ ] FR-AS-09, FR-PA-07, FR-PA-10 met
  - [ ] May move into the MVP if the user chooses so at G1 (FR Q7)
- Depends on: BK-070, BK-076

### BK-091 – Automated retention and data export
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #16 (2026-12-21); real deletion stays off until D7 (`private.retention_deletion_enabled()`), retention periods are assumptions
- Visual: no
- Labels: phase:5, type:feature, area:backend, scope:later
- Story: As the center, I want retention periods applied automatically and data exports on request, so that we keep children's data no longer than allowed.
- Acceptance criteria:
  - [ ] NFR-PRIV-07 Later part: retention jobs and export per the legal check (D7)
- Depends on: BK-047, D7

### BK-092 – Activity builder in the dashboard
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #17 (2026-12-21)
- Visual: yes
- Labels: phase:5, type:feature, area:dashboard, lang:ar, lang:en, scope:later
- Story: As a content author without git, I want to build activities in the dashboard, so that the center can create content without JSON files.
- Acceptance criteria:
  - [ ] Builder writes the same schema as BK-053; output enters `draft` and needs specialist approval (D28 later option)
- Depends on: BK-062, BK-082, D28

### BK-093 – Multi-center and subscriptions
- Phase: P5 · Batch: TBD · Status: Out of scope for now (user, 2026-12-22: "Only our center")
- Visual: yes
- Labels: phase:5, type:feature, area:dashboard, area:backend, lang:ar, lang:en, scope:later
- Story: As the Benaa team, I want other centers to use the platform with their own data, so that Benaa can grow beyond one center.
- Acceptance criteria:
  - [ ] FR-AD-07; builds on the tenant boundary already in the model (NFR-SEC-04); scope from BK-028
- Depends on: BK-082, BK-028, D7

### BK-094 – Motor-access accommodations: switch access and whole-hand taps
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #19 (2026-12-21)
- Visual: yes
- Labels: phase:5, type:feature, area:engine, area:child, lang:ar, lang:en, needs-specialist-review, scope:later
- Story: As a child with motor limitations, I want to play with a switch or with imprecise taps, so that I can take part like other children.
- Acceptance criteria:
  - [ ] NFR-A11Y-10 and NFR-A11Y-14 met in the shared play components
- Depends on: BK-054, BK-082, D6

### BK-095 – Child screens: spacing, centring, overlaps, language toggle (BK-034 changes)
- Phase: P0 · Batch: 06 · Status: Superseded (2026-12-19) – phone-test changes went to BK-098 and the redesign BK-099
- Visual: yes
- Labels: phase:0, type:bug, area:child, area:design, lang:ar, lang:en
- Story: As the product owner, I want clean spacing and no overlaps on the three screens, so that I can approve them.
- Origin: BK-034 review 2026-12-06, user (verbatim): "Le spazi i testi non sono brn centralizzate si sovrappongono le dhape a volte i titoli il pulsante toggle Lingua, sistemi un attimo"
- Acceptance criteria:
  - [ ] Consistent spacing; texts properly centred in tiles, cards and buttons
  - [ ] No shape (mascot, waves, decorations, icons) overlaps titles or texts on any device of the matrix, ar and en
  - [ ] Language toggle redesigned and placed so it never overlaps other elements
  - [ ] Automated overlap check in the widget tests (text bounds vs decoration/mascot bounds) on all 5 devices
  - [ ] Goldens updated with compare images
- Depends on: BK-034

### BK-096 – Small mascot in the phone training card
- Phase: P0 · Batch: 07 · Status: Superseded by BK-099 (child home redesign, 2026-12-06)
- Visual: yes
- Labels: phase:0, type:feature, area:child, lang:ar, lang:en
- Story: As a child on a phone, I want the training card to show the mascot, so that the card looks complete like on tablets.
- Origin: Batch 06 review 2026-12-06, user choice "Bambino piccolo (Recommended)".
- Acceptance criteria:
  - [ ] Reduced boy_cheer in the training card on phone_small and iphone (ar mirrored per D46)
  - [ ] No overlap with text or button (BK-095 layout checks still pass)
  - [ ] Goldens updated
- Depends on: BK-095

### BK-097 – Missing design-system tokens for the child screens
- Phase: P2 · Batch: TBD · Status: Done – no visible change (2026-12-22, PR from binaa/bk-097-tokens); open: `lib/src/features/child` and `lib/src/play` keep their own sizes
- Visual: yes
- Labels: phase:2, type:feature, area:design
- Story: As the developer, I want all colours, gradients and child type sizes as mode-aware tokens, so that no screen needs per-screen numbers or exceptions in the colour audit.
- Origin: BK-039 report (Batch 07).
- Acceptance criteria:
  - [x] `primaryLight`, `tertiaryLight` in BenaaTokens; wave and painted-sky gradients as mode tokens (low-stimulation / high-contrast variants)
  - [ ] Child type scale and layout metrics as tokens; app per-screen metrics replaced
  - [x] The 4 allowed exceptions in the BK-039 audit test removed
  - [x] Goldens: no update needed, 478 images identical before and after
- Depends on: BK-019, BK-039

### BK-098 – Full screen (hide system bars) in child mode
- Phase: P0 · Batch: phone test 2026-12-06 · Status: Done in code – final approval after a test on the phone
- Visual: yes
- Labels: phase:0, type:bug, area:child
- Story: As a child, I want the child screens to fill the whole screen, so that the notification bar does not distract me.
- Origin: phone test 2026-12-06, user (verbatim): "bruttissimo il fatto che non si nasconde la notifica quando si gira il telefono"; user choice "Sì, subito + nuovo APK (Recommended)".
- Acceptance criteria:
  - [x] Child screens (ChildShell) use immersive sticky mode: status and navigation bars hidden, a swipe from the edge shows them for a moment
  - [x] Leaving the child screens restores the normal system bars
  - [ ] Checked on a phone by the user
- Depends on: BK-095

### BK-099 – Redesign welcome, child home and skills world from new ChatGPT references (less content)
- Phase: P0 · Batch: TBD · Status: Awaiting visual approval (2026-12-08) – C01 and C02 rebuilt; APK sent; user (interactive answer, 2026-12-08): "Not tested yet"
- Visual: yes
- Labels: phase:0, type:feature, area:child, area:design, lang:ar, lang:en
- Story: As a child, I want simpler screens with fewer things at once, so that I know what to do.
- Origin: phone test 2026-12-06, user (verbatim): "l'applicativo secondo me è troppo brutto dal punto di vista di tanti contenuti messi insieme. Secondo me dobbiamo rifare delle schermate con ChatGPT, così hai il reference visivo e lo chiediamo poi." Screens chosen: "Home bambino, Mondo abilità, Welcome". Home content kept: "Solo 'Inizia' training di oggi (Recommended), Menu laterale, Statistiche (stelle, medaglie)". Screenshot: design/references/BK-099/BK-099_00_phone_test_child_home_before.jpg
- References: AR-010 (BK-099_01, _01b, _01c), AR-011 (BK-099_02 and variants); rail D68 B. Welcome: done in BK-103 (AR-015, portrait), AR-012 closed.
- Acceptance criteria:
  - [x] Child home: only greeting, one main "start today's training" action, stars and medals, side rail; the 9 world tiles move to the skills world screen
  - [x] Skills world rebuilt on the new reference (5 + 4 tiles, title with rays); welcome rebuilt in BK-103
  - [x] Rail D68 B: narrow panel against the start edge, logo on tablets only, simple purple icons
  - [x] Full RTL (D46), western digits (D43), no percentages (D23), all text from ARB; D61 fixed sizes
  - [x] Layout checks pass on the 5 devices, ar and en, standard / low-stimulation / high-contrast, text scale; 36 BK-099 goldens + before/after sheets (design/explorations/2026-12-08_bk099_before_after/)
  - [ ] New APK; final approval on the phone
- 2026-12-08 follow-up, user (verbatim): "Vorrei avere anche le card, le schede con gli asset che sono dentro, che escono leggermente dalla card come riferimenti. Dobbiamo farli." Then: "Ma non dovrebbe essere per tutte le carte, solo le carte in cui il riferimento ha questo effetto qua." C01 card (interactive answer): "Screen should be look like the reference". Done: C01 card picture and hair/sparks above the card edge now come from BK-099_01; C02 tiles unchanged (no pop-out in the reference). Next order (interactive answer): "BK-101 → BK-110 → voices (Recommended)".
- Intentional differences from the reference: world names are the taxonomy names (ARB), not the reference labels; the counters show the demo child's numbers (320 stars, 5 badges); the play sign sits after the word «ابدأ» as on every app button; the tile names wrap on two lines.
- Depends on: AR-010, AR-011, BK-095, BK-098, D68

### BK-100 – App icon from the Benaa logo (Android, iOS, web)
- Phase: P0 · Batch: phone test 2026-12-06 · Status: Done – approved on the phone (2026-12-08, interactive question, answer word for word: "BK-100 + BK-102,BK-105,BK-106,BK-107"); regeneration from the vector logo stays open with AR-001
- Visual: yes
- Labels: phase:0, type:feature, area:design
- Story: As a user, I want the Benaa logo as the app icon, so that I recognise the app on my phone.
- Origin: user request 2026-12-06 (verbatim): "Add the icon as app icon and update the patch"
- Acceptance criteria:
  - [x] Flower symbol of the provisional logo (D36) on white; word mark left out because it is unreadable at launcher size [Suggestion]
  - [x] Android legacy + adaptive icon (safe zone), iOS AppIcon set, web favicon and icons
  - [x] Reproducible with `python3 tool/icons/generate_app_icon.py`; master `design/app-icon/app_icon_1024.png`
  - [x] Name under the icon: «بناء» on Arabic phones, "Benaa" otherwise (Android); "Benaa" on iOS (D9)
  - [ ] Regenerate from the vector logo when AR-001 arrives
  - [x] Checked on a phone by the user (2026-12-08)
- Depends on: D36, AR-001

### BK-101 – Child rail in the new style + one reusable "coming soon" page
- Phase: P0 · Batch: phone test 2026-12-06 · Status: Awaiting visual approval (2026-12-09) – rail done in BK-099 (D68 B); coming-soon page in the C01 family: greeting header of C01, sign of the picture painted out in code (coming_soon_scene_blank.png; the delivered file is kept) and «قريبًا» / "Soon" written on it in Flutter
- Visual: yes
- Labels: phase:0, type:feature, area:child, area:design, lang:ar, lang:en
- Story: As a child, I want a clear side menu and a friendly page when a part is not ready, so that I always know where I am and how to go back.
- Origin: user 2026-12-06 (verbatim): "Per il navbar utilizzi questo stile qua, per gli elementi utilizzi quelli che avevi già tu, non fare una precisa per coming soon, tanto sarà quello che sarà inserito da diverse parti che non sono sviluppati." Reference: design/references/BK-101/BK-101_01_rail_and_coming_soon_reference.png
- Acceptance criteria:
  - [ ] Rail as in the reference: white rounded panel at the start edge (right in Arabic, D46), logo on top, icon + label per item, selected item = filled purple rounded pill with white icon and label
  - [ ] No "coming soon" item in the rail; the existing 6 destinations stay
  - [ ] One generic coming-soon page (C-COMING) shown for every destination or tile not yet developed (progress, achievements, rewards, tiles, "see all"), instead of the snackbar
  - [ ] Built only with existing assets (boy illustrations, icons, decorations); no new art
  - [ ] No percentage (D23); text from ARB ar/en; tokens only; low-stimulation and high-contrast modes
  - [x] BK-095 layout checks pass; goldens on the 5 devices, ar/en (16 goldens updated 2026-12-09)
  - [ ] Check on the phone (APK) and user approval (2026-12-09, interactive answer: "Not tested yet")
- Intentional differences from the reference: header = C01 greeting (no progress bar, D23); rail D68 B (no "coming soon" rail item); the sign word follows the app language.
- Depends on: BK-095, BK-098

### BK-102 – Lively splash screen (A01)
- Phase: P0 · Batch: TBD · Status: Done – approved on the phone (2026-12-08, interactive question, answer word for word: "BK-100 + BK-102,BK-105,BK-106,BK-107")
- User instruction 2026-12-07 (verbatim): "Se non ci fa perdere stile dell'app, secondo me possiamo già utilizzare la foto com'è, facendo solo che la barra sotto si riempie. Le parti sotto, quelle della parte verbal, giallo eccetera, possono essere anche come delle onde che anche loro stanno riempiendo all'inizio del splash screen. Non riempiendo, stanno muovendo come waves."
- Visual: yes
- Labels: phase:0, type:feature, area:shared, area:design, lang:ar, lang:en
- Story: As a user, I want a lively Benaa splash when the app opens, so that the app feels friendly from the first second.
- Origin: user 2026-12-06 (verbatim): "Dobbiamo tornare anche un attimo indietro per fare lo splash screen, che deve essere anche essa vivace."
- Acceptance criteria:
  - [ ] Native launch screen (Android, iOS) with the brand background colour only, no logo (user 2026-12-07), then a Flutter splash matching the AR-014 reference, portrait on phone (D53)
  - [ ] Short, calm animation [Suggestion]; respects low-stimulation (no animation) and high contrast
  - [ ] Goes to A02 (no session) as in docs/07
  - [ ] Screenshots + compare; final approval on the phone
- Update 2026-12-07, user (verbatim): "appena si apre l'applicativo si vede il logo dell'applicativo per un secondo come splash screen. Questo è sbagliato. Toglilo. [...] questa qua è la schermata che abbiamo utilizzato come splash screen senza il logo, così metti tu il logo per non avere un logo sfocato. Metti il logo che abbiamo nelle stesse dimensioni che avevamo prima e sempre avendo il wave sotto" → native launch screen without logo (also Android 12+ system splash); picture without logo (BK-102_02); provisional logo file drawn at the same place and size.
- Approach (D55): new screen
- Depends on: AR-014, docs/21

### BK-103 – Portrait entry: welcome (A02) and picker (A04), rotation only on entering Skill Building
- Review 2026-12-07, user (verbatim): "le nostre schermate sembrano che hanno tanta negative spaces. Il dimensionamento deve allargare un attimo le nostre cose. Poi il pulsante d'inglese è molto brutto. [...] il logo deve andare un attimo verso il su. Il logo e il font devono essere ancora più grandi [...] il camera e i pulsanti di iniziare ora e fare il login devono andare verso il basso un po' e devono anche essi essere un po' più grandi, anche del font non sono ben centralizzati. Idea, dobbiamo avere pulsanti che vanno con il resto dell'app, non proprio del riferimento. [...] nel secondo stessa cosa, cioè hai tolto il background che ti avevo passato, che era molto figo. Il logo deve essere ancora più grande in alto. Il font dove vuoi andare deve essere più bold. Le card [...] possono essere [...] scorrevole, quindi da fare swapping."
- Rework 1 delivered 2026-12-07 (commit a4fff58, APK 8): screen filled (R6), app buttons (R7), EN square button, picker background back, cards in a carousel with dots.
- Picker cards, user answer 2026-12-07 (verbatim): "Card larghe come reference (Recommended)" – wide card as in the reference, title on the empty side of the picture, no stretched sky; carousel with dots kept; cards bigger to fill the screen (R6).
- Correction 2026-12-07, user (verbatim): "No, le card devono essere le due che erano nel riferimento, poi si scorre verso destra o sinistra, swap, e si trova l'altra, e poi uno spazio sotto per un'altra card." Confirmed layout (answer "Sì, così"): page 1 = the two reference cards stacked («تنمية المهارات», «ولي الأمر»), wide as in the reference; swipe → page 2 = «الأخصائي» on top and free space below for a future card; page dots.
- Phase: P0 · Batch: TBD · Status: Awaiting visual approval (final approval on the phone, APK 9) – rework 2 done 2026-12-07: page 1 = two reference cards, page 2 = «الأخصائي» + free slot – A02 welcome and A04 picker built; «ولي الأمر» and «الأخصائي» open the portrait coming-soon page (A-COMING)
- User instruction 2026-12-07 (verbatim): "Vai, procedi. Le parti sopra e sotto come sempre sono di wave che devono muoversi leggermente."
- Approach A02 (D55): new portrait structure (the landscape layout of BK-095 does not fit); routes, tokens, l10n kept
- Visual: yes
- Labels: phase:0, type:feature, area:shared, area:child, area:parent, lang:ar, lang:en
- Story: As a child or parent, I want to enter the app in portrait and choose Skill Building or Parent, so that the phone rotates only when the games start.
- Origin: user 2026-12-06 (D53, D54).
- Acceptance criteria:
  - [ ] A02 welcome in portrait on phone matching AR-015; "ابدأ الآن" → A04
  - [ ] A04 in portrait with tiles «تنمية المهارات / Skill Building» and «ولي الأمر / Parent» (D54), matching AR-016
  - [ ] «تنمية المهارات» → rotation to landscape and C01; «ولي الأمر» → parent area placeholder (portrait)
  - [ ] Tablet free outside the module (D53)
  - [ ] Screenshots + compare; final approval on the phone
- Approach (D55): to decide at the start of the item
- Depends on: AR-015, AR-016, D53, D54, BK-102

### BK-104 – Screen guidelines and screen inventory
- Phase: P0 · Batch: phone test 2026-12-06 · Status: Done (docs/21, docs/22) – to review by the user
- Visual: no
- Labels: phase:0, type:docs, area:design
- Story: As the product owner, I want written rules and a list of all screens, so that every screen follows the same style and nothing is forgotten.
- Origin: user 2026-12-06 (verbatim): "dobbiamo definire delle regole generali per le schermate [...] adesso definiamo anche tutte le schermate che dobbiamo fare, e queste decisioni, queste informazioni le dobbiamo mettere anche sul repository, dobbiamo seguire da lì."
- Depends on: D53, D54, D55

### BK-105 – Review fixes on splash, welcome and picker (build check 2026-12-08)
- Phase: P0 · Batch: review 2026-12-08 · Status: Done – approved on the phone (2026-12-08, interactive question, answer word for word: "BK-100 + BK-102,BK-105,BK-106,BK-107")
- Visual: yes
- Labels: phase:0, type:bug, area:shared, lang:ar, lang:en
- Story: As a child or parent, I want the first screens to look finished on every phone and tablet and with every font size, so that the app feels reliable from the first second.
- Origin: user 2026-12-08 (verbatim): "sistemi queste cosa, devi mantenere le dimensioni dell'applicativo a seconda anche del cambiamento di schermo, cambiamento di fonte delle varie schermate." Findings from the web build of 2026-12-07 (screenshots compared with the references).
- Acceptance criteria:
  - [x] No labelled grey placeholder while a picture loads (welcome showed "AR-015 welcome_portrait_scene.png"); placeholder only when the file is missing
  - [x] Splash does not open on an empty sky: the bar starts once logo and scene are decoded (at most 2 s); welcome and picker pictures decoded during the splash
  - [x] System font size: text grows at most 1.15×, layout unchanged at 2.0×, nothing pushed off the screen, no word broken (D58)
  - [x] Welcome tagline readable (30 px of the reference scale, semi-bold)
  - [x] Tablets: the sides of the welcome scene melt into the background (no picture edge)
  - [x] Picker: title rays clear of the screen edges
  - [x] No text overlaps another text, a character or a decoration, and no text is cut, on every screen × 5 devices × orientations × ar/en × font 1.0/2.0 (user 2026-12-08: "i testi non devono sovrapporsi")
  - [x] Approved by the user on the phone (2026-12-08)
- Not changed (user decisions): picker page 2 keeps the free slot under «الأخصائي» (BK-103 correction 2026-12-07); on tablets the screens keep the reference proportion centred (R5); the English picker title stays on two lines (one line would need a shorter English text).
- Depends on: BK-102, BK-103, D58

### BK-106 – Status bar hidden on every screen
- Phase: P0 · Batch: review 2026-12-08 · Status: Done – approved on the phone (2026-12-08, interactive question, answer word for word: "BK-100 + BK-102,BK-105,BK-106,BK-107")
- Visual: yes
- Labels: phase:0, type:bug, area:shared
- Story: As a user, I want the app full screen everywhere, so that the content is shown completely.
- Origin: user 2026-12-08 (verbatim): "Il notification bar a volte si vede, questo non dovrebbe essere fatto, quindi deve nascondersi così il contenuto si vede per bene." (D59)
- Acceptance criteria:
  - [x] Status and navigation bars hidden on splash, welcome, picker, coming-soon and child screens (sticky immersive)
  - [x] Hidden again when the app returns to the foreground and 3 s after a swipe showed them
  - [x] Android launch theme without status bar, content beside the camera cutout; iOS status bar hidden
  - [x] Checked on the phone (2026-12-08)
- Depends on: BK-098, D59

### BK-107 – Rename the app from «Benaa» to «Binaa»
- Phase: P2 · Batch: TBD · Status: Done – approved on the phone (2026-12-08, interactive question, answer word for word: "BK-100 + BK-102,BK-105,BK-106,BK-107"); code names and application ID moved to BK-112 (D60)
- Visual: yes
- Labels: type:chore, lang:en
- Story: As the center, I want the app called «Binaa» in Latin letters, so that the name matches how we write it.
- Acceptance criteria:
  - [x] App name under the icon (Android, iOS), web title and English UI texts say «Binaa» (2026-12-08)
  - [x] Scope of code names and application ID as decided in D60: later, before the store release → BK-112
  - [x] Approved by the user on the phone (2026-12-08)
- Note: spelling «Binaa» confirmed by the user on 2026-12-08 (D60). Scope A done; scope B (code names, application ID) open.
- Depends on: D60 (scope)

### BK-108 – Welcome and picker: one logo place, one background, cards come in
- Phase: P2 · Batch: TBD · Status: Done – approved by the user 2026-12-08 ("E preparami l'APK di questo qua, confermato. Anzi, non prepari l'APK, confermalo, pushi")
- Visual: yes
- Labels: type:feature, area:entry, lang:ar, lang:en
- Story: As a parent, I want the picker to look like the welcome screen with only the content changing, so that the app feels calm and connected.
- Acceptance criteria:
  - [x] The logo has the same size and place on the welcome screen and the picker (portrait, every device of the matrix)
  - [x] The picker uses the welcome background and waves; the waves go on without a jump
  - [x] The text under the logo keeps a clear gap (at least 16 dp under the visible logo)
  - [x] Welcome ⇄ picker cross-fade (300 ms); the cards come in one after the other (900 ms), still in low-stimulation mode and with "reduce motion"
  - [x] Arabic and English: the logo, the scene, the buttons, the cards and the dots keep the same place and size (every device, normal and double system text); each text box is as tall as the longest language; the English picker title stays on one line (user 2026-12-08). Only the corner buttons change sides (D46)
  - [x] Screenshots and animation frames approved by the user (2026-12-08)
- Depends on: D62

### BK-109 – "Turn your phone" screen before Skill Building (A-ROTATE)
- Phase: P2 · Batch: TBD · Status: Done – approved by the user 2026-12-08 after the phone test (interactive question, answer: "Approved") – look A chosen by the user 2026-12-08 (D63); voice Laomedeia (ar) and Puck (en), D64
- Visual: yes
- Labels: type:feature, area:entry, area:child, lang:ar, lang:en
- Story: As a child, I want a calm picture that shows me how to turn the phone, so that I know what to do before the games open in landscape.
- Origin: user 2026-12-08 (original message): "una schermata "gira il telefono" prima di entrare in Skill Building (orizzontale, D8). Animazione semplice di un telefono che ruota, frase breve in arabo e inglese dagli ARB, passaggio automatico quando il telefono è in orizzontale, un piccolo pulsante "Continua" se la rotazione è bloccata, mai mostrata sui tablet già in orizzontale, calma anche in modalità bassa stimolazione. Fammi 2–3 esempi come schermate (arabo e inglese, telefono), io scelgo, poi la implementi con test e golden."
- Examples: design/explorations/2026-12-08_rotate_phone/
- Acceptance criteria:
  - [x] Picker «تنمية المهارات» in portrait → A-ROTATE; screen already in landscape (tablets, phone held sideways) → C01 directly, A-ROTATE never shown
  - [x] A phone drawn with the tokens turns a quarter, calm (no flashing, no bounce); one short sentence from the ARB files (ar, en)
  - [x] The orientation is free on A-ROTATE: when the phone is in landscape, C01 opens by itself
  - [x] Small «متابعة / Continue» after 3 s for phones with rotation locked; it opens C01, which turns the app to landscape
  - [x] Back button and system back → picker
  - [x] Low-stimulation mode: slower turn, no wave movement; system "reduce motion": still picture
  - [x] Arabic and English: the same places (as BK-108); no overlap or cut text on the 5 devices, normal and double system text
  - [x] Widget tests (27) and goldens (16: 5 devices portrait × ar/en, low-stimulation, high-contrast, 2 animation frames)
  - [x] Screenshots approved ("Gli screenshot vanno bene"); voices chosen (D64)
  - [x] Final check on the phone (APK 2026-12-08): "Approved"
  - [x] Spoken sentence (user 2026-12-08: "poi la metti anche un audio"), lively voice from the Gemini API, in the app language (D49); sentence and voice chosen by the user from design/explorations/2026-12-08_rotate_phone/voice/
- Voice fix 2026-12-08: the user heard "Say excitedly" at the start of the English clip (the first transcription check had missed it). English generated again with no prefix at all and checked word by word with timestamps; the Arabic clip passed the same check.
- Implementation notes: the voice plays once 0.3 s after the screen opens (not in low-stimulation mode), a tap on the phone plays it again, it stops when the screen goes; files assets/audio/<ar|en>/rotate_phone.mp3 (trimmed, loudness −16 LUFS, checked by transcription); player `just_audio` (new dependency, MIT, local files only), silent in tests.
- Depends on: D8, D53, BK-108, D63, D64

### BK-110 – Boy / girl choice before Skill Building
- Phase: P2 · Batch: TBD · Status: Awaiting visual approval (screenshots, voice «يا بطلة» by ear, check on the phone with the APK) – scope D70 (2026-12-09); D66 decided 2026-12-08 (C)
- Visual: yes
- Labels: type:feature, area:entry, area:child, lang:ar, lang:en
- Story: As a child, I want the app to speak to me as a boy or as a girl, so that the voice feels like it is talking to me.
- Origin: user 2026-12-08 (original message): "Magari anche possiamo mettere un selettore di ragazzo o ragazza anche quando hai fatto andiamo a giocare, si fa 2 moduli tipo ragazza o ragazzo, così si hanno poi quando gli chiede di girare il telefono 2 noti diversi. Metterlo come placeholder per il momento e mettere anche nel backlog"
- Acceptance criteria (D66 C, user 2026-12-08: "C: cards now, profile later (Recommended)"):
  - [x] After «تنمية المهارات» two cards «ولد / Boy» and «بنت / Girl» (text from ARB; layout from AR-019, characters AR-004 boy and AR-018 girl, scene drawn in Flutter per D70), remembered on the device; later the value comes from the child profile
  - [x] Shown each time, the last choice marked (purple frame, tick badge, "selected" for screen readers) – D70 "Every time, last marked"
  - [x] The choice picks the spoken sentence: Arabic «يا بطل» / «يا بطلة» (second Arabic clip, same voice Laomedeia, checked by transcription); on-screen Arabic «أدِر / أديري الهاتف لنبدأ اللعب» (D70 "Text and voice"); English unchanged
  - [x] Stored only on the device (shared_preferences, key benaa.child_gender) until the child profile exists; never logged (CLAUDE.md section 10)
  - [x] Goldens ar/en on the device matrix (24) and widget/layout tests (32)
  - [ ] Screenshots approved by the user; voice approved by ear; check on the phone (APK)
- Implementation notes (2026-12-09): the picker layout is shared (`EntryCardsScreen`), so logo, back button and title sit where they are on the picker (D62); picker goldens unchanged. Back from A-ROTATE now returns to the choice. New dependency `shared_preferences` (BSD-3, flutter.dev, local only). Sheets: design/explorations/2026-12-09_bk110_choice/.
- Depends on: D66, BK-109, D7

### BK-111 – Same sizes on every phone, larger set on tablets (D61 C)
- Phase: P2 · Batch: TBD · Status: Awaiting visual approval
- Visual: yes
- Labels: type:refactor, area:entry, area:design, lang:ar, lang:en
- Story: As a user, I want text, buttons and logo to keep the same size on every phone, so that the app feels the same on a small and a big phone.
- Origin: user 2026-12-08, D61: "C: same size + tablet (Recommended)"
- Acceptance criteria:
  - [x] Portrait screens (welcome A02, picker A04, coming soon A-COMING, rotate A-ROTATE): text, buttons, logo and back button at the sizes of a 393-dp phone on every phone (short side < 600); a narrower phone (360 dp) gets a little less so nothing wraps or is cut; pictures and spaces adapt to the screen. Splash A01 unchanged: it is one picture scaled by height.
  - [x] Tablets (short side ≥ 600): one larger fixed set, ×1.5 the phone sizes (user answer 2026-12-08, interactive question, word for word: "×1.5 (Recommended)"; first version ×1.25)
  - [x] D58 (text at most 1.15×) and the BK-105/BK-108/BK-109 checks still pass on the 5 devices, ar/en, font 1.0/2.0 (691 tests pass; new test test/bk111_fixed_sizes_test.dart)
  - [x] Goldens updated (only the 20 tablet portrait goldens change; phone_small, iphone and landscape unchanged); before/after sheets in design/explorations/2026-12-08_fixed_sizes/
  - [ ] Check on the phone (APK) and user approval (2026-12-08: "Not tested yet"; then "Test with BK-099 APK (Recommended)" – checked with the BK-099 APK)
- Depends on: D61, D58

### BK-112 – Code names and application ID «benaa» → «binaa» before the first store release
- Phase: P2 · Batch: before the first store release · Status: Done (2026-12-22, PR from binaa/bk-112-rename-binaa)
- Visual: no
- Labels: type:chore
- Story: As the center, I want the package names, folders and application ID to say «binaa», so that the store listing and the code match the app name.
- Origin: D60 scope, user 2026-12-08 (interactive question, answer word for word): "Later, before store (Recommended)"
- Acceptance criteria:
  - [x] Package and folder names, `benaa_app`, Android applicationId / iOS bundle ID `com.benaacenter.benaa_app` renamed to `binaa_*`, `binaa_app` and `com.binaacenter.mobile` (ID confirmed by the user, D21)
  - [x] Note in the batch report: the renamed app installs as a new app; test phones remove the old one
  - [x] flutter analyze and all tests pass; CI guards updated
- Depends on: D60, BK-107

### BK-113 – Same style as the references in the whole app (D69)
- Phase: P0 · Batch: TBD · Status: Awaiting visual approval (2026-12-09)
- Visual: yes
- Labels: phase:0, type:feature, area:design, area:child, area:shared, lang:ar, lang:en
- Story: As a child and a parent, I want every screen to look like the approved references, so that the app feels like one product.
- Origin: user 2026-12-09 (verbatim): "Fonts and icons and spaces should also be, and sizes should be also like the reference. This is for the whole application, at least for giving the same style." Answers: D69.
- Acceptance criteria:
  - [x] Tokens: Cairo 800 (ExtraBold) bundled; titles, greetings, rail labels, tile names and buttons use it; body text stays lighter
  - [x] Rail D68 B with icons and labels sized like the reference; simple purple icons with the reference shapes (grid for skills, gift for rewards)
  - [x] Every screen with a reference (splash, welcome, picker, C01, C02, coming soon) checked against it for font, icon size, spacing and sizes; differences fixed or listed
  - [x] Layout checks pass on the 5 devices, ar/en, low-stimulation, high-contrast, text scale; goldens updated; reference vs app sheets
  - [ ] APK; user approval
- Depends on: D69, D68, D61
- Done (2026-12-09): Cairo ExtraBold 800 bundled (instanced from the same variable font) and used for titles, greetings, labels, tile names and buttons; rail icons 34·f and labels 15·f (14·f on phones), grid / drawn rising bars / drawn filled gift; C02 world icons a little larger; coming-soon page on phones sized like the reference (title 48·f, text 18·f, buttons 56·f with large icons, picture as wide as on tablets). Splash already matches. Sheets: design/explorations/2026-12-09_style_match/after_*.png.
- Kept on purpose (earlier user choices): picker logo the same size as on the welcome screen (choice A, 2026-12-08), so the picker cards stay smaller than in the reference – confirmed 2026-12-09 (verbatim): "For what already approved keep it";  rail B (D68) instead of the pills of the C02 reference; world names from the taxonomy.
- Welcome buttons (2026-12-09, interactive answer, verbatim): "Icons like the ref (Recommended)" – arrow on «ابدأ الآن», person on «سجّل دخولك», label still in the middle of the pill; replaces the text-only choice V3.
- Welcome buttons, correction (2026-12-09, user, verbatim): "Why did you regenerate it with icons on the welcome screen?" then interactive answer "Text only, like before (V3)" – icons removed again; V3 stays.
- User approval: "Not tested yet" (2026-12-09).

### BK-114 – Supabase CI job: database version the CLI accepts
- Phase: P2 · Batch: 2026-12-19 parallel sessions · Status: Done (PR #3, merged 2026-12-19)
- Visual: no
- Labels: type:chore, area:backend, area:ci
- Story: As the team, we want the backend-supabase CI job to start the local database again, so that schema and RLS tests run on every change.
- Origin: CI of PR #1 (2026-12-09): `supabase db start` fails with "Failed reading config: Invalid db.major_version: 16" (backend/supabase/config.toml, line 19), also on main at b1b8af0. User answer (2026-12-09, interactive question, word for word): "New backlog item (Recommended)".
- Acceptance criteria:
  - [x] The user chooses: pin the Supabase CLI version in the workflow, or move the local database to a version the CLI supports
  - [x] backend-supabase job green (PR #3, #4 and #5 after merging main); schema and RLS tests still pass
- User choice (2026-12-19, interactive questions, word for word): PostgreSQL version → "17 (Recommended)"; backend job image → "Sì, allinea (Recommended)"; CLI version → "Fissa a 3.7.0 (Recommended)". Recorded as D76.
- Cause: the Supabase CLI accepts `db.major_version` 15 or 17 only; there were never PostgreSQL 16 images. Changes: `backend/supabase/config.toml` 16 → 17, `backend` job image `postgres:17`, `supabase/setup-cli` pinned to 3.7.0.
- Next step: remove `continue-on-error` from the `backend-supabase` job once it is green on main.
- Depends on: D1, D7

### BK-115 – Content validator: budgets, TTS flag, manifests, version bump
- Phase: P3 · Batch: 2026-12-21 G3 block · Status: Done (PR #20, 2026-12-21; budget 2 MiB decided in D79 on 2026-12-22)
- Visual: no
- Labels: phase:3, type:feature, area:engine, scope:mvp
- Story: As a content author, I want the validator to also check asset budgets, TTS use, manifests and version bumps, so that published content meets NFR-PERF-05, NFR-CONT-04 and docs/17 §9.1.
- Origin: open points of BK-053 (PR #4, 2026-12-19).
- Acceptance criteria:
  - [x] Asset budget per activity once measured (docs/17 §6.2)
  - [x] TTS audio only with review.status = draft, once the audio manifest has the flag
  - [x] Manifest complete (origin, licence, aiGenerated, audioOrigin, sha256 matches)
  - [x] version incremented when an activity or content set changed compared with main
- Progress (2026-12-21, PR #20): `content/manifest.json` (61 files; `tool/content/manifest.py` fills bytes, sha256 and picture size, keeps origin, licence, aiGenerated, audioOrigin; pictures Codex CLI AR-028 – AR-034, the 9 instruction mp3 Gemini TTS, D64). Validator: manifest complete and true, TTS only in draft, budget per activity (largest today 1,001,002 bytes: the eight activities with all 36 CS-OBJECTS-01 pictures; limit 2 MiB, D79), version bump with `--base` (CI: `origin/<base>` on pull requests, `HEAD~1` on main). 161 validator tests.
- Depends on: BK-053, BK-061, D18

### BK-116 – Odd one out with different members of a kind (real objects)
- Phase: P3 · Batch: 2026-12-21 sound, odd, WebP (PR) · Status: Awaiting visual approval (final test)
- Visual: yes
- Labels: phase:3, type:feature, area:engine, lang:ar, lang:en, needs-specialist-review, scope:mvp
- Story: As a specialist, I want the members of an odd-one-out trial to be different items of the same kind (three vehicles + one food), so that the game trains classification and not only visual sameness.
- Origin: BK-061 screenshots (2026-12-19): ACT-ODD_OBJECT-0001 shows three identical buses and a cheese, because ENG.ODD_ONE_OUT repeats one member item (right for the shapes).
- Acceptance criteria:
  - [x] New engine parameter (e.g. `members: "same" | "distinct"`), default as today; in the validator's `ENGINES` in the same PR
  - [x] ACT-ODD_OBJECT-0001 uses distinct members; contract tests and goldens
- Done (PR binaa/bk-056-116-117-sound-odd-webp, 2026-12-21): user answer "Esistente + 1 nuova (Recommended)". `members: "distinct"` picks different items of one basis value (no value twice in a row, no odd item twice in a row); ACT-ODD_OBJECT-0001 (three of a kind + one of another kind) and the new ACT-ODD_OBJECT-0002 (basis `group` within food: fruits vs other food, D2) in the demo list; shapes keep `same`. Dart and validator tests; goldens regenerated on Linux.
- Depends on: BK-055, BK-061, D6

### BK-117 – Smaller content pictures in the app
- Phase: P3 · Batch: 2026-12-21 sound, odd, WebP (PR) · Status: Done
- Visual: no
- Labels: phase:3, type:chore, area:engine, scope:mvp
- Story: As a family with a small phone, I want a smaller app, so that it installs and updates quickly.
- Origin: BK-061 (2026-12-19): 60 content pictures at 1024 px PNG are about 50 MB; the cards show them at most about 300 px.
- Acceptance criteria:
  - [x] Bundle pictures at 512 px (WebP or PNG), originals kept outside the app; asset budget of BK-115 (the budget check itself stays in BK-115)
  - [x] Goldens unchanged or regenerated on Linux
- Done (PR binaa/bk-056-116-117-sound-odd-webp, 2026-12-21): user answer "WebP 512 px (Recommended)". 52 pictures converted with ffmpeg (lanczos, quality 90, alpha kept): `content/shared/images` 45 MB → 1.7 MB (same in the app and dashboard copies); 1024 px originals moved to `design/originals/content-images/` (not bundled).
- Depends on: BK-061, BK-115

### BK-118 – "New home results" window configurable per center (D78)
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – built in PR #14
- Visual: yes
- Labels: phase:4, type:feature, area:dashboard, lang:ar, lang:en, scope:mvp
- Story: As a center admin, I want to choose whether the specialist home counts new home results since the last review or over the last 7 days, so that the ready-for-review list fits how our center works.
- Acceptance criteria:
  - [ ] Center setting (W11) with the two options; default "since the last review mark"
  - [ ] `specialist_home` reads the setting; SQL test for both modes
  - [ ] Change audited
- Depends on: BK-073, D78

### BK-119 – Voices of the content: sound–picture words and the missing instructions
- Phase: P3 · Batch: TBD (a later chat, user: "in una chat futura faremo tutte le voci") · Status: In progress – 158 clips (PR #33) and the 36 picture words with their game (PR binaa/bk-119-picture-words), 2026-12-22; open: the story, recorded voices, listening by a person
- Visual: no
- Labels: phase:3, type:content, area:engine, lang:ar, lang:en, needs-specialist-review, scope:mvp
- Story: As a child who cannot read, I want to hear every word and instruction, so that I can play the games on my own.
- Origin: BK-056 (2026-12-21): the engine is ready but has no recorded words; memory, emotions and the BK-061 activities have no instruction voice either.
- Acceptance criteria:
  - [ ] Draft TTS (D18) with GEMINI_API_KEY from the environment, never in a file: the 36 CS-OBJECTS-01 words in Egyptian Arabic and English and the ENG.SOUND_PICTURE instruction (boy, girl, English) from `design/explorations/2026-12-21_bk056_words/` (`generate.py`, `check.py`, text by Codex CLI)
  - [x] Every clip checked with the phonetic transcription (L23) and its duration; demo activities ACT-SOUND_WORD-0001/0002 in the app. The `audio` paths are in a new set CS-WORDS-01, not in CS-OBJECTS-01: draft voices there would block the approval of every game that uses the pictures (D18)
  - [ ] Instruction voices for the activities that have none yet (memory, emotions, BK-061 slice, ACT-ODD_OBJECT-0002)
  - [ ] Recorded voice before release (D18)
  - [ ] In a cloud session with `GEMINI_API_KEY` (user, 2026-12-22: "LE VOCE LI FACCIAMO DAL CLOUD ENV"): 158 clips, texts and steps in `design/explorations/2026-12-22_question_voices/`
  - [ ] The 80 question words declared by BK-121 (`promptAudio`, paths `content/<ar|en>/audio/words/`): `python3 tool/content/validate.py` lists the missing ones. Record them after BK-125 has corrected the Arabic texts. Then add the two `audio/words/` folders to `apps/binaa_app/pubspec.yaml` and bundle again; the hidden games come back by themselves
  - [x] Story (ENG.STORY): voices for its pages and questions, read page by page (BK-134)
- Depends on: BK-056, BK-061, BK-125, D6, D18

### BK-120 – Taxonomy and engines in the database; upload of published bundles
- Phase: P3 · Batch: TBD · Status: In progress – built and tested in CI without a project (2026-12-22, PR from binaa/bk-120-taxonomy-upload); open: the real upload, which needs the Supabase project, its secrets and an approved activity
- Visual: no
- Labels: phase:3, type:feature, area:backend, scope:mvp
- Story: As the product owner, I want the backend to know every domain, skill and engine of the repository and to store the bundle files, so that an approved activity can be published to the real project.
- Origin: BK-060 (PR #20, 2026-12-21): the seed has only domains COG and LAN, three skills and two engines, so `import_content_bundle` refuses most repository activities; the bundle files are written by hash but not uploaded.
- Acceptance criteria:
  - [x] Domains and skills from `docs/03-skill-taxonomy.md`, engines and eligible skills from `ENGINES` in `tool/content/validate.py`, in a migration or a sync script, with a test that they match
  - [ ] `publish.py` (or a CI job / Edge Function) uploads `storage/global/<sha256>.<ext>` to the `content-media` bucket and calls `import_content_bundle`
  - [x] `import_content_bundle` also checks that the engine accepts the primary skill (`engine_skills`)
- Depends on: BK-060, D7

### BK-121 – UX review: child area
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test)
- Visual: yes
- Labels: phase:4, type:feature, area:child, lang:ar, lang:en, scope:mvp
- Story: As a child who cannot read, I want to hear what is asked, stop when I need to and see calm, clear screens, so that I can play without an adult explaining every step.
- Origin: UI/UX review 2026-12-22 (D80), findings U01, U04, U05, U06, U14, U19
- Acceptance criteria:
  - [x] U01 every question that depends on a word has its own voice key; without its clip the activity is not offered to a child playing alone
  - [x] U04 the character never points at an answer card
  - [x] U05 leaving a game needs no adult; adult areas still do
  - [x] U06 calm mode is calm on every child screen
  - [x] U14 worlds with games come first
  - [x] U19 large rewards and progress that can be read without numbers
- Depends on: D80, BK-119 (voices)

### BK-122 – UX review: draft games
- Phase: P3 · Batch: TBD · Status: Awaiting visual approval (final test)
- Visual: yes
- Labels: phase:3, type:bug, area:engine, needs-specialist-review, scope:mvp
- Story: As a child, I want games whose pictures match what is asked, so that I can solve them by looking.
- Origin: UI/UX review 2026-12-22 (D80), findings U02, U03, U07, U08, U16, U17, U22
- Acceptance criteria:
  - [x] U02 line and maze are drawn, with a test that fails on an empty board
  - [x] U03 puzzle pieces show their own part
  - [x] U07 objects are large enough and touch areas do not overlap
  - [x] U08 "what would you do" has a picture for each answer
  - [x] U16, U17, U22 fixed
- Depends on: D80, D6

### BK-123 – UX review: adult pages of the app
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test)
- Visual: yes
- Labels: phase:4, type:feature, area:parent, area:specialist, lang:ar, lang:en, scope:mvp
- Story: As a parent, I want pages that are easy to read and hard to get wrong, so that I trust the app with my child's results.
- Origin: UI/UX review 2026-12-22 (D80), findings U09, U13, U15, U18 (app), U20, U23, U24
- Acceptance criteria:
  - [x] U09 the safe choice is the main button at sign-out
  - [x] U13 adult pages work at 200% text
  - [x] U15 menu and new messages visible on the first screen of the parent home
  - [x] U18 no real consent while the legal text is a placeholder
  - [x] U20, U23, U24 fixed
- Depends on: D80, D7

### BK-124 – UX review: dashboard
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test)
- Visual: yes
- Labels: phase:4, type:feature, area:dashboard, lang:ar, lang:en, scope:mvp
- Story: As a specialist, I want names instead of codes and an activity builder without code, so that I can work without a technical person.
- Origin: UI/UX review 2026-12-22 (D80), findings U10, U11, U18 (dashboard), U21
- Acceptance criteria:
  - [ ] U10 names of skills, games and events in the chosen language, also in the printed report
  - [ ] U11 no programming text in the activity builder
  - [ ] U18 no internal notes on the pages
  - [ ] U21 text sizes and contrast at the project minimum
- Depends on: D80

### BK-125 – UX review: one Arabic wording
- Phase: P3 · Batch: TBD · Status: Awaiting visual approval (final test) – reading by an Arabic editor open
- Visual: yes
- Labels: phase:3, type:content, lang:ar, needs-specialist-review, scope:mvp
- Story: As a child or parent, I want the same correct Arabic words everywhere, so that I am not confused.
- Origin: UI/UX review 2026-12-22 (D80), finding U12
- Acceptance criteria:
  - [x] Style rule written (`docs/21-screen-guidelines.md`, "Arabic wording"): Modern Standard Arabic on screen (D64), Egyptian Arabic voices (D18, D49), plain Egyptian advice for parents (docs/02)
  - [x] One word for "touch"; hamza corrected; app and content texts checked in one pass
  - [ ] Dashboard texts checked
  - [ ] Read by an Arabic editor before release
- Depends on: BK-121, BK-122, BK-123, BK-124


### BK-126 – Feedback voices without the spoken instruction
- Phase: P3 · Batch: TBD · Status: Done – the user heard the voices (2026-12-22: "Le voci sono molto buoni")
- Visual: no
- Labels: phase:3, type:bug, area:child, lang:ar, lang:en, scope:mvp
- Story: As a child, I want to hear only "well done", so that the voice makes sense.
- Origin: user, 2026-12-22; `docs/23-critica-app.md`, C01–C03
- Acceptance criteria:
  - [x] The eight clips with the spoken instruction replaced (one cut by hand)
  - [x] A test fails when a clip is much longer than its text
  - [x] The next question waits for the end of the sentence, at most 4 seconds
  - [x] More than one sentence for "well done" and "try again" in each language
- Depends on: BK-119, D18

### BK-127 – More games, a daily session and continuous play
- Phase: P3 · Batch: TBD · Status: Awaiting visual approval (final test)
- Visual: yes
- Labels: phase:3, type:feature, area:child, lang:ar, lang:en, needs-specialist-review, scope:mvp
- Story: As a child, I want different games that follow each other, so that I keep playing with pleasure.
- Origin: user, 2026-12-22; `docs/23-critica-app.md`, C04–C09
- Acceptance criteria:
  - [x] 19 games built in BK-084 and BK-085 offered in the app; 15 new variants; every world has games
  - [x] Daily session of five games from five worlds, other games each day **[Assumption – pending D6]** (number of games)
  - [x] One tap to the next game, with its picture; the last game offers only the way back
  - [x] Way to the next sticker on the end screen
  - [x] Game boards use the full height
  - [ ] All activities approved by a specialist (D6)
- Depends on: BK-084, BK-085, D6, D23, D24

### BK-128 – Parent area: today, past weeks, ideas
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test)
- Visual: yes
- Labels: phase:4, type:feature, area:parent, lang:ar, lang:en, needs-specialist-review, scope:mvp
- Story: As a parent, I want to know what to do today and how to play with my child, so that the app helps me at home.
- Origin: user, 2026-12-22; `docs/23-critica-app.md`, C10–C12; FR-PA-10
- Acceptance criteria:
  - [x] Home: activities open today with one action each; days and worlds of the week; idea of the day
  - [x] Page P07 with the off-screen ideas and general tips for all nine worlds
  - [x] Progress: up to eight past weeks, done / not done only
  - [x] No results of trials, percentages or rows of days (FR-PA-08, D23, D26)
  - [ ] Ideas approved by a specialist (D6)
- Depends on: BK-075, BK-077, BK-090, D23, D26

### BK-129 – Difficulty that follows the child
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – thresholds [Assumption – pending D6]
- Visual: yes
- Labels: phase:4, type:feature, area:child, needs-specialist-review
- Story: As a child, I want games that are neither too easy nor too hard, so that I succeed and learn.
- Origin: user, 2026-12-22; `docs/23-critica-app.md`, C20
- Acceptance criteria:
  - [ ] Rules and limits written by the clinical owner
  - [ ] The next game or level follows the last results; a specialist's plan always wins
  - [ ] The child never sees a level going down
- Depends on: D6, BK-089

### BK-130 – Games with new mechanics
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – drafts (D6, D29)
- Visual: yes
- Labels: phase:5, type:feature, area:child, needs-specialist-review
- Story: As a child, I want games that feel different from each other, so that I do not get bored.
- Origin: user, 2026-12-22; `docs/23-critica-app.md`, C21
- Acceptance criteria:
  - [ ] At least three new mechanics chosen with the user (colour, build, bubbles, rhythm, dress up, cook in steps) [Suggestion]
  - [ ] Data-driven engine, low-stimulation mode and tests for each
- Depends on: D6, BK-129

### BK-131 – More content: at least five games per world
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – drafts (D6)
- Visual: yes
- Labels: phase:4, type:content, area:child, lang:ar, lang:en, needs-specialist-review
- Story: As a child, I want new pictures and words, so that I do not see the same ones every week.
- Origin: user, 2026-12-22; `docs/23-critica-app.md`, C22, C27, C29
- Acceptance criteria:
  - [ ] Sounds, Independence, Feelings, Learning, Focus, Movement and Speech have at least five games
  - [ ] New picture sets (body, home, school, food, jobs, nature), generated with Codex CLI (D73)
  - [ ] Own card picture for the path games
- Depends on: BK-061, BK-119, D73

### BK-132 – Soft game sounds and a character that moves
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – sounds not yet heard by a person
- Visual: yes
- Labels: phase:4, type:feature, area:child
- Story: As a child, I want the game to answer my touch, so that it feels alive.
- Origin: user, 2026-12-22; `docs/23-critica-app.md`, C23, C24
- Acceptance criteria:
  - [ ] Sounds for touch, match and end, own setting, off in low-stimulation mode
  - [ ] Short character animations, still in low-stimulation mode
- Depends on: D73

### BK-133 – A place for the stickers
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test)
- Visual: yes
- Labels: phase:5, type:feature, area:child
- Story: As a child, I want to use what I win, so that I look forward to the next game.
- Origin: user, 2026-12-22; `docs/23-critica-app.md`, C25
- Acceptance criteria:
  - [ ] Album or room to decorate, no coins, no shop (D24)
  - [ ] More stickers after the first six
- Depends on: D24

### BK-134 – Voices: human recordings, story pages, remaining clips
- Phase: P4 · Batch: TBD · Status: In progress – every word of every game has a draft voice (2026-12-23); open: listening by a person, human recordings with D18
- Visual: no
- Labels: phase:4, type:content, lang:ar, lang:en, needs-specialist-review
- Story: As a child, I want a warm, natural voice, so that I like listening.
- Origin: user, 2026-12-22; `docs/23-critica-app.md`, C26, C28
- Acceptance criteria:
  - [x] English `praise_3` and Arabic `instr_odd_one_out_girl` generated again
  - [x] Story pages recorded and read by the game; the story is offered
  - [x] The 108 clips named by the newer games generated and checked by transcription
  - [ ] Every clip heard by a person
  - [ ] Human voices before release (D18)
- Depends on: BK-126, D18

### BK-135 – At least 30 ideas without a screen
- Phase: P4 · Batch: TBD · Status: Awaiting visual approval (final test) – 37 ideas, drafts (D6)
- Visual: yes
- Labels: phase:4, type:content, area:parent, lang:ar, lang:en, needs-specialist-review
- Story: As a parent, I want many simple ideas, so that I do not read the same one every week.
- Origin: user, 2026-12-22; `docs/23-critica-app.md`, C41, C45
- Acceptance criteria:
  - [ ] 30 ideas over the nine worlds, approved by a specialist
  - [ ] Pictures in steps or short videos made by the Center
- Depends on: BK-090, D6

### BK-136 – Parent: how it went, what a game is for, reminder
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – D82; reminder not tried on a device
- Visual: yes
- Labels: phase:5, type:feature, area:parent, area:specialist, lang:ar, lang:en
- Story: As a parent, I want to say how it went and know what each game trains, so that the specialist and I work together.
- Origin: user, 2026-12-22; `docs/23-critica-app.md`, C42–C44
- Acceptance criteria:
  - [ ] Ready answers after a home activity, visible to the specialist (user decides, new data about the child)
  - [ ] "What it is for" for every game
  - [ ] Optional reminder at a chosen time, no rows of days (D23)
- Depends on: D7, D23, BK-128

### BK-137 – Server jobs for the files of the communication module
- Phase: P5 · Batch: TBD · Status: Blocked – D7 picks the hosting
- Visual: no
- Labels: type:feature, area:backend
- Story: As a center, I want files that were withdrawn or are older than the retention time removed from the server, so that no child data stays longer than allowed.
- Acceptance criteria:
  - [ ] A storage cleanup job removes the files of withdrawn, expired and unfinished uploads
  - [ ] The deletion of a child also covers the `comm_*` tables and their files (security review G12)
  - [ ] Upload, signed link and storage policies are tried on a real Supabase project
- Depends on: BK-030, D7

### BK-138 – Animals and birds: food, homes, differences
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – drafts (D6); pictures AR-039 and recordings (BK-134) done
- Visual: yes
- Labels: type:content, area:content, area:child, lang:ar, lang:en
- Story: As a child, I want games about what animals and birds eat, where they live and how they differ, so that I know the world around me.
- Source: user, 2026-12-22 (Arabic text word for word in `USER_INPUT.md`)
- Engines [Suggestion]: existing ones – match related, category sort, odd one out. No new code expected.
- Acceptance criteria:
  - [ ] Food of pets (الحيوانات الأليفة) and food of predators (الحيوانات المفترسة): match the animal with its food
  - [ ] Where pets live and where predators live: match and sort
  - [ ] Birds and their food
  - [ ] Differences between animals: pet or predator, and other visible differences
  - [ ] Differences between birds, and between birds and animals: sort and odd one out
  - [ ] New pictures through an asset request (Codex CLI, D73), Egyptian Arabic and English recordings, several levels of difficulty, draft until the specialist review
- Depends on: BK-058, BK-059, D6

### BK-139 – Body parts of animals and birds
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – drafts (D6); pictures AR-039 and recordings (BK-134) done
- Visual: yes
- Labels: type:content, area:content, area:child, lang:ar, lang:en
- Story: As a child, I want to name and place the parts of an animal and of a bird, so that I look at the whole and its parts.
- Source: user, 2026-12-22 (Arabic text word for word in `USER_INPUT.md`)
- Engines [Suggestion]: existing ones – missing part, build in steps, listen and touch. No new code expected.
- Acceptance criteria:
  - [ ] Parts of the body of animals (head, ears, legs, tail…)
  - [ ] Parts of the body of birds (beak, wings, feathers, legs…)
  - [ ] Find the missing part, build the animal or bird from its parts, touch the part you hear
  - [ ] New pictures through an asset request (Codex CLI, D73), Egyptian Arabic and English recordings, several levels of difficulty, draft until the specialist review
- Depends on: BK-130, D6

### BK-140 – Transport: parts and where it moves
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – drafts (D6); pictures AR-040 and recordings (BK-134) done
- Visual: yes
- Labels: type:content, area:content, area:child, lang:ar, lang:en
- Story: As a child, I want to know the parts of vehicles and where each one moves, so that I understand the street around me.
- Source: user, 2026-12-22 (Arabic text word for word in `USER_INPUT.md`)
- Engines [Suggestion]: existing ones – missing part, build in steps, category sort, match related. No new code expected.
- Acceptance criteria:
  - [ ] Parts of vehicles (wheel, door, steering wheel, wing, sail…)
  - [ ] Where each one moves: road, rails, water, air: sort and match
  - [ ] New pictures through an asset request (Codex CLI, D73), Egyptian Arabic and English recordings, several levels of difficulty, draft until the specialist review
- Depends on: BK-130, D6

### BK-141 – Things that belong together and where things come from
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – drafts (D6); pictures AR-040 and recordings (BK-134) done
- Visual: yes
- Labels: type:content, area:content, area:child, lang:ar, lang:en
- Story: As a child, I want to connect two things that belong together, so that I learn relations.
- Source: user, 2026-12-22 (Arabic text word for word in `USER_INPUT.md`)
- Engines [Suggestion]: existing ones – match related, memory cards with related pairs. No new code expected.
- Acceptance criteria:
  - [ ] Where things come from: hen and egg, cow and milk, bee and honey
  - [ ] Things used together: charger and mobile phone, remote control and television, pen and notebook
  - [ ] More pairs of both kinds proposed for the specialist review
  - [ ] New pictures through an asset request (Codex CLI, D73), Egyptian Arabic and English recordings, several levels of difficulty, draft until the specialist review
- Depends on: BK-058, D6

### BK-142 – The home: names, functions, rooms, electrical devices
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test) – drafts (D6); pictures AR-040 and recordings (BK-134) done
- Visual: yes
- Labels: type:content, area:content, area:child, lang:ar, lang:en
- Story: As a child, I want to know the things of my home, what each is for and which room it is in, so that I become more independent.
- Source: user, 2026-12-22 (Arabic text word for word in `USER_INPUT.md`)
- Engines [Suggestion]: existing ones – object function, category sort, match related, sounds with pictures. No new code expected.
- Acceptance criteria:
  - [ ] Names of things and what each one is for
  - [ ] Contents of the home and the function of each thing
  - [ ] Contents of the bathroom and their functions
  - [ ] Contents of each room; "which room is this in?"
  - [ ] Electrical devices sorted from things that are not electrical, with a safety word reviewed by the specialist
  - [ ] New pictures through an asset request (Codex CLI, D73), Egyptian Arabic and English recordings, several levels of difficulty, draft until the specialist review
- Depends on: BK-059, D6

### BK-143 – Large worlds: games grouped by topic
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test)
- Visual: yes
- Labels: type:feature, area:child, lang:ar, lang:en
- Story: As a child, I want to find a game quickly in a world with many games, so that I am not lost in a long row.
- Why: with BK-138 – BK-142 the world "Thinking" has more than 40 games, about 15 screens of sideways scrolling on a small phone.
- Acceptance criteria:
  - [x] Topics with a picture (animals, birds, transport, home, colours…) lead to a few games each; no more than two steps to a game
  - [ ] Cards are built only when they are visible; opening time measured on a cheap phone (cards done; the time on a real phone is still to be measured)
  - [x] Phone and tablet, ar and en, calm mode
- Depends on: BK-131

### BK-144 – Administrators answer families
- Phase: P5 · Batch: TBD · Status: Awaiting visual approval (final test)
- Visual: yes
- Labels: type:feature, area:dashboard, area:parent, area:backend, lang:ar, lang:en
- Story: As an administrator, I want to answer a family myself when the specialist is absent, so that no family waits.
- Acceptance criteria:
  - [x] An administrator writes in the conversation of any child of the center (D83); opening it still asks for a purpose and is recorded (D41)
  - [x] The family sees that the answer comes from the administration, and the page says who may read and answer
  - [x] The specialist sees the answer in the same conversation
  - [x] Another center, an unassigned specialist and a child without consent stay closed (negative tests)
- Depends on: BK-030, D83

### BK-145 – The start of a game: voice, pause, demonstration (group A)
- Phase: P5 · Batch: TBD · Status: Done – to be heard on a real phone at the final test
- Visual: no
- Labels: type:bug, area:child, lang:ar, lang:en
- Story: As a child, I want to hear what to do when a game starts or goes on, so that I can play alone.
- Source: `docs/24-critica-indipendente.md`; approved by the user 2026-12-23
- Acceptance criteria:
  - [x] C66: a game opened from the daily session says its question
  - [x] C68: after a pause the question is said again
  - [x] C70: "watch and repeat" lights up only when the voice has finished; nothing runs behind the pause panel
  - [x] C103: a locked phone or another app pauses the game and its voice
  - [ ] Heard on a real phone (final test)
- Depends on: BK-065, BK-126

### BK-146 – Right answers and clear questions (group B)
- Phase: P5 · Status: Awaiting visual approval (final test)
- Visual: yes
- Labels: type:bug, type:content, area:content, lang:ar, lang:en
- Story: As a child, I want every right answer to be accepted and every question to have one answer, so that I am not told "try again" when I am right.
- Source: `docs/24-critica-indipendente.md`; approved by the user 2026-12-23
- Acceptance criteria:
  - [x] C69: both correct word orders of an Arabic sentence are accepted
  - [x] C79, C80: no two cards that could both be right (odd food, birds and animals, washing hands)
  - [x] C81: washing hands may start with wetting the hands
  - [x] C82: each sorting and matching game says its own rule
  - [x] C87: the bubbles show a patch of colour, not two shapes
  - [x] C96, C97: categories that do not overlap; Arabic and English titles say the same
  - [x] New recordings (BK-134); draft until the specialist review
- Notes:
  - Verb first is right only on the Arabic screen: in English "drinks the girl milk" stays wrong. The orders are to be confirmed by a person who knows Arabic well (D6).
  - 46 recordings (23 rules, Arabic and English), checked by transcription, not yet heard by a person: `design/explorations/2026-12-23_rule_voices/`. One Arabic clip for boy and girl: the rule is a question without a command.
  - MATCH_RELATED-0001 and 0204 keep the general sentence: their pairs mix several relations.
  - The cat left "tame or predator" (it is both); it stays in the other games.
- Depends on: BK-134, D6

### BK-147 – What the parent chooses reaches the child (group C)
- Phase: P5 · Status: Awaiting visual approval (final test)
- Visual: yes
- Labels: type:bug, area:parent, area:child, lang:ar, lang:en
- Story: As a parent, I want my choices to work in the child's games, so that I can trust the page.
- Source: `docs/24-critica-indipendente.md`; approved by the user 2026-12-23
- Acceptance criteria:
  - [x] C71: "play now" opens that game for that child
  - [x] C72: calm, contrast and sound chosen for a child apply to that child's games, demo child included
  - [x] C74, C75: girl → picture and greeting «يا بطلة»; no boy / girl question when the child is known (D66)
  - [x] C93, C94: the parent pages of a girl show the girl and address her correctly
  - [x] C98: tips and game pages in simple Standard Arabic (D84)
- Notes:
  - Boy or girl is asked the first time for a child, then remembered for that child on this device; the parent can change it in the child's settings. The center does not store it (D86). On a specialist's tablet and for the demo child of the picker it is asked every time, as before (D70).
  - The painted scene of the home shows the boy: until AR-041 the girl stands in the drawn scene of the choice screen.
  - Settings of a child with a real account were already applied from its plan; only the fictional children lost them. Not tried with real accounts (D7).
- Depends on: BK-110, BK-066, D66, D84

### BK-148 – Gestures, help and visible answers (group D)
- Phase: P5 · Status: Awaiting visual approval (final test)
- Visual: yes
- Labels: type:bug, area:child, lang:ar, lang:en
- Story: As a child, I want the game to answer what my finger does, so that I understand it.
- Source: `docs/24-critica-indipendente.md`; approved by the user 2026-12-23
- Acceptance criteria:
  - [x] C67: the maze takes dragging and tapping
  - [x] C76: the right piece moves into its place
  - [x] C78: every help step shows more than the one before
  - [x] C86: colouring shows which part to look at again
  - [x] C99: differences do not look like one moved thing
- Notes:
  - A tap on a farther cell of the same open corridor also moves the character; a tap on the goal from elsewhere does not (the child finds the way).
  - A test opens every activity of the child app and checks that help steps 2, 3 and 4 each change the picture (step 1 is the voice). It also found and led to a fix in "build the picture". The gap engines (D29) are not checked: they are not in the app.
- Depends on: –

### BK-149 – Readable on a small phone (group E)
- Phase: P5 · Status: Awaiting visual approval (final test)
- Visual: yes
- Labels: type:bug, area:child, lang:ar, lang:en
- Story: As a child, I want pictures and words big enough to see, so that I can play on a phone.
- Source: `docs/24-critica-indipendente.md`; approved by the user 2026-12-23
- Acceptance criteria:
  - [x] C77: story and "what is missing" use the room of the screen
  - [x] C83, C95: games of one world have different pictures and names
  - [x] C84, C85: pieces and small pictures large enough at 360 × 800
  - [x] C91, C92, C100: labels, garden button and list edges
  - [x] C101: limit 1.15 of the enlarged text on child screens kept (D85, decided 2026-12-23)
- Notes:
  - Pictures are cut without the empty 10% edge that the asset style asks for, so no picture had to be made again. The submarine is no longer cut into quarters: one of them was almost empty.
  - Six cards to match, or the things to look for, stand in two rows or columns where that makes them larger. Three things to count stand as two and one.
  - The two "Memory game" are now "Animal memory" / ذاكرة الحيوانات and "Shape memory" / ذاكرة الأشكال; the words are drafts for the specialist (D6).
  - In the small maze on a 360 × 800 phone a cell stays about 47 dp: the rabbit fills it now, the maze itself is not smaller or simpler.
- Depends on: –

### BK-150 – Specialist and dashboard (group F)
- Phase: P5 · Status: Awaiting visual approval (final test)
- Visual: yes
- Labels: type:bug, area:dashboard, area:specialist, lang:ar, lang:en
- Story: As a specialist, I want the pages to be complete and readable, so that I lose no time.
- Source: `docs/24-critica-indipendente.md`; approved by the user 2026-12-23
- Acceptance criteria:
  - [x] C73: the library of the test data has every game
  - [ ] C73: real publishing checked when the server is active (D7)
  - [x] C88: dates and column titles are not cut
  - [x] C89: Enter signs in
  - [x] C90: the first sign-in says that a code is to be chosen
  - [x] C102: no fixed direction in `web/index.html`; the regions lie on their buttons (Chromium)
  - [ ] C102: checked with a real screen reader (final test)
- Notes:
  - The demo library is written by `tool/bundle_content.py` from `content/` (`demo_library.g.dart`), so it follows new games; a test compares the two. The four games of the draft engines (D29) are not offered, as in the child app.
  - New server function `has_staff_pin` (yes or no, only for the caller's own PIN, not counted as a try; D42 unchanged). When the server cannot answer, the PIN is asked for as before.
  - Measured in Chromium at 1280 × 800: with `dir="rtl"` all 6 regions of the sign-in page were 376 px (or, for the language button, 97 px) away and 2 lay outside the page; now all are in place, also on the specialist home in Arabic and English.
- Depends on: D7
