# Changelog

## Batch 09 – Play components, first engine, version check, app wiring (BK-054, BK-055, BK-109, BK-110)
- Play components (BK-054): prompt player with replay, hint button and cues, kind feedback (no red, no cross, no buzzer), tap-to-place for every drag, play grid in reading order with targets ≥ 64 dp, shared play chrome; 14 new ARB keys; 90 screenshots in the three modes.
- First engine (BK-055): `packages/engines/choice`, Choice family with «find the odd one out» (ENG.ODD_ONE_OUT): parameters only from config, optional «why» step, hint levels, answer shown after the set attempts; passes the shared contract suite; 70 screenshots.
- Content version check (BK-109): CI fails when published or in-review content changes without a higher version; skips with a warning when the base is missing.
- App wiring (BK-110): game results → encrypted outbox → sync worker; key in Keychain / Keystore; connectivity and foreground triggers; offline remote until the backend is connected; child mode never shows sync errors.
- game_engine re-exports the core types of the engine contract (engines depend only on game_engine).
- Allow-list: connectivity_plus, flutter_secure_storage, path_provider (with reasons).
- New: BK-111 – BK-113; open decisions D67, D68.
- Checks: analyze clean in every package; tests pass (app 663, game_engine 205, choice 141, content 96, data 72, core_models 57, design_system 63); guard checks pass.

## Batch 08 – Offline data, engine framework, content validator (BK-050, BK-052, BK-053)
- Engine framework (BK-052): `packages/game_engine` – engine contract, registry by engineId, lifecycle state machine, hint ladder, counting-only scoring, difficulty hook (fixed + lock), result emitter that writes only through `ResultSink`; shared contract test suite and golden harness for future engines, proven on a test-only demo engine; 70 tests.
- Content (BK-053): `packages/content` – versioned v1 JSON schemas (activity, per-locale texts, content sets, manifests, budgets, one parameter schema per MVP engine), validator CLI with exact field errors; three fictional draft sample activities in `content/`; new CI job `content`; 80 tests.
- Offline data (BK-050): `packages/data` – encrypted local store (pure Dart, AES-256-GCM, crash-safe), append-only outbox idempotent by eventId, cache of assignments, content and settings, sync worker with backoff, Supabase adapter checked against the migrations; 72 tests incl. airplane mode, kill-and-restart, lost reply.
- Dependency allow-list: clock, crypto, cryptography, fake_async (with reasons).
- New open decisions D63–D66; new backlog items BK-109, BK-110.
- Checks: flutter analyze clean in every package; tests pass (app 644, core_models 57, design_system 63, game_engine 70, content 80, data 72); guard checks pass; content validator 0 errors.

## Review fixes 2026-12-08 – splash, welcome, picker (BK-105, BK-106)
- Phone test 2026-12-08: splash shows at once (no pale frame, no status bar at launch); welcome buttons text only (user choice V3), subtitle on balanced lines.
- Welcome: clear gap between logo and centre line (portrait); language button L1 (user choice): pill with globe and the other language's full name, short name on narrow phones (replaced: the full name, smaller text on narrow phones).
- BK-107: the app is called «Binaa» in English (app name, web title, English texts); code names unchanged.
- Splash: no longer holds the Android launch screen while the pictures load (it made the plain lilac start screen last longer).
- BK-108 (D62, choice A): the picker takes the welcome background and waves; the logo has the same size and place on both screens, with a clear gap under it; welcome ⇄ picker cross-fade, the picker cards come in one after the other.
- BK-108 follow-up: the same places in Arabic and English – each text box is as tall as the longest language, the English picker title fits on one line (font down to 70 %); new test for every device at normal and double system text.
- BK-108 approved by the user (2026-12-08) and moved to main.
- Status bar hidden on every screen, also after returning to the app; Android/iOS launch without status bar (BK-106, D59).
- No grey placeholder while pictures load; splash starts once its pictures are ready.
- System font size no longer changes the layout (at most 1.15×, D58); test at 2.0 on 3 devices × ar/en.
- Welcome tagline readable; tablet scene edges faded. Picker title rays clear of the screen edges.
- No overlapping or cut text: 188-case check over all screens, devices, orientations, languages and font sizes; skills world texts shrink instead of being cut.
- Checks: flutter analyze clean, 619 tests pass (goldens BK-103 welcome/picker updated).

## Batch 07 – Phase 2 foundations (M2.1)
- core_models (BK-035): pure-Dart models, enums equal to the database, result event per engine contract; 57 tests.
- Supabase (BK-036): 12 migrations (~50 tables), RLS on every table, ingest_events, guardian_completion, admin_read_child_clinical (D41), staff PIN (D42), triggers (D48 published-only, history, immutability); 267 SQL checks pass on local PostgreSQL 16 with stand-ins.
- App foundations (BK-037): go_router with sitemap IDs, Riverpod providers, flavors dev/staging/prod, error handling, logger without child data (marker-name test).
- CI guards (BK-038): ARB parity, no colour literals, dependency rules, secret scan, fictional-data scan; CI jobs checks + backend (+ Supabase CLI job, unverified).
- Tokens and states (BK-039): no raw colours in the app (audit test), standard loading/empty/error/offline/permission states for adults and children; 46 goldens.
- Phone mascot (BK-096) and a new check for texts cut by maxLines (fixed one older clipping).
- New: BK-097 (missing design-system tokens).

