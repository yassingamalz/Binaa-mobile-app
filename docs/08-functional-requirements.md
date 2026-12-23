# 08 – Functional requirements

- Backlog: BK-017 · Phase 1 · Batch 03 · Visual: no
- Product: **Binaa – بناء** (D9): one modular Flutter app (Skill Building module, parent area, specialist tablet tools; D10) and a separate Flutter Web dashboard (D2)
- Sources: `docs/brief-center.md` (sections 6–13), `docs/project/DECISIONS.md`, `docs/project/USER_INPUT.md`, `docs/07-sitemap.md` (route IDs), `docs/04-game-engine-catalog.md` (engine contract, result events), `docs/02-curriculum.md`, `docs/03-skill-taxonomy.md`, `docs/05-personas.md`, `docs/20-prd-review.md` (section 5, gaps for BK-017)
- Non-functional requirements (privacy, security, offline mechanics, accessibility, performance, localisation quality) live in `docs/09-non-functional-requirements.md` and are referenced here by ID (`NFR-…`), not repeated.

---

## 1. How to read this document

**ID format:** `FR-<AREA>-NN`. IDs are stable and never reused; a removed requirement is marked `Withdrawn`.

| Area code | Area | Section |
| --- | --- | --- |
| `ID` | Identity, roles, gate, consent | 3 |
| `CP` | Child profile and developmental profile | 4 |
| `PL` | Individual plan and goals | 5 |
| `LIB` | Activity library and content | 6 |
| `AS` | Assignment | 7 |
| `CM` | Child mode – Skill Building | 8 |
| `CS` | Center session (specialist tablet) | 9 |
| `RA` | Results and analytics | 10 |
| `SY` | Sync | 11 |
| `MON` | Specialist monitoring and control of home play | 12 |
| `PA` | Parent area | 13 |
| `RP` | Reports | 14 |
| `AD` | Admin | 15 |
| `NT` | Notifications | 16 |
| `LC` | Localization | 17 |
| `AI` | Future AI support | 18 |

**Columns:** Requirement · Routes (sitemap IDs; `BE` = backend only) · Roles · Source · Priority · Acceptance criterion.

**Roles:** `G` guardian/parent · `Sp` specialist · `Ad` admin · `Ch` child (no account; a child profile opened from `G` or `Sp`, D22) · `Sys` the system.

**Source abbreviations:** `B§n` = `brief-center.md` section n · `Dn` = decision · `UI-1` = USER_INPUT 2026-12-06 core principle and home play · `UI-2` = USER_INPUT confirmation of "control" (sees stats and progress, changes plan and assigned activities) · `UI-3` = USER_INPUT on assessments (D19) · `PER:x` = persona in `05-personas.md` · `CAT§` = engine catalog · `CUR§` = curriculum · `TAX§` = skill taxonomy · `SM` = sitemap · `PRDR§5` = `20-prd-review.md` section 5.

**Markers (CLAUDE.md section 10):**
- Every requirement is a **[Suggestion]** of Claude until the user approves this document; it is not repeated in each row.
- **Every priority (MVP / Later) is a [Suggestion]** until the MVP scope is frozen in BK-023 (Gate G1).
- **[Assumption – pending Dxx]** marks requirements that follow Claude's recommended option for an open decision.
- No requirement sets clinical values (thresholds, levels, criteria); those come from the specialist / clinical owner (D6, NFR-CONT-06).
- No requirement lets the product present results as a diagnosis or a validated assessment (B§9, D19, NFR-SAFE-05).

---

## 2. Role × resource permissions (summary)

`R` read · `W` create/edit · `–` no access · `own` only linked/assigned children. Enforcement is server-side (NFR-SEC-01 – 03).

