# 00 – Product vision and scope

- Backlog: BK-009 · Phase 1 · Batch 02
- Product: **Benaa – بناء** (D9). One modular app; the games module is **تنمية المهارات / Skill Building** (D9, D10). Specialist/admin web dashboard is a separate app (D10; Flutter Web, D2).
- **Update 2026-12-06:** after this document was written the user decided D2 (Flutter Web), D3 (Flutter + Flame where needed), D4 (cache + sync later), D8, D11 (parental gate + specialist PIN), D14 (Supabase), D15–D18, D20, D22, D23. Where the text below calls these open or pending, `docs/project/DECISIONS.md` prevails.
- Sources: `docs/brief-center.md` (center brief), `docs/brief.md` (project plan), `docs/project/DECISIONS.md`, `docs/project/USER_INPUT.md`, `docs/01-market-analysis.md`, `docs/03-skill-taxonomy.md`
- Status: Draft for user review

Labels (CLAUDE.md, section 10): **[Suggestion]** = Claude's proposal, not a requirement from the brief or a user decision. **[Unverified]** = a claim that could not be confirmed. **[Assumption – pending Dx]** = work that proceeds on an open decision.
No Facebook page analysis was done (D12).

---

## 1. Vision

**Vision statement.** Benaa is a structured, bilingual (Arabic first, English) developmental platform for Benaa Center that connects children, specialists and parents around each child's individual development plan. Specialists assign skill activities, children practise them in the center and at home under parental supervision, and every result is tracked per skill so the specialist can review progress and update the plan. It is "not simply a collection of children's games" but "a structured developmental platform" (center brief, section 2), and it should later be able to serve other rehabilitation centers (center brief, section 2).

**Context – the center's slogan:** «احنا بنبني مع بعض» (Egyptian Arabic, roughly "we build together"; center brief, section 1). The product name Benaa / بناء ("building") and the slogan describe the same idea: the child, the family and the specialist build skills together. [Suggestion] Use this as the product's tone of voice: collaborative, encouraging, never clinical or competitive.

---

## 2. Problem and opportunity

**Problem (from the center brief).** Benaa Center serves children with developmental delays, learning disabilities, attention difficulties, autism spectrum disorder, speech and language difficulties and intellectual disabilities (center brief, sections 1 and 3). Practice between sessions happens at home, but the center has no structured digital way to assign activities by skill and level, collect performance data from home practice, and review it against the child's individual plan (center brief, sections 7–9).

**Opportunity (from `docs/01-market-analysis.md`, section 4; all points there are marked [Suggestion] interpretations of the cited sources):**

| Finding in 01-market-analysis.md | What it means for Benaa |
| --- | --- |
| No special-needs app checked states Egyptian Arabic audio (point 1) | Egyptian Arabic voice instructions are a clear point of difference |
| No Arabic product found that joins the whole loop: plan → play → per-skill data → specialist review → home plan (point 2) | The full loop for an Arabic-speaking center is the main opportunity |
| Specialists already record prompt levels, independence and mastery in ABA tools (point 3) | Record the same data automatically in the engines |
| Mixed privacy signals in leading apps (point 5; risk 4) | A clear "no ads, no tracking, minimal data" position builds trust |
| Offline is a paid extra in some apps (point 6) | Offline play with sync as a core feature (D4 open) |
| Leading apps advertise large libraries; Arabic content is the bottleneck (risk 8) | Data-driven engines are the answer; content production is the real constraint |

Market risks to keep in mind (same document, section 6): overclaiming clinical value, short-lived Arabic apps, strong free alternatives, voice quality, and the Egyptian PDPL Executive Regulations timing.

---

## 3. Core principle

From the user (`docs/project/USER_INPUT.md`, 2026-12-06), quoted word for word:

> وأهم حاجة في المشروع من وجهة نظري هي بناء Game Engine قابل لإعادة الاستخدام. بدل ما نبرمج 500 لعبة منفصلة، نبرمج حوالي 25 محرك ألعاب، ونستخدمهم لإنتاج آلاف التدريبات المختلفة حسب المهارة والمستوى والخطة الفردية لكل طفل

> don't forget this part here, and that maybe for a kid that we have assigned some kind of games, he played it on the phone, and no, we from cancel, no, I mean we from the center we can control his statistics of the games and of this plane.

