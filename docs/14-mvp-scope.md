# 14 – MVP scope

- Backlog: BK-023 · Phase 1 · Batch 05
- Status: **Draft – to be signed by the user at Gate G1.** Until then every scope choice here is a **[Suggestion]**.
- Sources: `docs/brief.md` (MVP table, phases), `docs/brief-center.md` sections 5–14, `docs/00-vision-scope.md` 8.3 and 9, `docs/04-game-engine-catalog.md` sections 5 and 7, `docs/07-sitemap.md`, `docs/08-functional-requirements.md`, `docs/09-non-functional-requirements.md`, `docs/20-prd-review.md`, `docs/project/DECISIONS.md`, `docs/project/USER_INPUT.md`, `docs/project/PLAN.md`.
- Stories: `docs/13-epics-user-stories.md` and `docs/project/_proposed_backlog_batch05.md` (BK-035 – BK-082 MVP, BK-083 – BK-094 Later). Order and relative size: `docs/15-roadmap.md`.

Markers: **[Suggestion]** = Claude's proposal · **[Unverified]** = not confirmed · **[Assumption – pending Dx]** = follows Claude's recommended option for an open decision.

---

## 1. What the MVP must prove

The MVP proves the loop the user asked for (USER_INPUT 2026-12-06, "control" confirmed):

> **Specialist assigns → child plays at home on a phone or tablet → the center sees statistics per skill and per plan → the specialist changes the plan and the activities.**

The parent sees home activities and what the specialist releases (D26). The loop runs in Arabic (RTL, default) and English (LTR), on phones and tablets (CLAUDE.md section 9), offline at home with sync later (D4).

```mermaid
flowchart LR
    A["Specialist - dashboard<br/>W04 plan, W05 library, W06 assign"] --> B[("Backend<br/>Supabase, D14")]
    B -->|next sync, D4| C["Child device - Benaa app<br/>C01 home, C03 today, C05 play"]
    C -->|result events queued, sent on reconnect| B
    B --> D["Specialist - W01 review list<br/>W07 per skill and per goal"]
    D -->|change plan, reassign, override difficulty| A
    D -->|release, D26| E["Parent - P02 home activities<br/>P03 progress, P04 notes"]
    E -->|start child mode, gate D11| C
```

Second purpose: prove the **core principle** – a new exercise is JSON + content, no code (Gate G3) – with 5 engines on 3 shared families (D15).

---

## 2. In / out

### 2.1 In the MVP [Suggestion]

| Area | In the MVP | Source | Stories |
| --- | --- | --- | --- |
| Languages and layout | Arabic RTL default + English LTR; phone and tablet; child mode landscape, parent portrait on phone (D8); logo-based tokens; low-stimulation and high-contrast modes | brief.md MVP table, B§12, D8, D43, D46 | BK-039, BK-066 |
| Roles | Child (no own login), guardian, specialist, admin; roles from the account (D22) | brief.md, D22 | BK-040 |
| Access | Invitation-only accounts, parental gate, specialist PIN with fast child switching (D11) | D11, FR-ID | BK-040 – BK-043 |
| Consent and privacy | Guardian consent per child, RLS, encrypted local queue, no child data in logs, no third-party analytics, audit log, deletion on request | B§13, NFR-PRIV, NFR-SEC | BK-036, BK-041, BK-047, BK-079, BK-080 |
| Child mode (Skill Building) | Home, today's activities, skills world (assigned + free practice if switched on, D27), activity details, player, completion, achievements, automatic rewards and avatar (D24), my progress journey | brief.md, D23, D24, D27 | BK-063 – BK-067 |
| Engines | 5 engines on families F1 Choice, F2 Pairing, F3 Slots (section 4) | brief.md, D15 | BK-052 – BK-059 |
| Content | JSON in `content/`, validated in CI, published as immutable versions from W10 (D28); MVP content minimum (section 5) | D17, D18, D28 | BK-053, BK-060 – BK-062 |
| Offline | Cache of assigned activities and content; results queued and synced later; sync status visible (D4) | D4 | BK-050, BK-051 |
| Specialist dashboard | Children list, child profile, assessment records and observations (entries, D19), staff-only suggestions, plan and goals with versions and own mastery criteria, library and preview, assign and configure, per-skill and per-goal results, ready-for-review list, control actions, release to parents | brief.md, B§7–9, D19, D26 | BK-048, BK-049, BK-068 – BK-074 |
| Difficulty | Specialist sets and locks difficulty (`fixed`); no automatic changes | VIS§9.2, FR-AS-05 | BK-052, BK-070 |
| Center session | Center results tagged; adult-assisted tag | FR-CS | BK-043, BK-078 |
| Parent area | Parent home with child switcher, home activities and weekly plan with guidance, progress (done/not done automatic; per-skill after release, D26), notes, comfort settings (D33) | brief.md, D26, D33 | BK-066, BK-075 – BK-077 |
| Admin | Users and invitations, children and guardians, specialist assignment, consent overview, center settings, content review and publish; admin can read clinical data, logged (D32) | brief.md, D32 | BK-046, BK-047, BK-062 |
| Results | Per skill, independent vs assisted apart, source and context, trends, on-screen report; no overall score; "practice results", never a diagnosis | B§9, D19 | BK-071, BK-072 |
| Pilot readiness | Privacy texts, security and RLS review, backups and restore test, error reporting without PII, pilot builds | NFR-SEC-14, NFR-REL | BK-079 – BK-081 |

