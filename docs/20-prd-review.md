# 20 – Critical review of the ChatGPT PRD

- Backlog: BK-031 · Phase 1 · Batch 03
- Reviewed document: `docs/source/Benaa_Unified_Platform_PRD_v0.1.md` ("PRD"). It says of itself: "proposal for critical review", "Not approved for implementation". It came from ChatGPT through the user (`docs/project/USER_INPUT.md`, 2026-12-06: "potrebbe essere una buona o brutta cosa, vedi tu"). **It is input, not a user decision.**
- Compared with: `docs/brief-center.md` (center brief), `docs/project/DECISIONS.md` (D1–D25), `docs/project/USER_INPUT.md`, `docs/00-vision-scope.md`, `docs/02-curriculum.md`, `docs/03-skill-taxonomy.md`, `docs/04-game-engine-catalog.md`, `docs/project/PLAN.md`, `docs/project/BACKLOG.md`, references in `design/references/BK-032/`.
- Status: Draft for user review

Precedence: **user decisions > center brief > PRD.** Where the PRD conflicts with a decision, the decision wins. Where the PRD raises a question no decision covers, it is listed as a proposed new Open decision (section 6); nothing is decided here.

Markers (CLAUDE.md, section 10): **[Suggestion]** = Claude's proposal. **[Unverified]** = not checked against a source. **[Assumption – pending Dx]** = proceeds on an open decision.

---

## 1. Executive verdict

**Verdict [Suggestion]: keep the PRD's principles, drop its scope.**

- **Strong and compatible:** safety and data rules (deny-by-default access, protected child mode, explicit release to parents, private vs releasable notes), content versioning and lifecycle, independent vs assisted responses, idempotent offline sync, "no diagnosis" language, no streaks/leaderboards. Most of these already exist in our docs (curriculum section 6, catalog sections 2–3); the PRD adds useful precision.
- **Over-scoped for this project:** 10 modules, 7 roles, 125 screens + 25 engines, center operations (reception, appointments, rooms, staff, packages, invoices, payments) and a Java Spring Boot backend. With one person and Claude Code (D5) this is not deliverable for a first release; the PRD itself says to pilot a small slice first (PRD section 13).
- **Relation to the center brief:** the brief (section 7) asks for a child app, parent app, specialist dashboard and admin dashboard, focused on skills, plans and progress. The brief mentions "session management" and "center management" but not reception, scheduling, billing or payroll. The PRD turns the product into a full center-management platform; that extension is **beyond the brief** and was deferred by the user (D20: "Dopo il pilota").
- **Relation to our decisions:** the PRD's "one unified application" matches D10 (one modular app). Its backend (Spring Boot), Facebook verification, free role picker and center operations are replaced by D1/D14, D12, D22 and D20. Its engine list and document structure differ from the brief; the brief-based catalog (`04-game-engine-catalog.md`) and the 20-deliverable structure (00–19) stay.
- **Net effect:** the 125 PRD screens consolidate to 34 MVP routes (one a candidate) (section 4). The PRD raises 4 new questions for decision (section 6) and a list of requirements to add to BK-016 – BK-027 (section 5).

---

## 2. Conflicts