What this means for the product (interpretation recorded in USER_INPUT.md, still to be confirmed by the user):

1. **Reusable engines are the most important part.** About 25 data-driven game engines (center brief, section 5) produce thousands of different exercises by skill, level and each child's individual plan. A new exercise is new JSON configuration and content, not new code.
2. **The center monitors home play.** A child plays assigned activities on a phone or tablet, for example at home. The specialists at the center see and manage that child's game statistics and plan progress from the dashboard. When home results reach the center depends on the offline/sync strategy (D4).

---

## 4. Users, roles and places of use

| Role | Who | Main needs (center brief, section 7) | Where |
| --- | --- | --- | --- |
| **Child** | Ages about 3–12 (brief calls this "suggested initial"); activities assigned by functional and developmental level, not age alone (section 3) | Avatar, daily activities, individual plan, skill paths, games with audio instructions, feedback, rewards, low-stimulation mode | Center sessions with a specialist; home under parental supervision |
| **Parent / guardian** | The child's family | Progress overview, assigned home activities, daily/weekly plan, specialist recommendations, reports, guidance, notifications, later communication with specialists | Home, on the same Benaa app (parent area) |
| **Specialist** | Speech, cognitive, behavioural and learning-difficulty specialists at the center | Child profiles, assessments, individual plans and goals, activity assignment and configuration, session management, per-skill analytics, observations, reports; manual override of difficulty | Center; web dashboard (and [Suggestion] a fast child-switching mode on center tablets, D11) |
| **Admin** | Center management | Accounts (specialist, child, parent), role-based permissions, activity library and content management, reporting; multi-center and subscriptions later | Web dashboard |

**Places of use**
- **Center sessions:** a specialist works with one child, often on a center tablet shared by several children (shared-device question D11).
- **Home:** the child plays assigned activities under parental supervision, often on a family phone or tablet that the parent also uses.

---

## 5. Product structure

Decided by the user (D9, D10, 2026-12-06):

```
Benaa – بناء  (one Flutter app, Arabic RTL default + English)
├── Module: تنمية المهارات / Skill Building   (child role: game engines, plan, rewards)
├── Parent area                                (parent role: progress, home plan, recommendations)
└── Future modules, e.g. communication with parents (D9: "potrebbe essere che in futuro lo utilizziamo anche per comunicare con i parenti")

Specialist / admin dashboard  (separate web app; Flutter Web, D2)
Backend: BaaS (D1); Supabase (D14)
```

- Features shown depend on the role (child, parent, specialist).
- **Change from the brief:** the center brief lists a separate child application and parent application and the name "Benaa Kids – بناء كيدز" (sections 2 and 7). The user decided on the name **Benaa – بناء** (D9) and **one modular app** (D10: "Un'unica app Benaa a moduli"). The brief is kept unchanged; the decisions take precedence.
- The brief's suggested stack (Spring Boot + PostgreSQL, section 14) is replaced for the MVP by a BaaS (D1: "Supabase/Firebase (BaaS)").

---

## 6. Goals and success indicators

Goals are taken from the brief. **All indicators and targets below are [Suggestion]**; no target is a fact or a commitment. Numbers marked "target" are proposals for the user and the clinical owner (D6) to accept, change or drop, ideally before the pilot (Phase 5).

### 6.1 Product goals
| Goal (source) | Indicator [Suggestion] | Target [Suggestion] |
| --- | --- | --- |
| Reusable, data-driven engines (core principle; brief section 5) | New exercises created from JSON only, no code change (this is Gate G3 in PLAN.md) | G3 passed for the 5 MVP engines |
| Full loop works (brief section 8) | Specialist assigns → child plays → per-skill result visible to specialist and parent (Gate G4) | G4 passed in both languages |
| Accessible, bilingual child experience (brief section 12) | Every MVP screen works in Arabic RTL and English LTR on the device matrix (CLAUDE.md section 9) | 100% of MVP screens with approved screenshots |
| Home practice reaches the center (core principle) | Share of assigned home activities whose results reach the dashboard | To be set after D4 |