### 2.2 Out of the MVP (Later or not planned)

| Item | Status | Source |
| --- | --- | --- |
| Remaining 20 engines (presets on F1–F3 and families F4–F7, incl. Flame trace/maze) | Later, after the pilot | brief.md, D3, D15 · BK-084, BK-085 |
| Gap engines #26–#28 | After the pilot, with clinical-owner approval | D29 · BK-086 |
| Facial emotions engine (domain G) | Later – **candidate swap-in** if specialists ask (section 4) | catalog Q16 · BK-083 |
| Guardian notifications (A08, push) | Later [Suggestion] | FR Q6, SM Q4 · BK-087 |
| Printable reports, parent report export, admin usage report, audit viewer UI | Later [Suggestion] (on-screen report is in) | brief.md, FR Q5 · BK-088 |
| Off-screen tasks and general parent guidance content | Later [Suggestion] – candidate | FR Q7 · BK-090 |
| AI: difficulty recommendations, automatic generation, speech recognition, report help | Later | brief.md, VIS§9.2 · BK-089 |
| Activity builder screen | Later | D28 · BK-092 |
| Automated retention jobs and data export | Later (deletion on request is in) | NFR-PRIV-07 · BK-091 |
| Multi-center UI and subscriptions | Later (tenant boundary in the model now, NFR-SEC-04) | brief.md · BK-093 |
| Switch access, whole-hand tap tolerance | Later | NFR-A11Y-10, -14 · BK-094 |
| MFA for staff | Later unless verified and cheap [Unverified] | NFR-SEC-11 |
| Communication module (messages to specialists) | Future module | D9, D10 · BK-030 |
| Center operations: reception, appointments, rooms, finance | After the pilot | D20 |
| Full live session management | Later | FR-CS-04 |
| Rewards store, streaks, time shown to the child, leaderboards | **Not planned** | D23, D24, NFR-SAFE |
| App running assessments or diagnoses | **Not planned** | B§9, D19 |
| Self-registration, free role picker | **Not planned** | D22, FR-ID-01 |
| App web build for parents | Not planned for the MVP [Suggestion] | architecture Q5 |

---

## 3. Routes in the MVP

34 routes of `docs/07-sitemap.md`: A01 – A07, C01 – C09, P01 – P05, S01 – S02, W01 – W11. A08 Notifications is Later [Suggestion]. Each route is built with the standard states (loading, empty, error, offline, permission denied) from BK-039.

---

## 4. The 5 MVP engines – proposal to be confirmed by specialists

**[Assumption – pending D6]** No clinical owner is named yet (D6 open: "Te lo dico più avanti"). The five below are the project plan's pick (`docs/brief.md`: "my pick … the center's specialists should confirm them"). They are a proposal until the specialists confirm them.