| # | PRD statement (section) | Our decision / doc | Resolution |
| --- | --- | --- | --- |
| C1 | Java Spring Boot modular monolith, REST + OpenAPI (10) | D1 "Supabase/Firebase (BaaS)"; D14 "Supabase" | Decision wins. Keep the PRD's *principles* (resource-level authorization, idempotency, versioning, audit) and implement them with Supabase: Row Level Security, database functions/Edge Functions, storage with signed URLs (BK-021). |
| C2 | One product incl. admin in a responsive sidebar; "one authentication boundary" (1, 3) | D10 one modular app; D2 separate Flutter Web dashboard | Compatible in spirit: one product, one Supabase auth, shared packages (models, design system, l10n). Two deliverables: Benaa app (phone/tablet) and Flutter Web dashboard (specialist/admin). |
| C3 | Center operations and finance as modules; many CM/PA screens P0 (3, 4.5) | D20 "Dopo il pilota" (option A) | Decision wins. Reception, appointments, rooms, staff, packages, invoices, payments are after the pilot. The minimum needed for the loop (register a child, link guardians, assign a specialist) moves into the admin area of the dashboard (section 4). |
| C4 | 7 roles incl. receptionist, center manager, content author/reviewer (2) | Brief section 7 and 00-vision-scope: child, parent, specialist, admin; D20 defers reception/manager | MVP roles: child, parent, specialist, admin. Content author/reviewer is handled as a *permission* in the review workflow (BK-027), not a separate role [Suggestion]. |
| C5 | Profile selection: "choose authorized role or child" (SH06) | D22 "Ruoli dall'account"; reference BK-032_02 shows 6 freely selectable roles | D22 wins, and it matches the PRD wording. The reference is adapted: only roles the account holds; child mode starts from an adult account (D11). |
| C6 | Protected exit "require adult reauthentication when appropriate" (SK20) | D11 "Gate genitori + PIN specialista" | D11 wins: parental gate for the parent area, specialist PIN on center tablets with fast child switching. |
| C7 | Verify brand via Facebook URL (header, 15) | D12: no Facebook analysis | D12 wins. Center identity from the brief (name, slogan, address) and the logo (AR-001 for the vector file). The slogan «احنا بنبني مع بعض» is given in the brief, so it is not "proposed". |
| C8 | Staffing and budget unknown (15); 6 delivery phases incl. clinical and family slices | D5 "Solo io con Claude Code"; PLAN.md phases P0–P5 | D5 and PLAN.md win. Scope is sized for one person; no additional phases. |
| C9 | Suggested engine list GE01–GE25 (7) | Catalog of the 25 brief engines `ENG.*` (04-game-engine-catalog.md section 4); D15 "Circa 7 famiglie" | The brief list stays. PRD engines are mapped in section 3.2. PRD drops brief #24 colours and shapes, merges #4/#5, and adds GE25 response inhibition (= our optional gap engine #27, catalog section 6.2). Extension → proposed decision P-D4. |
| C10 | Pilot engines GE01–GE06, GE09, GE21 (8 engines) (7) | Catalog section 7: 5 MVP candidates from `docs/brief.md`, final choice in BK-023 with specialists | Keep the 5 as the MVP proposal; final set in BK-023 (needs D6). The PRD's 8 need four families (F1, F2, F3, F4) instead of three. |
| C11 | Assessment library, conduct assessment, record results, assessment templates as P0 (SP07–SP10, AD10) | D19: assessments recorded by the specialist in the dashboard; the app never runs tests; a child can play without an assessment | D19 wins. MVP: specialist-entered assessment records (instrument name, date, notes, interpretation) in the child profile. No in-app tests, no digitized scoring (the PRD agrees, section 8.3). Template library after the pilot. |
| C12 | Session building and live session mode P0 (SP18–SP21) | 00-vision-scope 8.3: "full session management" later; curriculum 6.1 adult-assisted tag | MVP: start a center session on a tablet (context `center_session`) and tag adult help with one tap. Session building, calendar and session summaries after the pilot (BK-023 confirms). |
| C13 | Family messaging P1 (PA17, SP29) | BK-030 communication module, Phase 5; D9/D10 future module | Deferred to BK-030. |
| C14 | Document set 00-executive-review … 10-test-and-pilot (16) | Brief section 15: 20 deliverables; PLAN.md docs map 00–19 | Brief wins. This review is file 20. PRD topics are absorbed into existing files (section 5). |
| C15 | Rewards collection optional (SK16), avatar customization (SK17) | D24 Open (rewards store); D23 limits | No conflict yet; rewards screen depends on D24. |
| C16 | Content authoring UI (activity builder AD07) as P0 | Core principle: new exercises from JSON config (CLAUDE.md, USER_INPUT); D17 content layout; D5 | Not decided anywhere whether the MVP needs a builder UI → proposed decision P-D3. |
| C17 | Parents see "only explicitly released summaries" (2, 8.8) | Catalog Q5 and 3 ("Parent sees progress summaries and the specialist's notes") – open question, no decision | Genuinely new rule → proposed decision P-D1. |
| C18 | Free practice of specialist-approved activities (SK18), domain browsing (SK04/SK05) | Our docs: the child plays assigned activities; reference BK-032_05 (skills world, in BK-032 scope) lets the child pick a world | Not decided → proposed decision P-D2. Affects BK-032 now. |
| C19 | Multi-branch scope (CM24, branch in data model) | Brief: multi-center later; 00-vision-scope 6.3 keeps a center boundary | Keep a center (tenant) boundary in the data model; no branch concept in the MVP. Whether Benaa Center has several branches is an open question for the user (section 6, questions). |