### 6.2 Clinical support goals
| Goal (source) | Indicator [Suggestion] | Target [Suggestion] |
| --- | --- | --- |
| Progress measured per skill, not one overall score (brief section 8) | Every result event carries a skill ID from `03-skill-taxonomy.md` | All results |
| Specialists stay in control (brief sections 7, 10) | Specialist can override any automatic difficulty recommendation | Available in MVP |
| Useful data for review (brief section 9) | Specialists in the pilot rate the per-skill reports as useful for plan updates (short survey) | To be set with D6 |
| Safe content (brief section 10) | Share of assigned activities that passed specialist review | 100% |

### 6.3 Business goals
| Goal (source) | Indicator [Suggestion] | Target [Suggestion] |
| --- | --- | --- |
| Adoption inside Benaa Center (pilot, PLAN.md P5) | Number of children with an active plan in the app; number of specialists using the dashboard weekly | To be set by the user |
| Family engagement at home | Share of families with at least one completed home activity per week | To be set by the user |
| Scalable to other centers later (brief section 2) | Architecture keeps a center/tenant boundary in the data model even if MVP has one center | Decided in BK-020/BK-021 |
| Trust | Zero third-party ad or tracking SDKs; consent recorded for every child | Always |

[Suggestion] Engagement indicators must never be pushed by addictive patterns (brief section 11). "More play time" is not a goal in itself.

---

## 7. Principles and non-negotiables

From the center brief and CLAUDE.md section 10:

1. **No diagnosis claims.** Game results are practice data, never an independently validated psychological or diagnostic assessment (brief section 9). This applies to the UI, reports and marketing text (01-market-analysis.md, risk 1).
2. **No leaderboards, no punishment, no ads, no addictive patterns, no excessive stimulation** (brief sections 11 and 13). Rewards (stars, badges, avatars, milestones) are personal and positive only.
3. **Privacy and safeguarding:** parental consent, secure storage, role-based access, data minimisation, encryption, audit logs, retention and deletion policies, no public child profiles, no unnecessary sensitive data, Egyptian data protection law and GDPR where applicable (brief section 13). No child personal data in logs (CLAUDE.md).
4. **Accessibility:** large touch targets, clear typography, minimal distractions, optional animations, adjustable sound and animation, high-contrast mode, optional low-stimulation mode (brief sections 7 and 12).
5. **Arabic first:** Arabic RTL is the default, English optional (brief section 12; CLAUDE.md). All UI text in ARB files.
6. **Egyptian Arabic audio instructions** for children (brief section 12).
7. **AI supports specialists.** AI never replaces diagnosis or clinical decisions; AI-generated rehabilitation content is reviewed by a specialist before it is assigned (brief section 10).
8. **Digital complements physical practice**, especially for motor skills (brief section 4F).
9. **Child-first design,** not a generic school-management dashboard (brief section 12); visual identity from the Benaa Center logo (D12).
10. **Avoid unnecessary architectural complexity in the MVP** (brief section 14).

---

## 8. Scope

### 8.1 In scope (overall product)
- The Benaa app with the Skill Building module (child) and parent area; specialist/admin web dashboard (D10).
- A library of about 25 reusable, data-driven game engines (brief section 5) with configurable activity metadata (section 6).
- The 9 developmental domains of the brief (section 4); 64 skills defined in `docs/03-skill-taxonomy.md`.
- Individual development plan workflow: assessment → profile → strengths/difficulties → goals → assignment → sessions → measurement → specialist review → updated plan (brief section 8).
- Per-skill performance analytics and visual reports over time (brief section 9).
- Gamification without competition (brief section 11).
- Privacy and safeguarding features (brief section 13).
- Offline activities with synchronisation (brief section 14; extent open in D4).
- Later: AI features (brief section 10), multi-center and subscriptions (brief section 7, admin), communication module (D9, D10).

### 8.2 Out of scope / non-goals
- **Diagnosis or validated assessment** by the app (brief section 9). The brief lists IQ and psychological assessments as center services (section 1); the app may store specialist assessment notes [Suggestion], but does not run or score these tests.
- **Replacing the specialist** or physical therapy (brief sections 4F and 10).
- Competitive features between children, ads, public profiles (brief sections 11 and 13).
- A generic school-management system as the child experience (brief section 12).
- Facebook page analysis (D12).
- Separate child and parent apps; the name "Benaa Kids" (D9, D10).
- Copying protected content from external programmes (Portage, VB-MAPP, ABLLS, PECS); mapping only, after a licence check (01-market-analysis.md, point 4).
- [Suggestion] Own Spring Boot backend in the MVP (replaced by BaaS, D1).

