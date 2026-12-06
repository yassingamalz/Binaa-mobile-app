# Changelog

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