No conflict: age range 3–12 as a hypothesis, functional level over age (brief section 3); no diagnosis (brief section 9, D19); no leaderboards or streaks (brief section 11, D23); Egyptian Arabic audio (D18); Flame vs Flutter evaluation (D3 decided option C); offline cache + queued events (D4 option C); hosting region and legal check (D7 open).

---

## 3. Adopt / Adapt / Defer / Drop

All recommendations in this section are **[Suggestion]**.

### 3.1 Main ideas

| PRD idea (section) | Verdict | Why / how | Goes to |
| --- | --- | --- | --- |
| Role table and permission matrix, deny by default, resource-level scope (2) | **Adapt** | 4 MVP roles (C4). Write a role × resource matrix (child, parent, specialist, admin × child record, plan, notes, results, content, users). Enforce with Supabase RLS, never only in navigation. | BK-017, BK-018, BK-021 |
| Multiple guardians and siblings; custody exceptions handled manually by staff (2) | **Adopt** | Missing in our docs; common in real families. | BK-017, BK-020 |
| Protected child mode: no external links, no adult data, protected exit (3, 5) | **Adopt** | Matches D11; reuse D11 gate/PIN for the exit. | BK-016, BK-018 |
| Content lifecycle Draft → review → approved → published → retired; only approved versions assignable; attempts keep their content version (7) | **Adopt** | Fits catalog 2.2/2.5 (`activityVersion` already in events) and BK-027. Add asset licence check to the review checklist. | BK-020, BK-026, BK-027 |
| Plan lifecycle and versioning with author, date, reason (8) | **Adopt** | Curriculum 5.3 already keeps plan versions; add author and reason. | BK-017, BK-020 |
| Independent vs assisted responses; prompt count/type; paused or abandoned ≠ failed (7) | **Adopt** | Already in curriculum 6.1 and catalog 2.4/2.7. Add the explicit rule "never conflate assisted success with independent mastery" and "abandoned is not a failure" to FRs. | BK-017 |
| Example metric "independent accuracy" with defined denominator; no comparison across activities without normalization (9) | **Adopt** | Good guard against misleading charts; metric values stay with D6. | BK-017, BK-020 |
| Idempotent event ingestion, unique event IDs, retry/backoff, explicit sync states, no silent overwrite of specialist records (10) | **Adopt** | Matches D4 and catalog 2.5 (`eventId`). Add sync states visible to adults and conflict rule. | BK-018, BK-021 |
| Encrypted local storage, scoped cache, logout purge (10) | **Adopt** | Needed on shared devices (D11). | BK-018, BK-021 |
| Report release: draft → reviewed → released → superseded; private vs releasable notes (2, 8) | **Adapt** | Private vs releasable notes: adopt. Full report workflow: after the pilot (brief "printable reports" later, 00-vision-scope 8.3). Whether progress needs release → P-D1. | BK-017, P-D1 |
| Child worlds metaphor (9 worlds = 9 domains) (5) | **Adopt (already used)** | Reference BK-032_03/_05 and AR-005 use exactly these 9 worlds. Map each world 1:1 to a domain code (`COG`, `ATT`, `VIS`, `AUD`, `LNG`, `MOT`, `SOC`, `ACA`, `DLS`). The PRD itself says to validate the metaphor with families and specialists (D6). | BK-016, BK-019 |
| Engine contract: initialize(config, seed), pause/resume/finish, normalized events, JSON schema per engine version, deterministic replay, separate UI from scoring (7) | **Adopt** | Extends catalog section 2; seed + replay helps testing and golden tests. | BK-021, packages/game_engine |
| Never penalize by raw timing (7) | **Adopt** | Matches catalog 2.4 (time limits only if set) and D23 (time hidden from child). | BK-017 |
| Engine list GE01–GE25 (7) | **Drop as list, adapt GE25** | Brief list stays (C9). GE25 response inhibition = our gap option #27; decision P-D4. | 04-game-engine-catalog |
| Pilot engines (8) | **Adapt** | Keep 5 MVP candidates; specialists choose in BK-023 (C10). | BK-023 |
| Vertical slice with one engine (GE03 odd one out) before scaling (7, 13) | **Adopt** | Odd one out is `ENG.ODD_ONE_OUT`, an MVP candidate, in family F1 Choice, which is step 1 of our build order (catalog 5.3); reference BK-032_06 shows it. One engine end to end (assign → play → sync → dashboard) is the right first slice. | BK-023, BK-024 |
| Finance module, packages, invoices (3, 4.5, 8) | **Defer** | D20. | after pilot |
| Scheduling, appointments, rooms, staff, attendance (3, 4.5) | **Defer** | D20. | after pilot |
| Messaging / conversations (3) | **Defer** | BK-030. | BK-030 |
| 125-screen inventory (4) | **Adapt** | Consolidated to 34 MVP routes (section 4). | BK-016 |
| Screen contract: every screen handles loading, empty, error, retry, offline, permission denied, validation, success (5) | **Adopt** | Cheap to standardize as shared widgets; required for golden tests per state. | BK-016, BK-019, BK-025 |
| No private data in notification previews or child mode (5) | **Adopt** | | BK-018 |
| Doc structure 00–10 (16) | **Drop** | Brief's 20 deliverables (C14). | – |
| API boundaries table (10) | **Adapt** | Use the areas (identity, cases, clinical, content, training, reporting, admin) as Supabase schema/RLS groupings and Edge Function boundaries; drop scheduling and finance for MVP. Keep: pagination, error contract, optimistic concurrency, idempotency, audit; never trust a child ID from the client. | BK-021 |
| Security items: least privilege, encryption, MFA for privileged staff, session expiry, recovery, audit, encrypted backups with tested restore, dependency scanning, secrets, rate limits, isolation tests (11) | **Adopt (most) / Defer (some)** | Adopt all as NFRs; MFA for admin and specialist web accounts (Supabase Auth offers MFA [Unverified – check in BK-021]); audit *logging* in MVP, audit *viewer UI* later (00-vision-scope 8.3); backup restore drill before the pilot. | BK-018, BK-021, BK-025 |
| WCAG 2.2 AA for professional interfaces; child UI tested with real users (11) | **Adopt** | Target for dashboard and parent area; child area follows WCAG where applicable plus brief section 12 rules. | BK-018, BK-025 |
| Retention/deletion per verified policy, minimal data, no raw child voice/video by default (9, 11) | **Adopt** | Pending D7. | BK-018, BK-020 |
| AI and adaptive difficulty after the pilot; transparent rules first (12) | **Adopt** | Matches 00-vision-scope 9.2 and curriculum 5.2. | BK-024 |
| Gamification without streaks, purchases or pressure (12) | **Adopt** | Matches D23; rewards spending pending D24. | – |
| Specialist activity preview without recording child data (SP15) | **Adopt** | Needs a "preview" context flag so events are not stored as child results. | BK-017 |
| Test strategy: negative authorization tests, offline/duplicate/out-of-order events, low storage, app upgrade, logout, E2E loop (14) | **Adopt** | | BK-025 |
| Metrics baselines during pilot instead of invented targets (1) | **Adopt** | Same rule as 00-vision-scope section 6. | BK-023 |