### 8.3 MVP preview
From the project plan (`docs/brief.md`, "MVP scope", marked [Suggestion] there). **Final MVP scope is decided in BK-023 (`docs/14-mvp-scope.md`) and frozen at Gate G1.** The table is adjusted for D10 (one app instead of child and parent apps).

| In MVP (preview) | Later |
| --- | --- |
| Arabic + English, RTL/LTR, logo-based theme | Multi-center, subscriptions |
| Skill Building module: avatar, daily activities, stars, low-stimulation mode | Unlockable characters, collections |
| 5 engines: memory cards, odd one out, match identical, sort into categories, sound–picture match (to be confirmed by specialists) | Remaining 20 engines |
| Specialist dashboard: child profile, goals, assign activities, per-skill results, override difficulty | Printable reports, full session management |
| Parent area: progress overview, home activities, specialist notes | In-app chat with specialists / communication module |
| Roles: admin, specialist, parent, child | Fine-grained permissions, audit UI |
| Offline play with sync (extent per D4) | AI: adaptive difficulty, Arabic speech recognition |
| Parental consent, encryption, role-based access | Full commercial onboarding |

Core MVP loop: **specialist assigns → child plays (center or home) → results tracked per skill → specialist reviews and parent sees progress.**

---

## 9. Challenges to the brief [Suggestion]

The center brief asks to "challenge the proposed requirements, identify missing features … and suggest improvements" (section 15). All points in this section are Claude's proposals.

### 9.1 Missing or undefined items
| # | Gap | Why it matters | Proposal |
| --- | --- | --- | --- |
| 1 | **Content capacity for a one-person team** (D5: "Solo io con Claude Code") | 25 engines need thousands of images and audio clips in two languages, plus specialist review (brief.md, Risks; 01-market-analysis.md, risk 8). Claude Code cannot record Egyptian Arabic voice or replace specialist review. | Size content per MVP skill, not per engine; define who records audio and who reviews (BK-026, BK-027); start content production early (brief.md). |
| 2 | **Consent flow** | Brief lists "parental consent" only. Who signs, for which data, how consent is withdrawn and data deleted are not defined. PDPL treats children's data as sensitive with guardian consent (01-market-analysis.md, section 5; partly [Unverified] there). | Define consent in the NFR (BK-018) after the legal check (D7). |
| 3 | **Mastery definition** | Brief asks for "skill mastery indicators" (section 9) but defines none; the taxonomy leaves it to the clinical owner (03-skill-taxonomy.md, section 5). | Specialists set mastery criteria per skill/level; the app only applies them. |
| 4 | **Shared devices** (D11 open) | One app for child, parent and specialist means a child can reach adult areas on a family or center tablet. | Parental gate + specialist PIN with fast child switching (D11 recommendation; user comment "La 2 ci sta"). |
| 5 | **Clinical owner** (D6 open) | Gate G1 needs specialist approval of the taxonomy; every activity needs review. | Name one owner with a fixed weekly review slot (brief.md, Risks). |
| 6 | **Data protection licensing and hosting** (D7 open) | Reported licence requirements for controllers and for transfers to cloud hosting outside Egypt (01-market-analysis.md, section 5, CMS source) may affect the BaaS region (D14). | Legal check before Phase 2. |
| 7 | **"Initial assessments" and "printable reports"** in the dashboard | Could be read as the app performing assessments, which conflicts with the no-diagnosis rule. | Treat as specialist-entered records and practice-data summaries with a clear disclaimer. |
| 8 | **Level definitions** | "Developmental level" and "difficulty level" are required on every activity but not defined (03-skill-taxonomy.md, section 5). | Clinical owner defines levels before content production. |
| 9 | **Who sees home results, and when** | Core principle (center monitors home play) depends on sync timing and on what parents are told about data sharing. | Cover in D4 and the consent text. |