## Batch 06 – Layout fixes on the child screens (BK-095)
- Welcome: language toggle redesigned (pill, segments ≥48 dp, solid surface, safe top-start corner, reserved space).
- Child home: icons inside tiles, icon and title centred as a group, all tiles and the six rail items visible on phones and tablets, stats fit on small phones with 1.5× text.
- Skills world: title centred over the grid, bottom row not cut on phones, tile titles keep a margin.
- Automated layout checks (93 widget tests: overlaps, clipping, centring, 48 dp, overflow) on 5 devices × ar/en; 44 goldens BK-095. BK-034 tests and goldens removed (commit 36b66e7). Work interrupted by a container restart was recovered as a WIP commit (83cb578).
- Decisions recorded: D39–D42, D50–D52.

## Batch 05 – Epics, MVP scope, roadmap, strategies; child screens full RTL
- Docs: 13-epics-user-stories (14 epics), 14-mvp-scope (MVP loop, 5 engines pending D6, gate checklists G1–G4), 15-roadmap (no durations, S/M/L, critical path), 16-testing-strategy, 17-content-production, 18-specialist-review, 19-scalability-commercialization.
- Backlog: 60 stories BK-035 – BK-094 merged (48 MVP, 12 Later); labels scope:mvp / scope:later.
- App (BK-034): full RTL in Arabic (D46), closer proportions, painted sky, rays, bigger mascot, one pastel per world tile (new tokens); 44 goldens; BK-033 tests and goldens removed (commit 64de08c).
- Decisions recorded: D43–D46. Opened D47–D52. Optional asset requests AR-007 – AR-009. content/README aligned with D17.

## Batch 04 – Design system, database model, architecture; screens rework
- Design system (BK-019): brand tokens re-sampled from the logo, standard / low-stimulation / high-contrast token sets with contrast checks, docs/10-design-system.md, final asset-style.md proposal, 40 specimen goldens.
- Database model (BK-020): docs/11-database-model.md, ~36 core tables with RLS; SQL runs on PostgreSQL 16 with Supabase stubs, RLS smoke test.
- Technical architecture (BK-021): docs/12-architecture.md, 6 diagrams, options for D30/D31.
- Screens rework (BK-033): welcome, child home, skills world rebuilt to the references with the real illustrations, provisional transparent logo, D34 order, D35 tagline; 44 goldens; BK-032 tests and goldens removed (commit c9caaa6).
- Assets AR-003 – AR-006 integrated; hero corner waves removed (D38). Decisions recorded: D36–D38. FR doc aligned with D32/D33.

## Batch 03 – Discovery docs (part 2) and screens from the user's references
- Docs: 05-personas (10 proto-personas), 06-user-journeys (10 journeys), 07-sitemap (35 routes, 6 diagrams), 08-functional-requirements (143 FR), 09-non-functional-requirements (95 NFR), 20-prd-review.
- App: welcome, child home and skills world rebuilt from the user's ChatGPT references (RTL-correct, D22/D23 applied), illustration placeholders AR-003 – AR-006; 40 goldens; 59 tests pass. The BK-029 home was removed (deletion is in commit c2871a0 by mistake).
- Decisions recorded: D2–D4, D8, D11, D14–D18, D20, D22, D23, D25. Opened D24, D26–D33. References, asset style guide (draft) and 16 ready-to-paste prompts added.

## Batch 02 – Discovery docs (part 1) and starter app
- Docs: 00-vision-scope, 01-market-analysis, 02-curriculum, 03-skill-taxonomy (64 skills, 9 domains), 04-game-engine-catalog (25 engines, engine contract).
- Starter Flutter app (Benaa, Arabic RTL default + English), packages benaa_l10n and benaa_design_system (provisional tokens, Cairo font), 20 golden screenshots; analyze and tests pass locally (Flutter 3.50.2, Melos 8.10.2).
- Decisions recorded: D1 BaaS, D5 user alone with Claude Code, D19 assessments; opened D14–D18, D20, D21. User input log added. ChatGPT PRD added as input (BK-031).

## Batch 01 – Phase 0 setup
- Local git repository `benaa/` with CLAUDE.md, center brief, project plan and logo.
- Product renamed to Benaa – بناء, single modular app with the Skill Building module (D9, D10, D13).
- Repository structure, tracking files, decisions D1–D13, ADR template.
- GitHub issue and PR templates, labels, milestones, CI workflow, Melos configuration.
- No application code yet.