### 3.2 Engine mapping (PRD GE → our catalog)

| PRD | Our engine (brief #, `ENG.*`) | Note |
| --- | --- | --- |
| GE01 Matching pairs | 1 `ENG.MEMORY_CARDS` | MVP candidate |
| GE02 Object matching | 4 `ENG.MATCH_IDENTICAL`, 5 `ENG.MATCH_RELATED` | PRD merges two brief engines (both F2 presets) |
| GE03 Odd one out | 2 `ENG.ODD_ONE_OUT` | MVP candidate; vertical slice |
| GE04 Classification | 7 `ENG.CATEGORY_SORT` | MVP candidate |
| GE05 Pattern completion | 3 `ENG.SEQUENCE_COMPLETE` | |
| GE06 Sequencing | 3 `ENG.SEQUENCE_COMPLETE` / 13 `ENG.ROUTINE_ORDER` | ordering mode of F3 |
| GE07 Visual memory | 16 `ENG.WHAT_IS_MISSING` (and 15 visual mode) | |
| GE08 Auditory memory | 15 `ENG.REPEAT_SEQUENCE` | |
| GE09 Sound recognition | 6 `ENG.SOUND_PICTURE` | MVP candidate |
| GE10 Hidden objects | 8 `ENG.HIDDEN_OBJECTS` | |
| GE11 Picture completion | 9 `ENG.MISSING_PART` | |
| GE12 Puzzle | 10 `ENG.DRAG_PUZZLE` | |
| GE13 Tracing | 11 `ENG.TRACE` | Flame candidate (D3) |
| GE14 Maze | 22 `ENG.MAZE` | Flame candidate (D3) |
| GE15 Emotion recognition | 12 `ENG.EMOTION_FACES` | only domain G option for MVP (catalog 7) |
| GE16 Social scenarios | 19 `ENG.SOCIAL_CHOICE` | |
| GE17 Sentence construction | 18 `ENG.SENTENCE_BUILDER` | |
| GE18 Counting | 25 `ENG.COUNTING` | |
| GE19 Comparison | 17 `ENG.COMPARE` | |
| GE20 Spot differences | 23 `ENG.SPOT_DIFFERENCE` | |
| GE21 Instruction following | 14 `ENG.AUDIO_INSTRUCTIONS` | F4 Scene |
| GE22 Object functionality | 21 `ENG.OBJECT_FUNCTION` | |
| GE23 Daily routines | 13 `ENG.ROUTINE_ORDER` | |
| GE24 Interactive story | 20 `ENG.STORY` | |
| GE25 Response inhibition | none – gap option #27 `ENG.TAP_ONLY` (catalog 6.2) | covers `ATT.INH`; needs clinical approval to stay low-stimulation and non-punitive; P-D4 |
| – (missing in PRD) | 24 `ENG.COLORS_SHAPES` | brief engine; stays |

Useful PRD addition: the per-engine "measurement" column (e.g. omissions and commissions for GE25, false selections for GE10/GE20) can enrich the `errorType` codes (catalog Q18).

---

## 4. Screen inventory consolidation (input for BK-016)

Scope: MVP under D10 (one app), D2 (Flutter Web dashboard), D11 (gate/PIN), D20 (no center operations), D22 (roles from account), D23 (gamification limits). Route IDs (`A`, `C`, `P`, `S`, `W`) are **[Suggestion]** working IDs for BK-016. "Merges" lists PRD screens that become tabs, sections, dialogs or states of one route.

### 4.1 Benaa app – shared

| ID | Route | Merges (PRD) | Notes |
| --- | --- | --- | --- |
| A01 | Splash | SH01 | restore session, load cached content |
| A02 | Welcome | SH02, SH11 (short "about" text) | reference BK-032_01 |
| A03 | Sign in | SH03, SH05 (recovery as sub-flow), SH04 (as "accept invitation") | [Suggestion] accounts are created by the center (invitation), no open self-registration; guardian verified by staff |
| A04 | Profile picker | SH06, PA02 (switch child) | only the account's roles and linked children (D22); reference BK-032_02 adapted |
| A05 | Consent | SH12 | first run for the guardian; view/withdraw later in A06; text pending D7 |
| A06 | Settings | SH09, SH08 (personal profile section), SH10 (help section), SH11 (about section) | language, sound, animation, low-stimulation, high contrast |
| A07 | Adult gate / specialist PIN (dialog) | SK20, part of PA19 | D11; used for every exit from child mode and entry to adult areas |
| A08 | Notifications | SH07 | **Candidate** – brief lists notifications for parents; include or defer in BK-023 |

### 4.2 Benaa app – child mode (Skill Building, landscape, D8)

| ID | Route | Merges (PRD) | Reference | Notes |
| --- | --- | --- | --- | --- |
| C01 | Child home | SK01, SK03 (today's training card), SK06 (journey summary card) | BK-032_03 | D23: level shown as journey stage, no time, no streak |
| C02 | Skills world (9 worlds) → world detail | SK04, SK05, SK18 (free practice, if allowed) | BK-032_05 | content depends on P-D2 |
| C03 | Today's activities (list or sheet) | SK07, SK03 list | – | can be a sheet over C01 [Suggestion] |
| C04 | Activity details | SK08 | BK-032_04 (memory cards) | goal in child words, start button |
| C05 | Activity player | SK09 (instructions state), SK10, SK11 (pause overlay) | BK-032_06 (odd one out) | engine lifecycle states (catalog 2.4); hint button; protected exit via A07 |
| C06 | Activity completed | SK12, SK13, SK19 (day completed as a variant) | BK-032_07 | supportive, non-clinical; no time shown (D23) |
| C07 | Achievements | SK14, SK15 (badges tab), SK06 (journey tab) | BK-032_08 | no consecutive-days element (D23) |
| C08 | Rewards and avatar | SK16, SK17, SK02 (first-run avatar pick) | BK-032_09 | spending model pending D24 |

### 4.3 Benaa app – parent area (portrait on phone, D8)

| ID | Route | Merges (PRD) | Notes |
| --- | --- | --- | --- |
| P01 | Parent home | PA01, PA03 (child summary header) | child switcher in header (A04) |
| P02 | Home activities and weekly plan | PA09 | brief "daily and weekly training plans"; guidance per activity (curriculum 7); "start child mode" button |
| P03 | Progress | PA10, PA11 (per-skill tab), PA08 (goals tab) | what is visible depends on P-D1; plain words, no scores to compare |
| P04 | Recommendations and notes | PA13 | specialist's releasable notes; PA18 resources later |
| P05 | Child settings | PA19 | child-mode access, sound/animation/low-stimulation; specialist-set accommodations read-only [Suggestion] |

### 4.4 Benaa app – specialist features (center tablet, D11)

| ID | Route | Merges (PRD) | Notes |
| --- | --- | --- | --- |
| S01 | Specialist unlock and child switcher | SP03 (reduced), A07 PIN | fast switching between children on a shared tablet (D11) |
| S02 | Center session overlay | SP19 (reduced), SP20 (one-tap tag) | runs child mode with context `center_session`; one-tap "adult-assisted" tag (curriculum 6.1); full live-session mode later |

### 4.5 Web dashboard (Flutter Web, D2)

| ID | Route | Merges (PRD) | Notes |
| --- | --- | --- | --- |
| W01 | Specialist home | SP01 | children needing review ("criteria met – ready for review", curriculum 5.5), recent home activity |
| W02 | Children | SP03 | assigned cases only |
| W03 | Child profile | SP04, SP05, SP06, SP08/SP09 (specialist-entered assessment records, D19), SP20 (observations, private/releasable), SP27 (recommendations tab) | tabs |
| W04 | Plan | SP11, SP12, SP13 | goals per skill ID, mastery criteria fields (values by D6), review date, version history |
| W05 | Activity library and preview | SP14, SP15 | preview does not record child data |
| W06 | Assign and configure (side panel/dialog) | SP16, SP17, SP26 | place (center/home), frequency, difficulty override/lock, parent guidance |
| W07 | Progress and results | SP22, SP23, SP24 (basic period filter) | per skill and goal; independent vs assisted; source and context visible |
| W08 | Admin – users and invitations | AD02, CM18/CM19 (staff accounts, reduced) | 4 fixed roles assigned here; no role editor (AD03 deferred) |
| W09 | Admin – children and guardians | CM02, CM03, CM04 (reduced), CM08 (assign specialist) | minimum needed for the loop while reception is deferred (D20) |
| W10 | Admin – content review | AD13, AD06/AD04/AD05 (read-only views), AD09 (reduced) | form depends on P-D3 |
| W11 | Account settings | SH08, SH09 | language, MFA |

Total: 8 shared + 8 child + 5 parent + 2 specialist-in-app + 11 web = **34 routes** (one of them a candidate), from 125 PRD screens.

### 4.6 Deferred PRD screens

| Group | PRD IDs | Reason |
| --- | --- | --- |
| Appointments, booking, sessions history | PA04–PA07, SP02, SP28, CM05–CM07, CM09, CM10 | D20 |
| Finance and packages | PA15, PA16, CM11–CM17, CM22 | D20 |
| Staff operations and analytics | CM01, CM20, CM21, CM23, CM24, CM25 | D20; branches (C19) |
| Messaging | PA17, SP29 | BK-030 |
| Reports workflow and assessment results to parents | PA12, PA14, SP25, AD12 | after pilot (printable reports later, 00-vision-scope 8.3); depends on P-D1 |
| Assessment templates and comparison | SP07, SP10, AD10 | D19; after pilot |
| Session building and summaries | SP18, SP21 | after pilot (C12) |
| Resources | PA18, SP30 | after pilot |
| Admin extras | AD01, AD03, AD08, AD11, AD14, AD15, AD16, AD17 (UI), AD18 (UI), AD19 | after pilot; audit is *logged* in MVP, backup is an operational procedure, translations live in ARB files |
| Content builder UI | AD07 | P-D3 |

### 4.7 User references (design/references/BK-032/) → routes

| Reference file | Route | Adjustments required by decisions |
| --- | --- | --- |
| BK-032_01_welcome_reference.png | A02 Welcome | – |
| BK-032_02_role_selection_reference.png | A04 Profile picker | D22: only the account's roles; reception, center manager and system admin cards not in the app MVP (D20; admin on web, D2) |
| BK-032_03_child_home_reference.png | C01 Child home | D23: "المستوى الثاني 65%" renamed to a journey stage; no time; points/badges are personal only |
| BK-032_04_activity_details_memory_reference.png | C04 Activity details | engine `ENG.MEMORY_CARDS` |
| BK-032_05_skills_world_reference.png | C02 Skills world | 9 worlds = 9 domains; behaviour per P-D2 |
| BK-032_06_activity_play_odd_one_out_reference.png | C05 Activity player | engine `ENG.ODD_ONE_OUT`; matches the PRD vertical slice |
| BK-032_07_activity_completed_reference.png | C06 Activity completed | D23: no time shown to the child |
| BK-032_08_achievements_reference.png | C07 Achievements | D23: no consecutive days |
| BK-032_09_rewards_reference.png | C08 Rewards | D24 open |

No reference exists yet for the parent area, specialist features or the dashboard.

---

## 5. Gaps the PRD reveals in our docs

**BK-016 – Sitemap (`07-sitemap.md`)**
- Who creates child records and links guardians while reception is deferred (W09) – onboarding flow by invitation (A03).
- Navigation graph including every entry to and exit from child mode (from parent area and from specialist tablet), with A07 on each exit.
- Standard screen states for every route: loading, empty, error/retry, offline, permission denied, validation, success.
- Mapping of the 9 child worlds to domain codes.
- Parent area and dashboard navigation shells (the PRD proposes Home/Training/Sessions/Progress/Account; sessions are deferred).

**BK-017 – Functional requirements (`08-functional-requirements.md`)**
- Role × resource permission matrix (4 roles).
- Multiple guardians per child, siblings per guardian; manual handling of custody/consent exceptions.
- Content lifecycle and "only approved versions can be assigned"; assignment stores activity and engine versions.
- Plan versions with author, date, reason; private vs releasable observations.
- Independent vs assisted never merged; abandoned/paused activity is not a failure; no penalty from raw timing.
- Specialist preview mode that records no child data.
- Parent visibility rule (P-D1); free practice rule (P-D2).
- Assessment records as specialist entries only (D19).

**BK-018 – Non-functional requirements (`09-non-functional-requirements.md`)**
- WCAG 2.2 AA target for parent area and dashboard; child area tested with real users.
- MFA for admin and specialist web accounts; session expiry; account recovery.
- Encrypted local cache, scoped cache with expiry, purge on logout.
- No personal data in notification previews, telemetry or asset URLs; short-lived signed URLs for private files.
- Rate limits, dependency scanning, secrets management, encrypted backups with a tested restore before the pilot.
- Supported device list and performance budgets after benchmarking.
- Retention, export, correction and deletion workflow (pending D7).

**BK-019 – Design system**
- Adult component inventory: tables, filters, goal cards, timeline, progress charts, forms, permission-aware actions; plus shared state widgets (empty, error, offline, denied).

**BK-020 – Database model (`11-database-model.md`)**
- Entities: GuardianLink, versioned Consent, CaseAssignment, EngineVersion, ActivityVersion, ActivityAssignment (with versions), ActivityRun / TrialAttempt / PromptEvent, SyncOperation (event IDs), SkillEvidence / GoalReview, PlanVersion, Observation (visibility), AuditEvent; Report/Release only if P-D1 needs it.
- UTC timestamps with local display; center ID on every record (tenant boundary); no branch in MVP.

**BK-021 – Architecture (`12-architecture.md`)**
- Supabase mapping of the PRD's API areas: RLS policies per resource, Edge Functions/database functions for publish, assign, sync ingestion (idempotent) and (if P-D1) release.
- Optimistic concurrency for plans and notes; explicit sync states; conflict rule "server and specialist records are never silently overwritten".
- Engine contract additions: seed, deterministic replay, JSON schema per engine version, scoring separated from rendering.
- Versioned content manifests.

**Other items**
- BK-023/BK-024: the first slice is one engine (`ENG.ODD_ONE_OUT`) end to end; pilot with one specialist and a small cohort; baselines measured during the pilot.
- BK-025: negative authorization tests (cross-child, cross-guardian), duplicate/out-of-order events, low storage, app upgrade, logout during queued sync, E2E loop assign → play → sync → review → parent.
- BK-026/BK-027: asset licence check in the review checklist; who authors and who approves (two-person rule where possible, with D6).
- `docs/00-vision-scope.md` still lists D2, D4, D11 and D14 as open although they are decided; an update is needed (orchestrator).

---

## 6. Proposed new Open decisions

Numbers P-D1 – P-D4 are provisional; the orchestrator assigns D-numbers. None is decided.

### P-D1 – What parents see, and when
- Question: Do parents see results automatically after sync, or only what a specialist has released? (PRD: "Parent sees only explicitly released summaries"; catalog Q5 asks a related question.)
- Options: A) Automatic: plain-language progress summaries as soon as results sync  B) Release only: parents see progress and notes only after the specialist releases them  C) Mixed: activity completion ("done / not yet") automatic; per-skill progress and notes only after release
- Claude recommendation [Suggestion]: C – the family gets immediate feedback that home practice arrived, while interpretation stays with the specialist.
- Impact: P03, P04, W07, BK-017, BK-020, BK-021