### 9.2 Requirements that are risky for the MVP
| Requirement (brief) | Risk | Proposal |
| --- | --- | --- |
| All 25 engines and 9 domains | Scope creep; MVP never ships (brief.md, Risks) | 5 engines in MVP; others after the pilot |
| Speech recognition and pronunciation for Arabic (section 10) | Hard for Egyptian Arabic and children's speech; quality and privacy (voice data) risk | Later phase, after a feasibility check |
| Automatic exercise generation with AI (section 10) | Every item still needs specialist review; adds load for a one-person team | Later; specialist review workflow first (BK-027) |
| Adaptive difficulty (section 10) | Needs mastery and level definitions first | MVP: specialist sets difficulty manually; recommendations later |
| Multi-center and subscriptions (section 7) | Adds tenancy and billing complexity | Keep a center boundary in the data model; no UI in MVP |
| Full offline (section 14) | Sync conflicts and complexity | Cache assigned activities and queue results (D4 option C recommended) |
| Interactive stories, tracing, mazes (section 5) | Need more assets or real-time rendering (D3) | Not in MVP |
| Communication with specialists (section 7, parent app) | Moderation, response-time expectations, data protection | Future communication module (D9, D10) |

---

## 10. Constraints and dependencies

**Constraints**
- Team: the user alone with Claude Code (D5). No GitHub access; local git only (CLAUDE.md section 1).
- Backend: BaaS (D1).
- Content: Egyptian Arabic audio, original illustrations (user creates images with ChatGPT, CLAUDE.md section 7), specialist review.
- Legal: Egyptian PDPL 151/2020 and Executive Regulations (reported enforcement from 1 Nov 2026, per CMS source in 01-market-analysis.md); Apple Kids Category and Google Play Families rules (same document, section 5).

**Open decisions and their impact**

| ID | Topic | Impact on vision and scope |
| --- | --- | --- |
| D2 | Dashboard technology | How much code is shared with the app; effort for a one-person team |
| D3 | Game framework | Which engines are feasible early (maze, tracing) |
| D4 | Offline strategy | When the center sees home play (core principle); MVP complexity |
| D6 | Clinical owner | Gate G1, taxonomy approval, mastery and level definitions, content review |
| D7 | Hosting and data protection | Where data lives, licences, consent design; may delay launch |
| D8 | Orientation per module/role | Layouts and screenshot matrix for all UI items |
| D11 | Role lock on shared devices | Safety of the single-app design (D10) at home and in the center |
| D14 | Supabase or Firebase | Data model and hosting region; linked to D7 |

[Assumption – pending D4] This document assumes home results reach the dashboard after the device syncs, not in real time.
[Assumption – pending D11] This document assumes the adult areas of the app are protected from the child role.

---

## 11. Glossary

| Term | Meaning in this project |
| --- | --- |
| **Engine (game engine)** | Reusable, data-driven game type (for example memory cards, sort into categories). It contains the interaction logic, scoring, hints and feedback, and reads its content from configuration. About 25 are planned (brief section 5). |
| **Activity / exercise** | One playable instance of an engine, defined by configuration (JSON) and content (images, audio, text per locale): domain, target skill, level, difficulty, instructions, number of items and distractors, hints, reinforcement, success criteria, accessibility settings (brief section 6). New activities need no new code. |
| **Individual plan** (individual development / intervention plan) | The child's plan set by a specialist: goals written against skill IDs and the activities assigned for center and home practice; reviewed and updated after measurement (brief section 8). |
| **Skill ID** | Stable identifier of a skill in the taxonomy, format `DOMAIN.SKILL` (for example `COG.MEM`), the same in every language (`docs/03-skill-taxonomy.md`). Activities, goals, results and reports refer to it. |
| **Session** | A period of practice: [Suggestion] either a specialist-led session at the center or a home practice session under parental supervision; results are linked to the session and its context (center or home). |
| **Result event** | One recorded data point from play, stored with the activity's skill ID(s): correct or incorrect, response time, attempts, independent or assisted response, hints used, completion (brief section 9). Practice data, not a diagnosis. |
| **Module** | A part of the Benaa app with its own features, shown by role (Skill Building now; communication later) (D10). |
| **Specialist review** | A specialist checks activities (including AI-generated content) before they are assigned, and reviews results to update the plan (brief sections 8 and 10). |