| # | Engine (brief section 5) | Engine ID | Family | Domains (primary) | Typical primary skills | Story |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Find the odd one out | `ENG.ODD_ONE_OUT` | F1 Choice | A, C | `COG.CLS`, `COG.LOG`, `VIS.DSC` | BK-055 |
| 2 | Match sounds with pictures | `ENG.SOUND_PICTURE` | F1 Choice | D, E | `AUD.REC`, `AUD.ENV`, `LNG.REC`, `LNG.VOC` | BK-056 |
| 3 | Match identical objects | `ENG.MATCH_IDENTICAL` | F2 Pairing | C | `VIS.MAS`, `VIS.DSC` | BK-057 |
| 4 | Memory matching cards | `ENG.MEMORY_CARDS` | F2 Pairing | A, C | `VIS.MEM`, `COG.MEM` | BK-058 |
| 5 | Sort objects into categories | `ENG.CATEGORY_SORT` | F3 Slots | A, C | `COG.CLS`, `VIS.MAS` | BK-059 |

Why these [Suggestion]: simple tap/drag interactions; they cover domains A, C, D and E; they need only three families, which also proves the shared framework and unlocks about 18 of the 25 engines as later presets (catalog 5.3).

Known gap: no engine for domain G (social and emotional); B, F, H, I only as secondary skills or content (catalog section 7).

**What the specialists confirm (one short session) [Suggestion]:**
1. Keep the five, or swap one. The cheapest swap is `ENG.EMOTION_FACES` (F1 preset, size S, BK-083) in place of `ENG.MEMORY_CARDS` or `ENG.MATCH_IDENTICAL` (both F2, overlapping domain C). If memory cards is swapped out, F2 is still needed for match identical.
2. The primary MVP skill per engine (section 5).
3. Levels and starting parameters for the MVP content (catalog Q10, Q21).

**If D6 is still open when Phase 3 starts:** building the three families can start, because they are needed whatever the final pick; content (BK-061) and the specialist approval of each engine cannot be completed (see `docs/15-roadmap.md` section 9).

---

## 5. Content minimum for the MVP [Suggestion]

Principle from the curriculum (02-curriculum.md section 8): a few skills fully covered rather than all skills thinly; reuse picture banks; Arabic first. Numbers below are proposals for the user and the clinical owner, not requirements.

| Item | Minimum [Suggestion] |
| --- | --- |
| MVP skills | One primary skill per MVP engine, chosen by the specialists. Example only: `COG.CLS` (odd one out), `AUD.ENV` or `LNG.VOC` (sound–picture), `VIS.MAS` (match identical), `VIS.MEM` (memory cards), `COG.CLS` or `VIS.MAS` (sorting) |
| Activities | At least **2 approved activities per engine** (e.g. two developmental levels or two content sets), **≥ 10 activities** in total, each with all brief section 6 metadata |
| Levels and criteria | Developmental levels and difficulty settings for these activities defined by the clinical owner; mastery criteria are entered per goal by the specialist (FR-PL-03), never defaulted |
| Pictures | One shared, tagged picture bank reused across the five engines (everyday categories such as food, animals, clothes, household objects – categories to be chosen with the specialists), created via asset requests (D25), no text in images, low-stimulation-safe |
| Sounds | Environmental/animal sounds for `ENG.SOUND_PICTURE` with a source and licence note per file (NFR-CONT-05) |
| Arabic audio | Recorded Egyptian Arabic for every released instruction, hint prompt, feedback phrase and spoken item name (D18, NFR-L10N-05); TTS only in drafts |
| English | English text for every MVP activity. English **audio**: either recorded for the same activities, or the activity lists `locales: ["ar"]` only (FR-LIB-08). **Open question for the user:** do pilot families need English? |
| Review | Every MVP activity `approved` by a specialist before it is published (NFR-CONT-01; workflow in BK-027 / `docs/18-specialist-review.md`) |
| Parent guidance | Short "how to help" text per home assignment, written by the specialist (FR-AS-06) |

Who records the voice and who reviews is the main content risk (D5, D6, D18; `docs/17-content-production.md`).

---

## 6. Platforms and environment