### P-D2 – Free play in the skills world
- Question: Can the child play activities that are not in the plan (skills world, reference BK-032_05; PRD SK18 "free practice")?
- Options: A) Assigned only: the skills world shows only assigned activities grouped by world  B) Assigned + specialist-approved free practice, switched on per child by the specialist; results tagged `free_practice` and shown to staff only  C) Any published activity
- Claude recommendation [Suggestion]: B, default off per child – keeps the specialist in control (brief section 7) and keeps plan results clean.
- Impact: C02 (BK-032 now), BK-016, BK-017, BK-020

### P-D3 – Content authoring in the MVP
- Question: Are activities authored as JSON files in `content/` (validated in CI, reviewed and published via the dashboard), or with a builder UI in the dashboard (PRD AD07)?
- Options: A) JSON files in the repository for the MVP; dashboard shows review status and publishes  B) Builder UI in the dashboard in the MVP
- Claude recommendation [Suggestion]: A – fits D5 (one person), D17 and the core principle; builder UI after the pilot when specialists author content themselves.
- Impact: W10, BK-021, BK-026, BK-027, roadmap (BK-024)

### P-D4 – Engines beyond the brief's 25
- Question: Add the gap engines from the catalog (section 6.2: #26 rule switch, #27 response inhibition = PRD GE25, #28 cause and effect), or keep the 25 brief engines? (catalog Q9)
- Options: A) Keep 25  B) Add #26–#28 as presets of existing families after the pilot, with clinical-owner approval  C) Add them to the MVP
- Claude recommendation [Suggestion]: B – covers `ATT.SHF`, `ATT.INH`, `COG.CAE` without new families; not in the MVP; response inhibition needs a low-stimulation, non-punitive design approved by D6.
- Impact: 04-game-engine-catalog.md, BK-023, BK-024

### Questions for the user (not decisions)
- Does Benaa Center have, or plan, more than one branch? (PRD CM24; affects the data model in BK-020.)
- Are parent notifications (A08) needed in the MVP, or after the pilot?