| Resource | G | Sp | Ad | Ch (child mode) |
| --- | --- | --- | --- | --- |
| Child basic record (nickname, locale, settings) | R own | R own | W | – |
| Child settings / accommodations | W own (subset, FR-CP-09) | W own | R | applied, not editable |
| Developmental profile, assessment records | – | W own | – | – |
| Staff-only suggestions (D19) | – | R own | – | – |
| Plan, goals, mastery criteria | – | W own | – | – |
| Assignments | R own (home ones) | W own | – | R own (as today's list) |
| Raw trial results | – | R own | – | – |
| Per-skill summaries | R own after release **[Assumption – pending D26]** | R own | – | – |
| Activity done / not done | R own | R own | – | R own (as journey) |
| Observations: private / releasable | releasable after release | W own | – | – |
| Activity library (approved) | – | R | R | – |
| Content review and publish | – | W (as reviewer) | W | – |
| Accounts, invitations, guardian links, specialist case assignment | – | – | W | – |
| Consent | W own | R own | R | – |

> Update 2026-12-06 (D32, decided by the user): the admin **does** see the center's clinical data, read-only, and every access is logged in the audit log (see `docs/11-database-model.md` §12.5). The table above predates D32: wherever an admin column shows "–" for clinical rows, D32 prevails. The original suggestion is kept below for history.

~~[Suggestion] An admin has no access to clinical data by role.~~ A person who is both admin and specialist holds both roles on one account (FR-ID-04). See proposed decision PD-1 → D32.

---

## 3. Identity, roles, gate, consent (`FR-ID`)

| ID | Requirement | Routes | Roles | Source | Priority | Acceptance criterion |
| --- | --- | --- | --- | --- | --- | --- |
| FR-ID-01 | Accounts are created only by invitation from an admin; there is no open self-registration. An invitation is single-use and expires. | W08, A03 | Ad, G, Sp | SM A03, PRDR§5 | MVP | An unused invite link creates exactly one account; a used or expired link is rejected; no sign-up form exists without an invite. |
| FR-ID-02 | Adults sign in with email and password; password recovery by email. | A03, W11 | G, Sp, Ad | B§14 (role-based auth), SM A03 | MVP | Valid credentials open A04 (app) or W01/W08 (web); recovery link resets the password; wrong password shows a non-revealing error. |
| FR-ID-03 | Roles come from the account (D22). The app shows only the roles the account holds and the children linked to it; there is no free role picker. The 4 roles are guardian, specialist, admin, plus the child profile (no login). Reception and center manager are not roles in the MVP (D20). | A04, W08 | all | D22, D20 | MVP | A guardian account sees only its linked children in A04; a specialist sees only assigned children; no screen lets a user pick a role the account lacks. |
| FR-ID-04 | One account can hold more than one role (e.g. specialist and admin); A04 / the web menu shows one entry per held role. | A04, W01, W08 | Sp, Ad, G | D22 | MVP | An account with two roles sees both entries; an account with one role goes straight to its area. |
| FR-ID-05 | An admin-only account that signs in to the app sees a "use the web dashboard" message and a sign-out button. | A04 | Ad | SM §1 notes | MVP | Admin-only sign-in in the app never reaches P, S or C routes. |
| FR-ID-06 | Child mode starts only from an adult account (guardian from A04/P02, specialist from S01). A child has no credentials. | A04, P02, S01, C01 | G, Sp, Ch | D22, D11 | MVP | No route leads to C01 without an authenticated adult session on the device. |
| FR-ID-07 | **Adult gate (D11):** every exit from child mode, the child rail "Settings" item, system back from child home, and any link out of child mode open A07. Guardians pass a parental gate that needs no reading (NFR-A11Y-15); specialists enter their PIN. Fail or cancel returns to C01. | A07, C01–C09 | G, Sp, Ch | D11, B§13 | MVP | From every child route, leaving child mode is impossible without passing A07; cancel returns to C01; gate works in ar and en. |
| FR-ID-08 | **Specialist PIN (D11):** each specialist sets a PIN for center tablets; S01 then lists only that specialist's assigned children; switching child resets all child state (NFR-SEC-06). | S01, A07, A06 | Sp | D11, PER:S1 | MVP | After switching from child X to child Y, no data, settings or results of X are visible or attributed to Y. |
| FR-ID-09 | **Consent:** at the first guardian sign-in A05 records consent per child (who, which child, which text version, date). No result of that child is synced to the server before consent exists. Guardians can view and withdraw consent in A06. Legal text and the effect of withdrawal **[Assumption – pending D7]**. | A05, A06, W09 | G, Ad | B§13, NFR-PRIV-01, D7 | MVP | A child without recorded consent cannot be opened in child mode on a guardian device and has no synced results; consent record shows text version and date; withdrawal is recorded and visible in W09. |
| FR-ID-10 | Sign out removes the account's cached child data from the device (mechanics: NFR-OFF-10); queued, unsent results trigger a warning before sign-out. | A06, W11 | G, Sp | PRDR§5, NFR-OFF-10 | MVP | After sign-out no child data is readable in the app; with unsent results the user sees a warning and can sync first. |
| FR-ID-11 | Session restore: A01 restores a valid session and goes to A04; an expired session goes to A03. | A01 | all | SM A01 | MVP | Relaunch with a valid session skips sign-in; expired session asks for sign-in. |

---

## 4. Child profile and developmental profile (`FR-CP`)

| ID | Requirement | Routes | Roles | Source | Priority | Acceptance criterion |
| --- | --- | --- | --- | --- | --- | --- |
| FR-CP-01 | An admin creates a child record with minimal fields: nickname/display name, birth month and year, preferred locale, numeral style (default from center, D16), linked guardians, assigned specialists. Further fields only if needed for the plan (data minimisation, NFR-PRIV-02; final list **[Assumption – pending D7]**). | W09 | Ad | B§7 (admin: child accounts), B§13, D20 | MVP | A child can be saved with only the listed fields; no diagnosis field is required. |
| FR-CP-02 | A child can have several guardians; a guardian can have several children (siblings). Admin links and unlinks guardians; custody or consent exceptions are recorded as a note by the admin. | W09, A04, P01 | Ad, G | PRDR§5, PER:P2 | MVP | Two guardians linked to one child both see the child; a guardian with two children can switch between them in P01. Unlinking removes access at next sync. |
| FR-CP-03 | An admin assigns one or more specialists to a child (case assignment). Only assigned specialists see the child. | W09, W02 | Ad, Sp | B§13 (RBAC), NFR-PRIV-06 | MVP | An unassigned specialist cannot find or open the child in W02, W03 or S01. |
| FR-CP-04 | Every child has an individualized **developmental profile** in W03: strengths and difficulties per domain and skill ID (`TAX§2`), entered by the specialist. | W03 | Sp | B§8 | MVP | The specialist can add, edit and remove strengths/difficulties linked to skill IDs; each entry shows author and date. |
| FR-CP-05 | **Assessment records** are specialist entries only (date, type, summary text, author; optional attached document Later). The app never runs an assessment (D19). | W03 | Sp | B§7 (initial assessments), D19, UI-3 | MVP | No app route produces an assessment record; W03 lists entries with author and date. |
| FR-CP-06 | **Play without assessment (D19):** a child with an empty developmental profile and no assessment record can have a plan and assignments and can play. | W03, W04, W06, C01 | Sp, Ch | D19, UI-3 | MVP | A test child with no assessment record receives an assignment and plays it; nothing blocks or warns the child or guardian. |
| FR-CP-07 | **Staff-only suggestions (D19):** derived hints from play (e.g. "criteria met – ready for review", "many assisted responses on skill X", "no home activity for N days") appear only to assigned specialists in W03 (and W01 list). They never appear in child mode, the parent area, notifications or exported parent reports, and use non-diagnostic wording. | W03, W01 | Sp | D19, UI-3, B§9 | MVP | Suggestions are visible in W03 for an assigned specialist; a guardian and admin account never receive them (checked by negative authorization test); wording review finds no diagnostic terms. |
| FR-CP-08 | **Clinical observations:** the specialist records observations with a visibility flag `private` or `releasable`, optional skill ID, and `source = specialist_observation`. | W03 | Sp | B§7 (clinical observations), PRDR§5, TAX§4.3 | MVP | A private observation is never visible to a guardian; a releasable one becomes visible only after release (FR-PA-04). |
| FR-CP-09 | **Child settings and accommodations** live in the child profile and sync to every device: low-stimulation, high contrast, sound, animation, tap-to-place, numeral style, reinforcement density, hint defaults. The specialist edits all; the guardian edits sound, animation, low-stimulation and high contrast only **[Suggestion – personas Q6 open]**; others are read-only in P05. | W03, P05, A06 | Sp, G | B§7, B§12, PER:C2, PER:S2, D16 | MVP | A setting changed in W03 applies on the child's devices after the next sync; P05 shows specialist-only settings as read-only. |
| FR-CP-10 | The child profile shows plan status, last activity, last sync and the context mix (home / center) at a glance. | W03 | Sp | UI-2, PER:S2 | MVP | Opening W03 shows these four fields for the child. |
| FR-CP-11 | A child record can be deactivated by an admin; a deactivated child disappears from devices at next sync, history is kept. Deletion on request follows the retention policy **[Assumption – pending D7]** (NFR-PRIV-07). | W09 | Ad | B§13 | MVP (deactivate) / Later (deletion workflow) | After deactivation the child is no longer listed in A04, S01, W02. |

---

## 5. Individual plan and goals (`FR-PL`)

| ID | Requirement | Routes | Roles | Source | Priority | Acceptance criterion |
| --- | --- | --- | --- | --- | --- | --- |
| FR-PL-01 | Each child has at most one active plan with goals, review date and author. | W04 | Sp | B§7, B§8, CUR§5.1 | MVP | A second active plan cannot be created for the same child. |
| FR-PL-02 | A goal targets exactly one skill ID (or a sub-skill ID when defined, TAX§2) with a target developmental level and a short goal text. | W04 | Sp | B§8, CUR§5.1, TAX§2 | MVP | A goal cannot be saved without a valid, non-deprecated skill ID. |
| FR-PL-03 | **Mastery criteria per goal are set by the specialist:** which metrics count (e.g. independent accuracy, consistency over sessions), threshold values, number of sessions, which contexts count (home, center). No defaults are pre-filled (NFR-CONT-06). | W04 | Sp | CUR§5.1, CUR§5.5, D6 | MVP | A new goal shows empty criteria fields; the goal is saved only when the specialist fills them or marks "criteria not yet set". |
| FR-PL-04 | **Plan versions:** every saved change creates a new version with author, date and reason; earlier versions are read-only; results stay linked to the version that was active when they happened. | W04, W07 | Sp | CUR§5.3, PRDR§5 | MVP | Changing a goal creates version n+1; version n is still viewable; W07 can filter results by plan version. |
| FR-PL-05 | **Criteria met → ready for review:** when the results of a goal meet the specialist's criteria, the goal is flagged "criteria met – ready for review" in W01/W03/W07. The system never advances the level or closes the goal by itself; the specialist confirms. | W01, W03, W07, BE | Sys, Sp | CUR§5.5, B§8 | MVP | With fictional events meeting the criteria, the flag appears; level and goal state change only after a specialist action. |
| FR-PL-06 | **Review cycle (B§8):** from W07 the specialist updates the plan: keep a goal, change level, swap activities, close a goal, add a goal. | W07 → W04 | Sp | B§8, CUR§5.3, UI-2 | MVP | Each of the five actions is available from W07 and produces a new plan version. |
| FR-PL-07 | **Concurrent edits:** if two specialists edit the same plan, the second save is warned and never silently overwrites the first. | W04 | Sp | PRDR§5 | MVP | Simulated parallel edits produce a conflict message, no data loss. |
| FR-PL-08 | Goals may carry parent-facing text separate from clinical text. | W04, P03 | Sp, G | B§7 (parent: daily and weekly plans) | MVP | Parent sees only the parent-facing text after release (FR-PA-03). |

---

## 6. Activity library and content (`FR-LIB`)

| ID | Requirement | Routes | Roles | Source | Priority | Acceptance criterion |
| --- | --- | --- | --- | --- | --- | --- |
| FR-LIB-01 | **Exercise = engine + configuration + content set** (CAT§1.2). A new exercise needs no code change. | BE, W05 | Ad, Sp | UI-1, B§5, B§6 | MVP | A new activity added as config + content (no app release) is listed in W05 and playable after sync (Gate G3, NFR-MAINT-03). |
| FR-LIB-02 | Every activity carries all brief §6 metadata: domain, target skill(s), developmental level, difficulty, learning objective, instructions (text + audio per locale), number of questions, number of distractors, optional time limit, visual and auditory prompts, hint system, reinforcement, success criteria, accessibility settings, specialist recommendations (schema: CAT§2.2). | W05, BE | Sys | B§6 | MVP | Schema validation rejects an activity missing any of the fields (NFR-MAINT-04); W05 detail shows each field. |
| FR-LIB-03 | The library covers the 25 engines of B§5 (`ENG.*` IDs, CAT§4), built as ~7 families (D15). Each engine declares eligible skill IDs and difficulty dimensions; an activity's primary skill must be eligible. Gap engines #26–#28 are not in the MVP **[Assumption – pending D29]**. | W05, BE | Sys | B§5, D15, D29 | MVP (engines in MVP scope per BK-023) / Later (rest) | Validation rejects an activity whose primary skill is not eligible for its engine. |
| FR-LIB-04 | Specialists search and filter the library by domain, skill ID, developmental level, engine, locale and "suitable for home". No age filter is required; activities are chosen by functional level (B§3). | W05 | Sp, Ad | B§3, B§7 | MVP | Filtering by skill ID returns only activities with that primary or secondary skill. |
| FR-LIB-05 | **Preview mode:** staff can play any approved activity in W05 without recording any child data. | W05 | Sp, Ad | PRDR§5 | MVP | A preview session creates no result event linked to a child. |
| FR-LIB-06 | **Versions:** activities and content sets are versioned; each change increments `version`; assignments store activity and engine versions; result events carry `activityVersion` (NFR-CONT-02). | BE, W05, W06 | Sys | CAT§2.2, PRDR§5 | MVP | Publishing v2 does not alter results recorded with v1; W07 shows the version per result. |
| FR-LIB-07 | **Review lifecycle:** `draft → in_review → approved`, plus `retired` [Suggestion]. Only `approved` versions can be assigned. Reviewer and date are recorded; [Suggestion] author ≠ approver where staffing allows (pending D6). AI-generated content is marked and needs the same approval (B§10). | W10, W05, W06 | Ad, Sp | B§10, CAT§2.2, NFR-CONT-01 | MVP | W06 does not offer draft, in-review or retired versions; approval stores approver and date. |
| FR-LIB-08 | **Content layout (D17):** one config per exercise with per-locale text and audio; the config lists its `locales`; an activity is offered only in the locales it has. | BE, W05, C02, C03 | Sys | D17, NFR-L10N-10 | MVP | An ar-only activity never appears for a child set to en, and W06 warns when assigning it to such a child. |
| FR-LIB-09 | **Authoring [Assumption – pending D28]:** activities are authored as JSON in `content/`, validated in CI; W10 shows review status and publishes approved versions. No builder UI in the MVP. | W10 | Ad | D28, D5 | MVP (JSON + W10) / Later (builder) | A CI-valid, approved activity becomes assignable after an admin publishes it in W10. |
| FR-LIB-10 | Publishing is blocked for any version whose audio is flagged as TTS (D18, NFR-CONT-04) or whose assets lack origin/licence notes (NFR-CONT-05). | W10 | Ad | D18 | MVP | W10 refuses to publish such a version and shows the reason. |
| FR-LIB-11 | When a version is retired, existing assignments keep working until the specialist moves them to another version; the specialist sees a "newer version available" marker. | W04, W06 | Sp | PRDR§5 | MVP | Retiring v1 does not break a child's current assignment; W04 shows the marker. |

---

## 7. Assignment (`FR-AS`)

| ID | Requirement | Routes | Roles | Source | Priority | Acceptance criterion |
| --- | --- | --- | --- | --- | --- | --- |
| FR-AS-01 | A specialist assigns an approved activity version to a child, linked to a plan goal. [Suggestion] For a child without goals yet (D19) the assignment may link only to the activity's skill ID. | W06, W04, W05 | Sp | B§7, B§8, D19 | MVP | The assignment appears in the plan under its goal (or skill) and reaches the child's device after sync. |
| FR-AS-02 | **Place:** center, home or both. Home assignments appear in C03 on guardian-started child mode and in P02; center ones in S01-started child mode. | W06, C03, P02, S01 | Sp | B§2, UI-1, CUR§7 | MVP | A center-only assignment never appears in C03 when child mode was started by a guardian. |
| FR-AS-03 | **Frequency:** times per week and optional days; this builds "today's activities" (C03) and the weekly plan (P02). | W06, C03, P02 | Sp | B§7 (daily activities, daily and weekly plans), CUR§5.1 | MVP | An assignment set to 3×/week on chosen days appears in C03 on those days only. |
| FR-AS-04 | **Per-child overrides within the activity's bounds:** hint levels and triggers, time limit (off by default), number of questions, accessibility (tap-to-place etc.), reinforcement density. | W06 | Sp | B§6, B§7 (personalized difficulty), CAT§2.2 | MVP | Overrides apply only to this child's assignment; the library activity is unchanged. |
| FR-AS-05 | **Difficulty override and lock:** the specialist sets starting difficulty, chooses mode `fixed` (MVP default), `recommend` or `auto_within_bounds` (Later), sets bounds, and can lock the value. A specialist override always wins over any automatic recommendation. | W06, W07 | Sp | B§7 ("override automatic difficulty recommendations"), CAT§2.6, CUR§5.2 | MVP (`fixed`, lock) / Later (`recommend`, `auto_within_bounds`) | With a locked difficulty no recommendation changes the value; changes are logged. |
| FR-AS-06 | **Parent guidance** per home assignment: what it trains, how to help, how long and how often, what to do if the child is frustrated (CUR§7). | W06, P02 | Sp, G | B§7 (parent recommendations), CUR§7 | MVP | Each home assignment shows its guidance in P02 in the guardian's language. |
| FR-AS-07 | The specialist can pause, resume, replace, end or edit an assignment at any time; the device applies the change at the next sync (FR-SY-05); history is kept. | W04, W06, W07 | Sp | UI-2, CAT§3 | MVP | A paused home assignment is gone from C03 after the next sync; history shows who paused it and when. |
| FR-AS-08 | **Free practice [Assumption – pending D27]:** per child, the specialist can switch on free practice (off by default); then C02 also offers approved activities from the worlds the specialist allows; results are tagged `free_practice` and shown to staff only. | W05/W06, C02 | Sp, Ch | D27 | MVP | With the switch off, C02 shows only assigned activities; with it on, free-practice results carry the tag and are excluded from parent views. |
| FR-AS-09 | **Off-screen tasks:** the specialist can assign a real-world task (e.g. motor, daily living) with guidance; the guardian marks it done / not done in P02 (`source = parent_report`). | W06, P02 | Sp, G | B§4F, CUR§7, PER:P2, TAX§4.3 | MVP | The guardian's mark appears in W07 labelled as parent report, separate from game data. |
| FR-AS-10 | W04 lists all of a child's assignments (center and home) with place, frequency, difficulty mode, status and version. | W04 | Sp | UI-2 | MVP | Every active and paused assignment appears with these fields. |

---

## 8. Child mode – Skill Building (`FR-CM`)

All child routes: landscape (D8), calm child-friendly states, no technical errors (SM §1).

| ID | Requirement | Routes | Roles | Source | Priority | Acceptance criterion |
| --- | --- | --- | --- | --- | --- | --- |
| FR-CM-01 | **Child home** shows the child's avatar, a spoken greeting, a "start now" button for today's activities, world tiles, and a journey stage. No time, no streak, no percentage level (D23). | C01 | Ch | B§7, D23 | MVP | C01 contains no clock, duration, streak counter or percentage. |
| FR-CM-02 | **Today's activities** lists the assigned activities due today from the cached plan, in the order the specialist set; the list has an end ("done for today") and does not push the child to continue. | C03, C06 | Ch | B§7, B§11, NFR-SAFE-04 | MVP | After the last item C06 shows the "day completed" variant and no new activity is auto-started. |
| FR-CM-03 | **Skills world:** 9 worlds mapped to the 9 domains (SM §2.6); a world lists the child's assigned activities of that domain; unassigned activities are hidden, not shown as locked **[Assumption – pending D27]**. | C02 | Ch | B§7 (skill-based learning paths), D27 | MVP | A world with no assigned activity shows a calm empty state, not locked items. Without a specialist's plan, a world with more than 12 games shows its topics first (picture tiles, all visible at once): two steps to a game; leaving a game returns to its topic; the next game stays in the topic until its games are finished today, then goes on in the world (BK-143). |
| FR-CM-04 | **Activity details:** goal in child words with audio and a large start button. | C04 | Ch | B§7 (animated instructions) | MVP | Audio plays on open; start button meets the child target size (NFR-A11Y-01). |
| FR-CM-05 | **Activity player** runs the engine lifecycle: `loading`, `intro`, `instructions`, `play`, `hint`, `feedback_positive`, `feedback_try_again`, `timeout` (only if set), `end_reward`, `paused`, `exited_early` (CAT§2.4). | C05 | Ch | CAT§2.4 | MVP | Golden/widget tests cover every state for each MVP engine (NFR-L10N-09). |
| FR-CM-06 | Instructions play as audio automatically; a replay control is always visible during play. | C05 | Ch | B§12, NFR-A11Y-08 | MVP | Replay is reachable in every `play` state. |
| FR-CM-07 | **Hints** follow the shared hint ladder (CAT§2.7) with the levels and triggers of the assignment (button, after N wrong attempts, after idle); any hinted trial is recorded as assisted. | C05 | Ch | B§6, B§9, CUR§6.1 | MVP | Using a hint produces `hint_shown` and sets `assisted = true` on the trial. |
| FR-CM-08 | **No punishment:** a wrong answer gives a neutral "try again" cue with the same trial open; after the configured attempts the engine models the answer and moves on; a timeout moves on gently. No lives, lost stars, buzzers, red crosses or failure screens (NFR-SAFE-02). | C05 | Ch | B§11 | MVP | Test with all wrong answers ends in `end_reward` with stars for completing and no negative element. |
| FR-CM-09 | **Pause and exit:** a pause control opens an overlay with resume and exit, each with a clear picture; exit goes straight back to the child's own page the game was opened from (today, skill world or child home), without A07, because the child stays in child mode (A07 still guards every way out of it, FR-ID-07, FR-CM-17); partial results are kept; no guilt message. | C05 | Ch, G, Sp | CAT§2.4, D11 | MVP | Exiting mid-activity emits `activity_ended` with `completed = false` and keeps earlier trials. |
| FR-CM-10 | **Completion screen:** supportive, non-clinical feedback; stars for completing; no time, no score comparison. | C06 | Ch | B§11, D23 | MVP | C06 shows no duration, no accuracy number, no ranking. |
| FR-CM-11 | **Low-stimulation and high-contrast modes** from the child settings apply to all child screens and engines; sound and animation settings are honoured (behaviour: NFR-A11Y-05 – 07). | C01–C09 | Ch | B§7, B§12, PER:C2 | MVP | Toggling each mode in W03/P05 changes all child screens after sync; item count does not change. |
| FR-CM-12 | **Tap-to-place** replaces dragging when set for the child (NFR-A11Y-09). | C05 | Ch | TAX§4.2, PER:C1, PER:C5 | MVP | Every drag engine is completable by taps alone with the setting on. |
| FR-CM-13 | **Gamification within D23:** stars and personal points for effort and completion, badges for milestones, customisable avatar, positive animations (reducible). No streaks, no leaderboard or comparison, no time shown, the child's level is a journey stage, never a developmental level. | C01, C06, C07, C08, C09 | Ch | B§11, D23 | MVP | No screen shows another child's data, a streak, or a developmental level label. |
| FR-CM-14 | **Achievements:** badges for effort and milestones; no consecutive-days badge. | C07 | Ch | B§11, D23 | MVP | Badge rules contain no day-in-a-row condition. |
| FR-CM-15 | **Rewards and avatar [Assumption – pending D24]:** no store and no spending; avatar items, stickers or characters unlock automatically at milestones; avatar pick on first run. | C08 | Ch | B§11, D24 | MVP | C08 has no balance, price or buy action; reaching a milestone unlocks its item. |
| FR-CM-16 | **My progress:** a picture-based journey (worlds visited, activities done) with no percentages, scores or comparison. | C09 | Ch | B§7 (progress indicators), D23, D19 | MVP | C09 contains no number that expresses accuracy or level. |
| FR-CM-17 | **Protected navigation:** the rail "Settings" item and system back/gestures open A07 or return to C01; nothing in child mode links out of the app without A07. | C01–C09, A07 | Ch | D11, NFR-SAFE-07 | MVP | Navigation test from every child route finds no unguarded exit. |
| FR-CM-18 | Child mode plays cached assigned activities without a connection (FR-SY-01) and never shows technical sync information to the child. | C01–C06 | Ch | D4 | MVP | Airplane-mode test: C03 → C05 → C06 completes; no error text appears. |
| FR-CM-19 | Activity content follows the child's locale and numeral setting (FR-LC-02, FR-LC-03). | C04, C05 | Ch | D16, D17 | MVP | Switching the child's numeral setting changes counting content after sync. |

---

## 9. Center session – specialist tablet (`FR-CS`)

| ID | Requirement | Routes | Roles | Source | Priority | Acceptance criterion |
| --- | --- | --- | --- | --- | --- | --- |
| FR-CS-01 | After PIN, S01 shows the specialist's assigned children and starts child mode for the chosen child with center assignments. | S01, C01 | Sp | D11, PER:S1 | MVP | Only assigned children are listed; start opens C01 for that child. |
| FR-CS-02 | Results of child mode started from S01 carry `context = center_session`; results from guardian-started child mode carry `context = home`. | S01, S02, BE | Sys | CAT§2.5, B§2 | MVP | Each result event has the correct context in a test with both entry paths. |
| FR-CS-03 | **Adult-assisted tag:** during a center session the specialist can mark a trial or round as adult-assisted with one tap (S02); it emits `adult_assist` and the trial counts as assisted. | S02, C05 | Sp | B§9 (responses requiring assistance), CUR§6.1 | MVP | Tagged trials have `assisted = true` and appear as assisted in W07. |
| FR-CS-04 | Full live session management (scheduling, session notes linked to appointments) is out of the MVP (D20). | – | Sp | B§7 (session management), D20 | Later | Not present in MVP builds. |

---

## 10. Results and analytics (`FR-RA`)

| ID | Requirement | Routes | Roles | Source | Priority | Acceptance criterion |
| --- | --- | --- | --- | --- | --- | --- |
| FR-RA-01 | Engines emit the result events of CAT§2.5 (`activity_started`, `trial_result`, `hint_shown`, `adult_assist`, `difficulty_recommendation`, `activity_ended`) with the common fields (`eventId`, `childRef`, `assignmentId`, `planId`, `activityId` + version, `engineId`, `skillIds`, `source`, `context`, timestamps, `queuedOffline`, `appVersion`). | C05, BE | Sys | B§9, CAT§2.5 | MVP | Contract tests check every MVP engine emits each event with all required fields. |
| FR-RA-02 | **All brief §9 metrics are captured or derived** as mapped in the table below (10.1). | C05, BE, W07 | Sys | B§9 | MVP | Each metric in 10.1 is visible in W07 for a fictional child with seeded events. |
| FR-RA-03 | **Per skill:** results are aggregated per skill ID (primary and, labelled separately, secondary) and per goal. | W07, W03 | Sp | B§8, CUR§5.4 | MVP | W07 shows one block per skill ID; secondary-skill data is labelled as such. |
| FR-RA-04 | **No single overall score:** no screen, report or export shows one overall score, percentage or level for a child across skills. | all | Sys | B§8 | MVP | UI and report review finds no cross-skill aggregate number. |
| FR-RA-05 | **Independent vs assisted** are kept apart in every view and count; they are never merged into one accuracy figure without the split shown. | W07, W03, P03 | Sp, G | B§9, PRDR§5, NFR-SAFE-06 | MVP | Every accuracy figure in W07 is shown as independent and assisted values. |
| FR-RA-06 | **Source and context:** every result shows its `source` (`game`, `specialist_observation`, `parent_report`; tag `free_practice` where it applies) and `context` (home / center); views filter by both; figures of different sources are never summed together. | W07, W03 | Sp | TAX§4.3, CAT§2.5, NFR-SAFE-06 | MVP | Filtering by source changes the figures; a parent report never adds to game accuracy. |
| FR-RA-07 | **Development over time:** W07 shows per-skill trends over a selectable period, with plan-version and difficulty changes marked on the timeline. | W07 | Sp | B§9 ("visual reports showing development over time") | MVP | Trend chart for one skill renders with a marker where difficulty changed. |
| FR-RA-08 | **Derived indicators** (performance consistency, error patterns, mastery indicators) are computed on the backend using the specialist's criteria and the engine's error codes; the engine never labels the child. | BE, W07 | Sys | B§9, CAT§2.5 | MVP (consistency, error patterns as counts) / Later (richer pattern analysis, see FR-AI) | With no criteria set, mastery indicators show "criteria not set" instead of a value. |
| FR-RA-09 | **No diagnosis:** results are labelled "practice results" / "indicators"; no norms, percentiles, IQ-like or age-equivalent scores; W07 and every report show a short non-diagnostic notice. | W07, P03, reports | Sys | B§9, D19, NFR-SAFE-05 | MVP | Wording check finds none of the banned terms list (to be agreed with D6); the notice is present. |
| FR-RA-10 | **Not a failure:** `exited_early`, paused and timed-out activities are shown as such, not as failures; response time is data only and never reduces stars or rewards. | W07, C06 | Sys | PRDR§5, B§11 | MVP | An exited activity appears as "stopped early" in W07; star logic ignores response time. |
| FR-RA-11 | Raw trial data is visible only to assigned specialists. | W07 | Sp | NFR-PRIV-13 | MVP | Guardian and admin accounts cannot read trial-level data (negative test). |

### 10.1 Brief §9 metric → where it is captured and shown

| Brief §9 metric | Captured in (CAT§2.5) | Shown in W07 as |
| --- | --- | --- |
| Correct and incorrect answers | `trial_result.outcome` | Counts per skill, split independent / assisted |
| Response time | `trial_result.responseTimeMs` (first, final) | Median and range per skill [Suggestion]; never a penalty |
| Number of attempts | `trial_result.attempts` | Average attempts per trial |
| Independent responses | `trial_result.independent` | Count and share |
| Responses requiring assistance | `trial_result.assisted`, `adult_assist` | Count and share, by hint level / adult assist |
| Number of hints | `hint_shown`, `trial_result.hintsUsed`, `highestHintLevel` | Count per session and per hint level |
| Activity completion | `activity_ended.completed`, trials done/total | Completed / stopped early per assignment |
| Difficulty progression | `activity_started.difficulty`, `difficulty_recommendation` | Difficulty over time on the trend chart |
| Performance consistency | derived on BE | Variation across sessions (method set with D6) |
| Error patterns | `trial_result.errorType`, `chosenOptionId` | Most frequent error types per skill |
| Skill mastery indicators | derived on BE from goal criteria (FR-PL-03) | "Criteria met – ready for review" / "not yet" / "criteria not set" |

---

## 11. Sync (`FR-SY`) – behaviour; mechanics in NFR-OFF-01 – 11

| ID | Requirement | Routes | Roles | Source | Priority | Acceptance criterion |
| --- | --- | --- | --- | --- | --- | --- |
| FR-SY-01 | **Offline play (D4):** assigned activities, content, assets and child settings are cached; cached activities play without a connection. | C01–C06 | Ch | D4, B§14 | MVP | With no network, every cached assigned activity plays end to end. |
| FR-SY-02 | **Queued results:** results are stored locally and sent on reconnect and when the app returns to the foreground; resending never creates duplicates. | BE | Sys | D4, NFR-OFF-02 – 04 | MVP | Killing the app offline and reopening online delivers all events exactly once. |
| FR-SY-03 | **Center sees home results after sync:** W01, W02, W03 and W07 show for each child the last sync time per device and, when known, the number of results waiting. | W01, W02, W03, W07 | Sp | D4, UI-1, NFR-OFF-08 | MVP | After a device syncs, its results and new "last synced" time appear in W07 without a manual refresh step beyond page reload. |
| FR-SY-04 | **Last-synced indicator on the device:** P01 and S01 show "last synced" and pending results; a manual "sync now" is available in P01/A06 [Suggestion]. Child mode shows nothing technical. | P01, S01, A06 | G, Sp | D4, PER:S1 | MVP | Indicator updates after a successful sync; "sync now" triggers a send. |
| FR-SY-05 | **Changes from the center:** plan, assignment and setting changes reach the device at the next sync; the server is authoritative; an activity already started finishes with its old settings and the change applies from the next activity [Suggestion]. | C03, C05, BE | Sys | UI-2, NFR-OFF-06 | MVP | Pausing an assignment while a child is mid-activity does not interrupt the activity; it is gone from C03 afterwards. |
| FR-SY-06 | Results produced with an older activity version or plan version are kept with that version and shown as such. | BE, W07 | Sys | CAT§3, FR-LIB-06 | MVP | A result from v1 played after v2 was published is stored and labelled v1. |
| FR-SY-07 | Staff see a warning for a child whose device has not synced for a period they choose (threshold set by the center, NFR-OFF-11). | W01, W03 | Sp | NFR-OFF-11 | MVP | A seeded device past the threshold appears in the W01 list. |

---

## 12. Specialist monitoring and control of home play (`FR-MON`) – USER_INPUT 2026-12-06 (UI-1, UI-2)

"Control" = the center sees each child's statistics and progress and can change the plan and the assigned activities (UI-2, confirmed by the user).

| ID | Requirement | Routes | Roles | Source | Priority | Acceptance criterion |
| --- | --- | --- | --- | --- | --- | --- |
| FR-MON-01 | **View per child:** the specialist's children list shows, per child, last home activity, last sync, home activities done vs planned this week, and items ready for review. | W01, W02 | Sp | UI-1, UI-2, PER:S2 | MVP | For a seeded child the four values are correct after sync. |
| FR-MON-02 | **View per skill:** for one child, per-skill results (FR-RA-03, table 10.1) with a home / center filter. | W07 | Sp | UI-2, B§8 | MVP | Filtering to "home" shows only `context = home` results. |
| FR-MON-03 | **View per plan and goal:** progress against each goal of the active plan version, with criteria status (FR-PL-05) and the assignments that feed each goal. | W07, W04 | Sp | UI-2, B§8 | MVP | Each goal shows its criteria status and linked assignments. |
| FR-MON-04 | **Drill-down:** from a skill or goal to sessions, then to trials (outcome, attempts, hints, response time, assisted, error type), with context, source and activity version. | W07 | Sp | UI-2, B§9 | MVP | A session opened from W07 lists its trials with these fields. |
| FR-MON-05 | **Home adherence:** planned vs done per assignment and week (from frequency, FR-AS-03), shown without judgement wording. | W07, W04 | Sp | UI-2, CUR§5.1 | MVP | 3×/week planned with 2 sessions done shows "2 of 3". |
| FR-MON-06 | **Change plan:** from the monitoring view the specialist edits goals, criteria, levels and review date (FR-PL-06); a new plan version is created. | W07 → W04 | Sp | UI-2 | MVP | The edit is reachable in one step from W07 and creates a version. |
| FR-MON-07 | **Reassign:** add, pause, replace or remove home assignments and change place and frequency (FR-AS-07); the child's device applies it after sync. | W07 → W06, W04 | Sp | UI-2 | MVP | A replaced home activity shows the new one in C03 after the next sync. |
| FR-MON-08 | **Override difficulty remotely:** set or lock the difficulty of a home assignment (FR-AS-05); applied from the next activity after sync. | W06, W07 | Sp | UI-2, B§7 | MVP | A locked difficulty changed in W06 is used by the next home session. |
| FR-MON-09 | **Adjust accommodations remotely:** change child settings (FR-CP-09) for home devices. | W03 | Sp | UI-2, PER:S2 | MVP | Low-stimulation set in W03 is active on the guardian's device after sync. |
| FR-MON-10 | **Ready-for-review list:** W01 lists goals with criteria met, new home results since the specialist's last review, and long-unsynced devices (FR-SY-07). | W01 | Sp | UI-2, SM W01 | MVP | Each of the three item types appears for seeded data. |
| FR-MON-11 | **Mark reviewed:** the specialist marks new results as reviewed, with an optional note; the item leaves the list. | W01, W07 | Sp | B§8 (specialist review) | MVP | After "mark reviewed" the item is gone from W01 and the review appears in history. |
| FR-MON-12 | Every control action (plan change, reassignment, difficulty override, setting change, release) is logged with author and time (audit: NFR-SEC-09). | BE | Sys | B§13 | MVP | Each action creates an audit entry. |

---

## 13. Parent area (`FR-PA`) – visibility follows **[Assumption – pending D26]** option C

| ID | Requirement | Routes | Roles | Source | Priority | Acceptance criterion |
| --- | --- | --- | --- | --- | --- | --- |
| FR-PA-01 | **Parent home:** child switcher for siblings, a short summary (activities done this week), last synced (FR-SY-04). | P01 | G | B§7 (child progress overview), PER:P1 | MVP | A guardian with two children switches between them; summary updates. |
| FR-PA-02 | **Home activities and weekly plan:** today's and this week's home assignments with frequency and guidance (FR-AS-06); "start child mode" button. | P02 | G | B§7 (assigned home activities, daily and weekly plans) | MVP | P02 lists only home assignments; start opens C01 for the selected child. |
| FR-PA-03 | **Progress [Assumption – pending D26]:** activity done / not done is shown automatically after sync; per-skill progress and goals (parent-facing text) only after the specialist releases them. Plain words, no scores, no comparison with other children. | P03 | G | B§7 (progress overview, progress reports), D26 | MVP | Before release P03 shows only done / not done; after release it shows the released summary. |
| FR-PA-04 | **Recommendations and notes [Assumption – pending D26]:** only observations and recommendations the specialist marks releasable and releases. | P04 | G | B§7 (specialist recommendations), FR-CP-08 | MVP | A private observation never appears in P04. |
| FR-PA-05 | **Release action:** in W07/W03 the specialist releases a per-skill summary or note to guardians; release is logged. | W07, W03 | Sp | D26 | MVP | Released items appear in P03/P04 after the guardian's next sync. |
| FR-PA-06 | **Child settings:** guardian edits the allowed subset (FR-CP-09); specialist accommodations are read-only. | P05 | G | B§12, PER:P1 | MVP | Read-only fields cannot be changed in P05. |
| FR-PA-07 | **Off-screen task feedback:** guardian marks done / not done (FR-AS-09). | P02 | G | PER:P2 | MVP | The mark syncs and appears in W07 as `parent_report`. |
| FR-PA-08 | Guardians never see raw trial data, staff-only suggestions, private observations or free-practice results (NFR-PRIV-13). | P01–P05 | G | D19, D26 | MVP | Negative authorization tests pass. |
| FR-PA-09 | Guardians cannot change plans, goals, assignments or difficulty. | P01–P05 | G | B§7 | MVP | No write action on these resources exists in the parent area or API for G. |
| FR-PA-10 | **Educational guidance:** general how-to-help content per skill or domain beyond per-assignment guidance. | P01, P02, P07, P08 | G | B§7 (educational guidance) | MVP | Idea of the day on P01; P07 lists the ideas and general tips for all worlds, marked as not part of the child's plan (BK-128). The idea of the day comes from another world every day; P07 filters by world and keeps favourites on the device (BK-135). P08 explains every game offered in the app: what it trains and how to help (BK-136). |
| FR-PA-11 | **Messages (BK-030, BK-144):** one text conversation per child between the guardians, the assigned specialists and the administration of the center, with unread marks. The page says who reads and answers, that it is not for emergencies and that answers come in working hours. Admins may answer every family of the center (D83): they read only with a purpose (D41), the answer is shown as from the administration of the center, and their list and menu show which families wait for an answer, without a text. A family can write as long as a specialist or an administrator can answer. | P06, W12 | G, Sp, Ad | B§7, D81 | D81 | Another family, an unassigned specialist, an admin of another center, an admin whose role ended and an anonymous caller read and write nothing; without consent nothing can be sent. |
| FR-PA-12 | **Announcements (BK-030):** draft, published or withdrawn; in Arabic, English or both (a missing language shows the other); to all families (admin) or to the families of chosen children. | P06, W12 | G, Sp, Ad | D81 | D81 | Drafts and withdrawn announcements are never visible to guardians. |
| FR-PA-13 | **Appointments (BK-030):** staff propose date, time, place and purpose; the guardian confirms or asks for another time with a fixed reason and an optional short note; staff propose again or cancel. | P06, W12 | G, Sp, Ad | D81 | D81 | An answer to an older version is refused and the new version is shown. |
| FR-PA-14 | **Documents (BK-030):** staff share a PDF, JPEG or PNG up to 10 MB with one family or (admin) with all. Opened through a link that works for one minute. | P06, W12 | G, Sp, Ad | D81 | D81 | A file cannot be opened by another family or after it was withdrawn (links already given out end after a minute). |
| FR-PA-15 | **Simple forms (BK-030):** questions of three kinds (yes/no, one choice, short text); the family fills a form in once per child; a published form is never changed. | P06, W12 | G, Sp, Ad | D81 | D81 | A second answer for the same child is refused; staff read answers of their assigned children only. |
| FR-PA-16 | Reading the last content of P06 works offline from the encrypted copy (NFR-OFF); sending needs a connection and the page says so. | P06 | G | D4, D81 | D81 | Offline, sending keeps the text and says that nothing was sent. |
| FR-PA-17 | **How it went:** after a home activity done today (game or off-screen task) the guardian may choose ready answers: liked it, was tired, too easy, too difficult, needed help. Optional, no free text, changeable on the same day (D82). | P01, P02, W07 | G, Sp | D82 | MVP | The specialist sees the answers beside the home activity, marked as the family's view and not a measurement; they enter no figure. |

---

## 14. Reports (`FR-RP`)

| ID | Requirement | Routes | Roles | Source | Priority | Acceptance criterion |
| --- | --- | --- | --- | --- | --- | --- |
| FR-RP-01 | On-screen progress report per child and period in W07: per-skill results (10.1), goals, criteria status, observations, contexts. | W07 | Sp | B§7 (progress reports), B§9 | MVP | Report for a chosen period renders per skill. |
| FR-RP-02 | **Printable report** (PDF / print view) per child: per-skill progress, goals, released recommendations, non-diagnostic notice, generated date and author. | W07 | Sp | B§7 (printable reports) | Later | Print view in ar (RTL) and en; no overall score. |
| FR-RP-03 | Parent-facing report export from released content. | P03 | G | B§7 (parent: progress reports) | Later | Only released content included. |
| FR-RP-04 | Admin usage report: active children, assignments, sync health; no clinical data. | W08 | Ad | B§7 (admin: reporting), PER:A1 | Later | Report contains no per-skill result. |
| FR-RP-05 | Every report follows FR-RA-04 (no overall score), FR-RA-05/06 (split and source) and FR-RA-09 (non-diagnostic notice). | all reports | Sys | B§8, B§9 | MVP (applies to FR-RP-01) | Review checklist passes for each report type. |

---

## 15. Admin (`FR-AD`)

| ID | Requirement | Routes | Roles | Source | Priority | Acceptance criterion |
| --- | --- | --- | --- | --- | --- | --- |
| FR-AD-01 | **Users and invitations:** invite, resend, deactivate accounts; assign the fixed roles (no role editor). | W08 | Ad | B§7 (specialist, parent accounts; role-based permissions), D22 | MVP | A deactivated account cannot sign in; roles list has only the fixed roles. |
| FR-AD-02 | **Children and guardians:** create child records, link/unlink guardians, assign specialists (FR-CP-01 – 03). Reception is deferred (D20). | W09 | Ad | B§7 (child accounts), D20 | MVP | All three actions available in W09. |
| FR-AD-03 | **Consent overview:** consent status per child and guardian; exceptions recorded with a note (FR-ID-09). | W09 | Ad | B§13 | MVP | A child without consent is flagged in W09. |
| FR-AD-04 | **Content review and publishing** (FR-LIB-07, -09, -10). | W10 | Ad, Sp | B§7 (activity library, content management), D28 | MVP | Approved version published from W10 is assignable. |
| FR-AD-05 | **Center settings:** center name, default locale, default numeral style for new children (D16), unsynced-device threshold (FR-SY-07). | W08 / W11 | Ad | D16, B§7 (center management) | MVP | New child inherits the default numeral style. |
| FR-AD-06 | Audit log viewer for admins (log itself: NFR-SEC-09). | W08 | Ad | B§13 | Later | – |
| FR-AD-07 | Multi-center management and subscriptions (data model keeps a center boundary now, NFR-SEC-04). | – | Ad | B§2, B§7 | Later | – |
| FR-AD-08 | Center operations (appointments, rooms, finance, reception) are out of scope until after the pilot (D20). | – | – | D20 | Later | – |

---

## 16. Notifications (`FR-NT`)

| ID | Requirement | Routes | Roles | Source | Priority | Acceptance criterion |
| --- | --- | --- | --- | --- | --- | --- |
| FR-NT-01 | Specialists see new home results and review items inside the dashboard (W01 list); no push or email in the MVP. | W01 | Sp | UI-2 | MVP | New synced results appear in W01. |
| FR-NT-02 | **Guardian notifications list:** new home activities assigned, plan changed, recommendation released; new announcement, message, appointment or document of the center (BK-030; the kind only, never the text). Content follows D26. | A08 | G | B§7 (notifications), SM A08 | Later (candidate for MVP, BK-023) | – |
| FR-NT-03 | Push notifications to guardians with no personal or child data in the preview. | A08 | G | B§7, NFR-PRIV | Later | Preview text contains no child name or result. |
| FR-NT-04 | No notifications are addressed to the child, and no engagement nudges ("come back", "don't lose your streak"). | – | Ch | B§11, D23 | MVP (rule) | Notification templates contain no child-directed or streak text. |
| FR-NT-05 | **Reminder of the guardian:** one message a day on this device at the time the guardian chose (BK-136). Off by default; the device asks for permission only when it is turned on; off again at sign-out. | A06 | G | BK-136 | MVP | The text is general: no child name, no result, no days in a row, no pressure. Nothing is sent to a server. |

---

## 17. Localization (`FR-LC`) – quality rules in NFR-L10N-01 – 10

| ID | Requirement | Routes | Roles | Source | Priority | Acceptance criterion |
| --- | --- | --- | --- | --- | --- | --- |
| FR-LC-01 | Arabic (RTL) is the default; each adult chooses ar or en for their own UI (A06, W11); the child's content locale is a child setting. | A06, W11, W03, P05 | all | B§12, CLAUDE.md §10 | MVP | Changing the adult's language does not change the child's content locale, and vice versa. |
| FR-LC-02 | **Audio per locale:** Egyptian Arabic voice for ar, English voice for en (D18: TTS only in drafts); activities exist only in their listed locales (FR-LIB-08). | C04, C05 | Ch | B§12, D17, D18 | MVP | An en child hears English audio; an ar child hears Egyptian Arabic audio. |
| FR-LC-03 | **Numerals per child (D16):** Western or Eastern Arabic numerals in Arabic content, set per child, default from the center (FR-AD-05). Whether the setting also applies to child-mode UI is open (NFR Q6). | W03, W09, P05, C05 | Sp, Ad, Ch | D16 | MVP | Counting activity shows ١ ٢ ٣ or 1 2 3 according to the child's setting. |
| FR-LC-04 | Free text entered by staff (goals, notes, guidance) is stored as written and not machine-translated; staff may enter parent-facing text in both languages [Suggestion]. | W03, W04, W06 | Sp | B§12 | MVP | Guardian sees the text in the language it was written in, or their language if both exist. |
| FR-LC-05 | Dashboard is fully bilingual (ar RTL, en LTR). | W01–W11 | Sp, Ad | B§12, D2 | MVP | Every W route renders in both directions. |

---

## 18. Future AI support (`FR-AI`) – all Later

| ID | Requirement | Routes | Roles | Source | Priority | Acceptance criterion |
| --- | --- | --- | --- | --- | --- | --- |
| FR-AI-01 | Adaptive difficulty **recommendations** shown to the specialist; applied only within bounds and modes the specialist set (FR-AS-05). | W07 | Sp | B§10 | Later | No recommendation applies to a locked assignment. |
| FR-AI-02 | Personalized activity recommendations for the specialist. | W05, W07 | Sp | B§10 | Later | Shown only to staff. |
| FR-AI-03 | Learning pattern analysis and identification of skills needing specialist review, as staff-only suggestions (FR-CP-07). | W03 | Sp | B§10, D19 | Later | Never shown to child or guardian. |
| FR-AI-04 | Automatic exercise generation: output enters `draft`, is marked AI-generated and needs specialist approval before assignment (FR-LIB-07, NFR-SAFE-08). | W10 | Ad, Sp | B§10 | Later | Unapproved AI content cannot be assigned. |
| FR-AI-05 | Arabic speech recognition and pronunciation training support. | C05 | Ch | B§10 | Later | – |
| FR-AI-06 | Report-writing assistance; the specialist edits and signs off. | W07 | Sp | B§10 | Later | No AI text is released without a specialist action. |

AI must support specialists, not replace professional diagnosis or clinical decisions (B§10); child data rules: NFR-PRIV-12.

---

## 19. Traceability matrix (brief sections 6–13 → FR)

| Brief section | Item | FR IDs |
| --- | --- | --- |
| §6 Activity configuration | Metadata fields | FR-LIB-02 |
| | Same engine, many exercises | FR-LIB-01, FR-LIB-03 |
| | Difficulty, hints, time, accessibility per exercise | FR-AS-04, FR-AS-05, FR-CM-07 |
| §7 Child application | Avatar | FR-CM-01, FR-CM-15 |
| | Daily activities, individual plan, skill-based paths | FR-CM-02, FR-CM-03, FR-AS-03 |
| | Interactive games, animated instructions, feedback | FR-CM-04 – FR-CM-10 |
| | Rewards, achievements, progress indicators | FR-CM-13 – FR-CM-16 |
| | Personalized difficulty | FR-AS-04, FR-AS-05 |
| | Accessible navigation, low-stimulation mode | FR-CM-11, FR-CM-12, FR-CM-17 |
| §7 Specialist dashboard | Child profiles, initial assessments | FR-CP-04, FR-CP-05, FR-CP-10 |
| | Intervention plans, developmental goals | FR-PL-01 – FR-PL-08 |
| | Activity assignment, activity configuration | FR-AS-01 – FR-AS-10, FR-LIB-04, FR-LIB-05 |
| | Session management | FR-CS-01 – FR-CS-04 |
| | Skill tracking, performance analytics | FR-RA-01 – FR-RA-11, FR-MON-01 – FR-MON-05 |
| | Progress reports, printable reports | FR-RP-01, FR-RP-02 |
| | Clinical observations, parent recommendations | FR-CP-08, FR-PA-04, FR-PA-05, FR-AS-06 |
| | Override automatic difficulty | FR-AS-05, FR-MON-08 |
| §7 Parent application | Progress overview, progress reports | FR-PA-01, FR-PA-03, FR-RP-03 |
| | Assigned home activities, daily/weekly plans | FR-PA-02 |
| | Specialist recommendations | FR-PA-04 |
| | Educational guidance | FR-AS-06, FR-PA-10, FR-PA-17 |
| | Notifications | FR-NT-02, FR-NT-03, FR-NT-05 |
| | Communication with specialists | FR-PA-11 – FR-PA-16 |
| §7 Administration | Center, specialist, child, parent accounts; RBAC | FR-ID-01 – FR-ID-04, FR-AD-01, FR-AD-02, section 2 |
| | Activity library, content management | FR-LIB-07, FR-LIB-09, FR-AD-04 |
| | Reporting | FR-RP-04 |
| | Multi-center, subscriptions | FR-AD-07 |
| §8 Individual development plan | Assessment → profile → strengths/difficulties | FR-CP-04, FR-CP-05, FR-CP-06 |
| | Goals → assignment → sessions | FR-PL-02, FR-AS-01, FR-CS-01 |
| | Measurement → review → updated plan | FR-RA-03, FR-MON-10, FR-MON-11, FR-PL-05, FR-PL-06 |
| | Individual profile; per-skill progress, no overall score | FR-CP-04, FR-RA-03, FR-RA-04 |
| §9 Performance analytics | All 11 metrics | FR-RA-01, FR-RA-02 (table 10.1), FR-RA-08 |
| | Visual reports over time | FR-RA-07 |
| | Not a validated / diagnostic assessment | FR-RA-09, FR-CP-07, FR-CP-05 |
| §10 Artificial intelligence | Future capabilities | FR-AI-01 – FR-AI-06 |
| | Review before assignment | FR-LIB-07, FR-AI-04 |
| §11 Gamification | Stars, points, badges, characters, avatars, milestones, collections, animations | FR-CM-13, FR-CM-14, FR-CM-15 |
| | No leaderboards, punishment, overstimulation, addictive patterns | FR-CM-08, FR-CM-02, FR-CM-11, FR-NT-04, FR-RA-10 |
| §12 Design and accessibility | Audio and Egyptian Arabic instructions | FR-CM-06, FR-LC-02 |
| | Arabic RTL, optional English | FR-LC-01, FR-LC-05 |
| | Adjustable sound/animation, high contrast | FR-CM-11, FR-CP-09 |
| | Tablet and landscape mobile | NFR-DEV-01 – 03 (non-functional) |
| | Visual design items | BK-019 (design system), NFR-A11Y |
| §13 Privacy and safeguarding | Parental consent | FR-ID-09, FR-AD-03 |
| | Role-based access control, no public profiles | Section 2, FR-ID-03, FR-CP-03, FR-PA-08, FR-RA-11 |
| | Audit logs | FR-MON-12, FR-AD-06 |
| | Data minimisation, retention/deletion | FR-CP-01, FR-CP-11 (+ NFR-PRIV) |
| | Secure storage, encryption, no ads, compliance | NFR-PRIV, NFR-SEC, NFR-SAFE-07 (non-functional) |

---

## 20. Coverage check – USER_INPUT.md

| User input (2026-12-06) | Covered by |
| --- | --- |
| Core principle: ~25 reusable engines produce thousands of exercises by skill, level and individual plan | FR-LIB-01, FR-LIB-02, FR-LIB-03, FR-AS-04, FR-PL-02 |
| A child plays assigned games on a phone (at home) | FR-AS-02, FR-AS-03, FR-CM-02, FR-SY-01 |
| The center sees the child's game statistics | FR-MON-01, FR-MON-02, FR-MON-04, FR-RA-01 – FR-RA-07, FR-SY-03 |
| The center sees plan progress | FR-MON-03, FR-MON-05, FR-PL-05 |
| Control = change the plan (confirmed) | FR-MON-06, FR-PL-04, FR-PL-06 |
| Control = change assigned activities (confirmed) | FR-MON-07, FR-MON-08, FR-MON-09, FR-AS-07 |
| A child without a center diagnosis can still play; suggestions only for staff on the profile (D19) | FR-CP-05, FR-CP-06, FR-CP-07 |
| ChatGPT PRD as input only | Gaps from PRDR§5 adopted: section 2, FR-CP-02, FR-LIB-05, FR-LIB-06, FR-LIB-07, FR-PL-04, FR-CP-08, FR-RA-05, FR-RA-10, FR-PA-03, FR-AS-08 |

All BK-017 acceptance criteria: IDs and brief tracing (sections 3–19); markers (section 1); home-play monitoring and control (section 12).

---

## 21. Open questions

| # | Question | For | Affects |
| --- | --- | --- | --- |
| Q1 | The taxonomy (TAX§4.3) names the source value `app`, the catalog (CAT§2.5) `game`. This document uses `game`. Confirm one value for BK-020. | Orchestrator / user | FR-RA-06, BK-020 |
| Q2 | Can a child without goals (D19) get assignments linked only to a skill ID, or must the specialist always create at least one goal first? | User / clinical owner (D6) | FR-AS-01, FR-CP-06 |
| Q3 | Do home results, free-practice results and repeats of completed activities count toward mastery criteria equally with center results? (CUR§10) | Clinical owner (D6) | FR-PL-03, FR-PL-05, FR-AS-08 |
| Q4 | Which child settings may guardians change? (personas Q6, NFR Q5) | Center | FR-CP-09, FR-PA-06 |
| Q5 | Are printable reports (FR-RP-02) needed for the pilot, or is the on-screen W07 report enough? | User | FR-RP-02, BK-023 |
| Q6 | Are guardian notifications (A08) MVP or later? (SM Q4) | User | FR-NT-02 |
| Q7 | Are off-screen tasks with parent feedback (FR-AS-09) in the MVP? | User / center | FR-AS-09, FR-PA-07 |
| Q8 | May a child repeat a completed activity the same day, and are those results shown separately? | Center | FR-CM-02 |
| Q9 | Which terms are banned in result and report wording (e.g. "score", "level of ability", "delay")? A short list from the clinical owner makes FR-RA-09 testable. | Clinical owner (D6) | FR-RA-09, FR-CP-07 |
| Q10 | Which fields does the child record need beyond the minimal set (FR-CP-01)? Depends on the legal check. | User + legal (D7) | FR-CP-01 |

---

## 22. Assumptions used

- **[Assumption – pending D7]** Consent text, effect of withdrawal, child record fields and deletion workflow (FR-ID-09, FR-CP-01, FR-CP-11).
- **[Assumption – pending D24]** No rewards store; rewards unlock at milestones (FR-CM-15).
- **[Assumption – pending D26]** Option C: done / not done automatic; per-skill progress and notes after release (FR-PA-03 – 05, section 2).
- **[Assumption – pending D27]** Option B: assigned activities plus per-child free practice, off by default; unassigned hidden (FR-AS-08, FR-CM-03).
- **[Assumption – pending D28]** Option A: JSON authoring in `content/`, review and publish in W10 (FR-LIB-09).
- **[Assumption – pending D29]** Gap engines #26–#28 not in the MVP (FR-LIB-03).
- D6 (clinical owner) open: all clinical values (criteria, levels, hint meaning, banned terms) are placeholders filled by specialists.
- D21, D30, D31 do not change functional behaviour; they affect store release and tooling (BK-021).

## 23. Proposed new decisions (for the orchestrator; numbering by the orchestrator)

### PD-1 – Admin access to clinical data
- Outcome: became D32, decided 2026-12-06 – option B (admin sees clinical data; every access logged).
- Question: Should the admin role see children's clinical data (profiles, results, observations), or only accounts, links, consent and content?
- Options: A) No clinical access by role; a person who needs it also holds the specialist role  B) Admin reads all clinical data of the center
- Claude recommendation [Suggestion]: A – least privilege (B§13 RBAC, data minimisation).
- Impact: section 2, FR-AD, BK-020, BK-021 (RLS)

### PD-2 – Child settings editable by guardians
- Outcome: became D33, decided 2026-12-06 – option A (comfort settings only).
- Question: Which child settings may a guardian change at home? (already personas Q6 / NFR Q5; proposed as a decision because it changes permissions)
- Options: A) Comfort settings only (sound, animation, low-stimulation, high contrast)  B) None – specialist only  C) All settings
- Claude recommendation [Suggestion]: A.
- Impact: FR-CP-09, FR-PA-06, BK-020