- Benaa app: Android and iOS/iPadOS phones and tablets; minimum OS versions fixed in BK-081 (NFR-DEV-06).
- Dashboard: Flutter Web on current browsers and tablet landscape (D2).
- Backend: Supabase (D14); region and hosting only after the legal check (D7).
- Pilot distribution: private/unlisted [Assumption – pending D30, recommended option C].

---

## 7. Gate acceptance criteria

### 7.1 Gate G1 – what the user signs (end of Phase 1)

PLAN.md: "specialist approves the skill taxonomy; MVP scope frozen". The user signs that:

- [ ] The 20 discovery documents (`docs/00` – `docs/19`) are accepted as the working basis (changes after G1 go through section 9).
- [ ] The in/out list of section 2 is accepted, including the choices on the candidates (BK-083 emotions, BK-087 notifications, BK-088 printable reports, BK-090 off-screen tasks).
- [ ] The 48 MVP stories (BK-035 – BK-082) are accepted as the MVP backlog; the 12 Later stories stay Later.
- [ ] The 5 MVP engines are accepted **as a proposal**, to be confirmed by the specialists (section 4).
- [ ] The content minimum of section 5 is accepted as the target, including the English question.
- [ ] The gate criteria G2 – G4 below are accepted.
- [ ] The roadmap order (`docs/15-roadmap.md`) is accepted; batches after G1 are planned in PLAN.md.
- [ ] **Clinical part:** the clinical owner (D6) approves the skill taxonomy (`docs/03-skill-taxonomy.md`).

**[Suggestion] if D6 is still open at G1:** the user can sign G1 for the product scope ("G1-scope") and leave the taxonomy approval as an open condition ("G1-clinical") that must be met before content is approved in Phase 3 (BK-061) and before the specialist confirms the engines. This keeps Phase 2 moving (it has no clinical content) without pretending the taxonomy was approved. This split is a proposal for a new decision; only the user decides.

### 7.2 Gate G2 – Foundations (end of Phase 2)

PLAN.md: "login and child profile work end to end in both languages". Proposed checks [Suggestion]:

- [ ] An admin invites a guardian and a specialist; both sign in on the app; the admin and the specialist sign in on the dashboard (BK-040, BK-045, BK-046).
- [ ] The admin creates a fictional child, links the guardian, assigns the specialist (BK-047); the guardian gives consent (BK-041); the specialist opens the child profile (BK-048).
- [ ] The guardian starts child mode and can leave it only through the adult gate; the specialist unlocks with PIN and switches child (BK-042, BK-043).
- [ ] RLS tests pass for every role, incl. negative tests; audit log records the steps above (BK-036).
- [ ] The offline cache and outbox pass their integration tests with fake data (BK-050).
- [ ] All screens above have approved goldens in ar and en on the device matrix; CI guard checks are green (BK-038, BK-039).
- [ ] No real child data anywhere.

### 7.3 Gate G3 – Game engines (end of Phase 3)

PLAN.md: "new exercises created from JSON only, with no code change". Proposed checks:

