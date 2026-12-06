# Backlog

GitHub-ready issues. IDs are never reused. Status values: To do | In progress | Awaiting visual approval | Done | Blocked.

## Batch 01 – Phase 0

### BK-001 – Repository structure
- Phase: P0 · Batch: 01 · Status: Done
- Visual: no
- Labels: phase:0, type:docs
- Story: As the orchestrator, I want repository folders per plan, adapted to D10, each with a README, so that the repository is ready for the next batches.
- Acceptance criteria:
  - [x] apps/benaa_app, apps/dashboard, packages/*, backend, content, design, assets, docs/decisions exist with READMEs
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
- Phase: P1 · Batch: 05 · Status: In progress
- Visual: no
- Labels: phase:1, type:docs
- Story: As the product owner, I want epics and stories in BACKLOG.md, so that development can be planned.
- Acceptance criteria:
  - [ ] `docs/13-epics-user-stories.md` written in Markdown
  - [ ] Epics documented; stories added to BACKLOG.md with new BK IDs
  - [ ] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: BK-017

### BK-023 – MVP scope
- Phase: P1 · Batch: 05 · Status: In progress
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
- Phase: P1 · Batch: 05 · Status: In progress
- Visual: no
- Labels: phase:1, type:docs
- Story: As the product owner, I want a roadmap, so that I can plan resources.
- Acceptance criteria:
  - [ ] `docs/15-roadmap.md` written in Markdown
  - [ ] Phases after G1; durations only once D1 and D5 are decided
  - [ ] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: D1, D5

### BK-025 – Testing and validation strategy
- Phase: P1 · Batch: 05 · Status: In progress
- Visual: no
- Labels: phase:1, type:docs
- Story: As the team, I want a testing strategy, so that quality is verified in both languages and devices.
- Acceptance criteria:
  - [ ] `docs/16-testing-strategy.md` written in Markdown
  - [ ] Unit, widget, golden (ar/en, device matrix), usability with children; no diagnostic claims
  - [ ] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: –

### BK-026 – Educational content production strategy
- Phase: P1 · Batch: 05 · Status: In progress
- Visual: no
- Labels: phase:1, type:docs
- Story: As the content team, I want a production strategy, so that engines are not empty.
- Acceptance criteria:
  - [ ] `docs/17-content-production.md` written in Markdown
  - [ ] Images, Egyptian Arabic audio, English audio; asset manifests; capacity
  - [ ] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: D5

### BK-027 – Specialist review workflow
- Phase: P1 · Batch: 05 · Status: In progress
- Visual: no
- Labels: phase:1, type:docs, needs-specialist-review
- Story: As a specialist, I want a review workflow, so that every activity (and AI content) is checked before use.
- Acceptance criteria:
  - [ ] `docs/18-specialist-review.md` written in Markdown
  - [ ] States, roles, checklist; AI content review
  - [ ] Own proposals marked [Suggestion]; unverified facts marked [Unverified]
- Depends on: D6

### BK-028 – Scalability and commercialization strategy
- Phase: P1 · Batch: 05 · Status: In progress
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
  - [x] apps/benaa_app runs with Arabic (RTL) default and English (LTR)
  - [x] One golden test per language on phone and tablet
  - [x] `melos run analyze` and `melos run test` pass in CI
- Depends on: BK-006, BK-007; scheduled in Batch 02 by the user on 2026-12-06 ("Subito, nella Batch 02")

### BK-030 – Communication module (parents)
- Phase: P5 · Batch: TBD · Status: To do
- Visual: yes
- Labels: type:feature, area:parent, lang:ar, lang:en
- Story: As the center, I want to communicate different things to parents in the Benaa app, so that one app serves the center and families.
- Acceptance criteria:
  - [ ] Scope defined with the user (future module, D10)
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
- Phase: P0 · Batch: 03 · Status: Blocked – visual not approved (2026-12-06), changes in BK-033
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
- Phase: P0 · Batch: 05 · Status: In progress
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