- [ ] The G3 integration test passes: a new activity JSON for an existing preset is validated, published and played, with no `.dart` file changed (BK-060).
- [ ] Live demonstration: the user (or Claude Code on the user's request) adds one new exercise in `content/` only; CI validates it; it is published to staging and played on a device.
- [ ] The 5 MVP engines pass the shared contract suite and have approved goldens of start, play, hint, correct, try-again and end states in ar and en, phone and tablet landscape (BK-055 – BK-059).
- [ ] The 5 engines are confirmed by the specialists (D6).
- [ ] MVP content set (section 5) is authored; at least the activities used in the G4 test are `approved` with recorded Egyptian Arabic audio (BK-061).

### 7.4 Gate G4 – MVP (end of Phase 4)

PLAN.md: "specialist assigns, child plays, parent sees results per skill". Proposed checks – the full loop, in Arabic and in English, with fictional data:

- [ ] A specialist creates a plan with a goal per skill and assigns an MVP activity for home (BK-068 – BK-070).
- [ ] The child's device, **offline**, shows it in today's activities; the child plays it to the end and once exits early (BK-063, BK-065).
- [ ] Back online, the results reach the dashboard; W01 lists them; W07 shows them per skill and per goal, independent vs assisted apart, context "home" (BK-071 – BK-073).
- [ ] The specialist changes the difficulty and replaces an activity; the device applies it at the next sync (BK-074).
- [ ] The parent sees "done" automatically and the per-skill summary only after the specialist releases it; the parent never sees raw trials or staff-only suggestions (BK-075 – BK-077).
- [ ] A center session on a shared tablet with two children keeps their data apart and tags results as center session (BK-078).
- [ ] Low-stimulation and high-contrast modes work in child mode (BK-066).
- [ ] No screen shows a diagnosis, an overall score, a streak, a time to the child or a comparison between children.
- [ ] All MVP screens have approved screenshots; security review and backup restore done (BK-080).

### 7.5 Pilot entry (start of Phase 5) [Suggestion]

- [ ] D7 legal check done: hosting region, consent text, licences; privacy texts in the app (BK-079, BK-080).
- [ ] D21 bundle ID, D30 distribution and D31 error reporting decided; pilot builds installed (BK-081).
- [ ] D6 clinical owner named, with a review slot during the pilot (BK-082).

---

## 8. Success indicators for the pilot

Indicators and targets are those of `docs/00-vision-scope.md` section 6 (all [Suggestion]); the user and the clinical owner set the targets before the pilot (BK-082). No market or clinical outcome is claimed.

---

## 9. What "frozen" means after G1 [Suggestion]

1. **The in/out list and the 48 MVP stories are the MVP.** Nothing enters the MVP without a written change.
2. **Change request:** a new item enters the MVP only through (a) a new backlog item, (b) a user decision recorded in `DECISIONS.md` word for word, and (c) a named item of similar size that moves to Later. The roadmap is updated by the orchestrator.
3. **Not a scope change:** bug fixes; changes requested at visual approval (CLAUDE.md section 6, new linked item); splitting a story into smaller ones; clinical data (levels, criteria, content items), which is data, not scope; answers to open decisions that only confirm an [Assumption].
4. **An open decision that is answered differently from the assumption** (e.g. D7 forces hosting in Egypt, D6 swaps an engine) is handled as a change request, with its impact listed.
5. **Later items** stay in the backlog with `scope:later`; they are re-planned only after the pilot report (BK-082).
6. Documents stay editable for corrections; a correction that changes scope follows point 2.

---

## 10. Decisions applied and still open

Applied (decided): D1, D2, D3, D4, D5, D8 – D20, D22 – D29, D32 – D38, D43 – D46.

| Open | Effect on the MVP | Handling |
| --- | --- | --- |
| D6 Clinical owner | Taxonomy approval (G1), engine confirmation, levels, content review, banned terms | [Assumption – pending D6]; G1 split proposal (7.1) |
| D7 Hosting and data protection | No real child data, consent and privacy texts, production region | [Assumption – pending D7]; blocks pilot entry |
| D21 Bundle ID | Before the first store or test-distribution upload | [Assumption – pending D21] |
| D30 Store category | Pilot distribution, store rules | Build to Kids/Families rules anyway [Assumption – pending D30] |
| D31 Crash reporting | Error reporting in pilot builds | [Assumption – pending D31] option A |
| D39 Libraries | All Phase 2 code | [Assumption – pending D39] option A |
| D40 – D42 | RLS details, PIN storage | Recommended options [Assumption] |

---

## 11. Open questions

1. Do pilot families need English (text and audio), or is the pilot Arabic-only with English UI available for adults?
2. Accept the G1 split (G1-scope now, G1-clinical before content approval) if D6 stays open?
3. Keep the five engines as proposed, or swap in emotions (BK-083) already now, before the specialists see them?
4. Candidates: notifications (BK-087), printable reports (BK-088), off-screen tasks (BK-090) – confirm Later?
5. How many children, families and specialists for the pilot (needed for BK-082 and the content minimum)?

## 12. Assumptions

- [Assumption – pending D6] Five engines as in section 4; content numbers in section 5 are placeholders until the clinical owner reviews them.
- [Assumption – pending D7] Development and G2–G4 use fictional data only; the pilot waits for the legal check.
- Content production capacity (voice, review) is covered by `docs/17-content-production.md` and `docs/18-specialist-review.md` (BK-026, BK-027, same batch); where they differ, those documents prevail for production details.
