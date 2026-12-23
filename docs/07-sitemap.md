# 07 – Application sitemap

- Backlog: BK-016 · Phase 1 · Batch 03 · Visual: yes (this document defines UI navigation, so the user must approve it, CLAUDE.md section 6)
- Sources: `docs/20-prd-review.md` section 4 (34 consolidated MVP routes), `docs/project/DECISIONS.md`, `docs/05-personas.md`, `docs/00-vision-scope.md`, `docs/04-game-engine-catalog.md` (section 2.4, lifecycle), `design/references/BK-032/`
- Decisions applied: D2 (Flutter Web dashboard), D4 (play offline, sync later), D8 (orientation), D10 (one modular app), D11 (parental gate + specialist PIN), D19 (no diagnosis in the app), D20 (center operations after the pilot), D22 (roles from the account), D23 (gamification limits)
- Open decisions that change the map: D24, D26, D27, D28. Where they matter, this document follows Claude's recommendation and marks it **[Assumption – pending Dxx]**.
- Route IDs are working IDs and are **[Suggestion]**. Arabic screen names are **[Suggestion]** (MSA) until the clinical owner (D6) and the user check them. The child nav rail labels come from reference BK-032_03.

---

## 1. Structure overview

```
Binaa – بناء  (one Flutter app, D10; Arabic RTL default + English LTR)
├── Shared / auth            A01–A08   splash, welcome, sign in, profile picker, consent, settings, adult gate
├── Module: تنمية المهارات / Skill Building  (child mode, landscape, D8)   C01–C09
├── Parent area               P01–P08   (portrait on phone, both on tablet, D8)
├── Specialist tablet tools   S01–S02   (center tablet, PIN, D11)
├── [Future] Communication module      messaging, notes to specialist (BK-030; D9)
└── [Future] Center operations         appointments, sessions, finance, reception (D20: after the pilot)

Web dashboard  (separate Flutter Web app, D2; web and tablet landscape)
├── Specialist  W01–W07   home, children, child profile, plan, library, assign, progress
├── Admin       W08–W10   users and invitations, children and guardians, content review
├── Shared      W11–W12   account settings, contact with families
└── [Future] Center manager, reception, finance, reports workflow, content builder (D20, D28)
```

Notes
- **Roles come from the account (D22).** There is no free role picker. A child has no login of their own: child mode is started from an adult account (guardian or specialist) and left only through the adult gate (D11).
- **Admin works on the web (D2).** [Suggestion] If an admin-only account signs in to the app, the app shows a short "use the dashboard" message and a sign-out button.
- **No diagnosis (D19).** No app screen runs a test or shows a clinical result. Assessments are specialist entries in W03.
- **Standard states for every route [Suggestion]:** loading, empty, error with retry, offline (cached content, "will sync later" per D4), permission denied, validation error, success. Child screens use calm, picture-based versions of these states and never show technical errors.

```mermaid
flowchart TB
    subgraph APP["Binaa app - one Flutter app, D10"]
        SH["Shared and auth A01-A08"]
        CM["Skill Building - child mode C01-C09"]
        PA["Parent area P01-P05"]
        ST["Specialist tablet tools S01-S02"]
        FCOM["Future: Communication module"]
        FOPS["Future: Center operations, D20"]
    end
    subgraph WEB["Web dashboard - Flutter Web, D2"]
        WS["Specialist W01-W07"]
        WA["Admin W08-W10"]
        WC["Account settings W11"]
        FWEB["Future: manager, reception, finance, builder"]
    end
    BE[("Backend - Supabase, D14")]
    SH --> CM
    SH --> PA
    SH --> ST
    PA --> CM
    ST --> CM
    CM -. "result events, synced later, D4" .-> BE
    PA <--> BE
    ST <--> BE
    WS <--> BE
    WA <--> BE
    classDef future fill:#eeeeee,stroke:#9e9e9e,color:#757575,stroke-dasharray: 5 5
    class FCOM,FOPS,FWEB future
```

---

## 2. Route table

Orientation (D8): child mode is **landscape** on phone and tablet; parent screens are **portrait on phone, both on tablet**; other app screens are free ("resto libero"); the dashboard is **web and tablet landscape**. "Free" means the screen supports both orientations.

Roles: **G** guardian/parent, **Sp** specialist, **Ad** admin, **Ch** child (no account; a child profile opened from G or Sp).

### 2.1 Binaa app – shared / auth

| ID | Screen (en / ar) | Roles | Module | Orientation | Entry → exit | Scope | Reference | Decision notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A01 | Splash / شاشة البداية | all | Shared | Free | App start → A02 (no session) or A04 (session restored) | MVP | – | Restores session, loads cached content (D4) |
| A02 | Welcome / مرحبًا | all | Shared | Free | A01 → A03 | MVP | BK-032_01 | Short "about" text included |
| A03 | Sign in / تسجيل الدخول | G, Sp, Ad | Shared | Free | A02 → A05 (first run) or A04; sub-flows: password recovery, accept invitation | MVP | – | [Suggestion] accounts created by the center by invitation; no open self-registration |
| A04 | Profile picker / اختيار الملف | G, Sp, Ch | Shared | Free | A03 / A01 → P01, S01 or C01 | MVP | BK-032_02 (adapted) | **D22**: shows only the account's roles and linked children; reception, center manager and system-admin cards removed (D20, D2). Picking a child starts child mode |
| A05 | Consent / الموافقة | G | Shared | Free | First guardian sign-in → A04; later view/withdraw from A06 | MVP | – | Legal text pending D7 |
| A06 | Settings / الإعدادات | G, Sp | Shared | Free | P01 / S01 menu → back | MVP | – | Language, sound, animation, low-stimulation, high contrast, profile, help, about, sign out; for guardians on phones and tablets an optional reminder, off at first (BK-136) |
| A07 | Adult gate or specialist PIN (dialog) / بوابة الكبار أو رمز الأخصائي | G, Sp | Shared | Follows host screen | Every exit from child mode and every entry to an adult area → target screen or back to child mode | MVP | – | **D11**: parental gate for guardians, PIN for specialists |
| A08 | Notifications / الإشعارات | G | Shared | Free | P01 bell → item target | **Candidate** (MVP or later, BK-023) | – | No personal data in previews; content follows D26 |

### 2.2 Binaa app – child mode (Skill Building / تنمية المهارات)

All child routes: role Ch, landscape (D8), nav rail visible on C01, C02, C07, C08, C09; hidden in C04–C06 (focus mode) [Suggestion].

| ID | Screen (en / ar) | Rail item | Entry → exit | Scope | Reference | Decision notes |
| --- | --- | --- | --- | --- | --- | --- |
| C01 | Child home / الرئيسية | Home / الرئيسية | A04, P02 "start child mode", S01 → C03, C02, rail | MVP | BK-032_03 | **D23**: "المستوى الثاني 65%" replaced by a journey stage; no time; no streak; points and badges are personal only (no leaderboard) |
| C02 | Skills world (9 worlds) → world detail / عالم المهارات | Skills / المهارات | Rail or C01 world tiles → C04 | MVP | BK-032_05 | 9 worlds = 9 domains (table 2.6). **[Assumption – pending D27]** option B: worlds show assigned activities; free practice only when the specialist switches it on for this child (off by default). [Suggestion] unassigned activities are hidden, not shown as locked. **BK-143** (approved by the user): a world with more than 12 games (today Thinking and Shapes & colours) first shows its topics as picture tiles, then the games of a topic; back goes one step at a time; never with a specialist's plan |
| C03 | Today's activities (sheet over C01) / تدريب اليوم | – | C01 "Start now" → C04 | MVP | part of BK-032_03 | Assigned activities for today, from the cached plan (D4) |
| C04 | Activity details / تفاصيل النشاط | – | C03, C02 → C05; back → previous | MVP | BK-032_04 (memory cards) | Goal in child words, audio, big start button |
| C05 | Activity player / اللعب | – | C04 → C06; pause → resume or back to the child's own page (C01, C03 or the skill world) | MVP | BK-032_06 (odd one out) | Engine lifecycle (catalog 2.4): instructions, play, hint, feedback, pause. No punishment. Leaving a game stays inside child mode, so no A07 (FR-CM-09) |
| C06 | Activity completed / أحسنت! | – | C05 → C03 next activity, C01 | MVP | BK-032_07 | Supportive, non-clinical; **D23** no time shown; "day completed" variant |
| C07 | Achievements / إنجازاتي | Achievements / إنجازاتي | Rail → back | MVP | BK-032_08 | Badges for effort and milestones; **D23** no consecutive-days element |
| C08 | Rewards and avatar / مكافآتي | Rewards / مكافآتي | Rail; first-run avatar pick → C01 | MVP | BK-032_09 | **[Assumption – pending D24]** option B: no store and no spending; rewards (avatar items, stickers) unlock automatically at milestones. Avatar pick on first run |
| C09 | My progress / تطوري | My progress / تطوري | Rail → back | MVP (**new ID**, refinement of 20-prd-review) | rail item in BK-032_03; no own reference | Journey map in pictures (worlds visited, activities done); no percentages, no scores, no comparison (D23, D19). In 20-prd-review this was the "journey" tab of C07; the reference rail gives it its own item |
| – | Settings (rail item) / الإعدادات | Settings / الإعدادات | Rail → A07 → P05 (guardian) or S01 (specialist) | MVP | rail item in BK-032_03 | Not a child screen: the rail item opens the adult gate (D11) |

### 2.3 Binaa app – parent area

All parent routes: role G; portrait on phone, both on tablet (D8); entered from A04 or from child mode through A07.

| ID | Screen (en / ar) | Entry → exit | Scope | Decision notes |
| --- | --- | --- | --- | --- |
| P01 | Parent home / الرئيسية | A04, A07 → P02–P05, A06, A08, child switcher (A04) | MVP | Child summary header with child switcher (siblings) |
| P02 | Home activities and weekly plan / أنشطة المنزل والخطة الأسبوعية | P01 → "start child mode" → C01 | MVP | "How to help" guidance per activity (curriculum 7); off-screen task feedback; after an activity done today, optional ready answers to "How did it go?", also on P01 (D82, BK-136); tile to P08 |
| P03 | Progress / التقدم | P01 → back | MVP | **[Assumption – pending D26]** option C: activity done / not done shown automatically after sync; per-skill progress and goals only after the specialist releases them. Plain words, no scores to compare |
| P04 | Recommendations and notes / التوصيات والملاحظات | P01, A08 → back | MVP | Only notes the specialist marks releasable (**[Assumption – pending D26]**) |
| P05 | Child settings / إعدادات الطفل | P01, child rail Settings via A07 → back | MVP | Child-mode access, sound, animation, low-stimulation, numerals (D16); specialist accommodations read-only [Suggestion] |
| P06 | Contact with the center / التواصل مع المركز | P01 → its four pages | D81 (BK-030) | Hub with four tiles and what is new. Pages: announcements, messages (with the child's specialists; says it is not for emergencies and who reads), appointments (confirm or ask for another time), documents and forms (a form is filled in once). Not reachable from child mode |
| P07 | Ideas to play together / أفكار للعب معًا | P01 → P08, back | MVP | Off-screen ideas and general tips for all worlds (BK-128); choose a world; favourites kept on the device (BK-135) |
| P08 | What each game is for / فائدة كل لعبة | P02, P07 → back | MVP | The games by world, each with what it trains and how to help; general advice, no codes (BK-136) |
| – | Invoices, reports | – | Later | D20 (operations), reports after pilot |

### 2.4 Binaa app – specialist tablet tools

Role Sp; center tablet; [Suggestion] landscape (child mode runs in landscape, D8).

| ID | Screen (en / ar) | Entry → exit | Scope | Decision notes |
| --- | --- | --- | --- | --- |
| S01 | Specialist unlock and child switcher / دخول الأخصائي واختيار الطفل | A04 or A07 (PIN) → C01 for the chosen child; A06 | MVP | **D11**: fast switching between children on a shared tablet; only assigned children |
| S02 | Center session overlay / جلسة المركز | Runs over C05 → S01 at the end | MVP | Results tagged `center_session`; one-tap "adult-assisted" tag; full live session mode later |

### 2.5 Web dashboard (Flutter Web, D2)

Orientation: web and tablet landscape. [Suggestion] MFA for specialist and admin accounts.

| ID | Screen (en / ar) | Roles | Entry → exit | Scope | Decision notes |
| --- | --- | --- | --- | --- | --- |
| W01 | Specialist home / الرئيسية | Sp | Sign in → W02, W03, W07 | MVP | "Ready for review" list, recent home activity |
| W02 | Children / الأطفال | Sp | W01 → W03 | MVP | Assigned cases only |
| W03 | Child profile (tabs) / ملف الطفل | Sp | W02 → W04, W06, W07 | MVP | Overview, assessment records (specialist entries, D19), observations (private / releasable, D26), recommendations, staff-only suggestions (D19) |
| W04 | Plan / الخطة | Sp | W03 → W05/W06 | MVP | Goals per skill ID, mastery criteria (values by D6), review date, versions |
| W05 | Activity library and preview / مكتبة الأنشطة | Sp, Ad | W04, menu → W06 | MVP | Preview records no child data; **[Assumption – pending D27]** per-child free-practice switch set here or in W06 |
| W06 | Assign and configure (side panel) / إسناد وضبط النشاط | Sp | W04, W05 → W04 | MVP | Place (center / home), frequency, difficulty override or lock, parent guidance |
| W07 | Progress and results / التقدم والنتائج | Sp | W01, W03 → W04 (update plan) | MVP | Per skill and goal; independent vs assisted kept apart; source and context; **[Assumption – pending D26]** "release to parent" action |
| W08 | Admin – users and invitations / المستخدمون والدعوات | Ad | Admin menu | MVP | 4 fixed roles; no role editor |
| W09 | Admin – children and guardians / الأطفال وأولياء الأمور | Ad | Admin menu | MVP | Create child records, link guardians, assign specialist (reception deferred, D20) |
| W10 | Admin – content review / مراجعة المحتوى | Ad (Sp reviewers) | Admin menu | MVP | **[Assumption – pending D28]** option A: content is authored as JSON in `content/`, validated in CI; this screen shows review status and publishes approved versions. No builder UI |
| W11 | Account settings / إعدادات الحساب | Sp, Ad | User menu | MVP | Language, MFA |
| W12 | Contact with families / التواصل مع العائلات | Sp, Ad | Menu (with a count: unread messages for specialists, families waiting for an answer for admins) | D81 (BK-030) | Tabs: messages, announcements, appointments, documents, forms. Specialists: families of their assigned children; admins: all families, and conversations and answers only after giving a purpose (D41) |
| – | Finance, reception, staff ops, reports workflow, assessment templates, content builder | – | – | Later | D20, D19, D28; see 20-prd-review 4.6 |

### 2.6 Skills worlds → domains (reference BK-032_03 / _05)

| World (ar, from reference) | World (en) [Suggestion] | Domain code |
| --- | --- | --- |
| عالم التفكير | Thinking world | `COG` |
| عالم التركيز | Focus world | `ATT` |
| عالم الأشكال والألوان | Shapes and colours world | `VIS` |
| عالم الأصوات | Sounds world | `AUD` |
| عالم الكلام | Talking world | `LNG` |
| عالم الحركة | Movement world | `MOT` |
| عالم المشاعر | Feelings world | `SOC` |
| عالم التعلم | Learning world | `ACA` |
| عالم الاستقلالية | Independence world | `DLS` |

### 2.7 Changes to the 20-prd-review IDs

- **C09 My progress added** (the reference nav rail has "تطوري" as its own item). Total: 8 shared + 9 child + 5 parent + 2 specialist + 11 web = **35 routes** (A08 still a candidate).
- C07 keeps badges and milestones only; the journey tab moves to C09.
- Child rail "Settings" is not a route: it opens A07 and leads to P05 or S01.
- All other IDs are unchanged.

---

## 3. Navigation diagrams

### 3.1 Top-level navigation per role after sign-in (D22)

```mermaid
flowchart TD
    A01["A01 Splash"] -->|no session| A02["A02 Welcome"]
    A01 -->|session restored| A04
    A02 --> A03["A03 Sign in"]
    A03 -->|first guardian sign-in| A05["A05 Consent"]
    A05 --> A04
    A03 --> A04{"A04 Profile picker: roles from the account"}
    A04 -->|guardian| P01["P01 Parent home"]
    A04 -->|linked child| C01["C01 Child home - child mode"]
    A04 -->|specialist| S01["S01 Specialist unlock and child switcher"]
    A04 -->|admin only| MSG["Use the web dashboard message"]
    S01 -->|choose child| C01
    P01 -->|start child mode| C01
    C01 -->|exit| A07{"A07 Adult gate or PIN"}
    A07 -->|guardian passes| P01
    A07 -->|specialist PIN| S01
    A07 -->|fails or cancel| C01
    WEB["Web dashboard sign-in"] -->|specialist| W01["W01 Specialist home"]
    WEB -->|admin| W08["W08 Admin"]
    classDef gate fill:#fde7f3,stroke:#b0307a
    class A07 gate
```

### 3.2 Child mode with protected exit (D11)

Nav rail items from reference BK-032_03 (RTL order top to bottom: Home, Skills, My progress, Achievements, Rewards, Settings).

```mermaid
flowchart LR
    subgraph RAIL["Child nav rail"]
        R1["Home - الرئيسية"]
        R2["Skills - المهارات"]
        R3["My progress - تطوري"]
        R4["Achievements - إنجازاتي"]
        R5["Rewards - مكافآتي"]
        R6["Settings - الإعدادات"]
    end
    R1 --> C01["C01 Child home"]
    R2 --> C02["C02 Skills world - 9 worlds"]
    R3 --> C09["C09 My progress"]
    R4 --> C07["C07 Achievements"]
    R5 --> C08["C08 Rewards and avatar"]
    R6 --> A07{"A07 Adult gate or PIN"}
    C01 -->|Start now| C03["C03 Today's activities"]
    C03 --> C04["C04 Activity details"]
    C02 -->|assigned or free practice, pending D27| C04
    C04 --> C05["C05 Activity player"]
    C05 --> C06["C06 Activity completed"]
    C06 -->|next| C03
    C06 -->|done| C01
    C05 -->|pause, exit| C01
    A07 -->|guardian| P05["P05 Child settings or P01"]
    A07 -->|specialist| S01["S01 Child switcher"]
    A07 -->|cancel| C01
    C08 -. "store removed, pending D24" .- STORE["Rewards store"]
    classDef gate fill:#fde7f3,stroke:#b0307a
    classDef future fill:#eeeeee,stroke:#9e9e9e,color:#757575,stroke-dasharray: 5 5
    class A07 gate
    class STORE future
```

The child cannot leave child mode, open settings or reach adult areas without A07. The Android back button and system gestures inside child mode go to C01 or open A07 [Suggestion]; OS-level screen pinning is a device setting the center may use [Suggestion].

### 3.3 Activity flow (assignment to specialist review)

```mermaid
flowchart TD
    W06["W06 Specialist assigns activity"] --> SYNC1["Device sync: plan and content cached, D4"]
    SYNC1 --> C03["C03 Today's activities"]
    C03 --> C04["C04 Activity details"]
    C04 --> INS["C05 instructions: audio plays, replay button"]
    INS --> PLAY["C05 play: one trial"]
    PLAY -->|hint button or auto| HINT["Hint: next ladder level, trial marked assisted"]
    HINT --> PLAY
    PLAY -->|correct| POS["Positive feedback"]
    PLAY -->|wrong| TRY["Neutral try again: no buzzer, no lost stars, no lives"]
    TRY -->|attempts left| PLAY
    TRY -->|attempt limit reached| MODEL["Engine models the answer"]
    PLAY -->|time limit set and reached| TOUT["Gentle move-on, recorded as timed out"]
    POS --> NEXT{"More trials?"}
    MODEL --> NEXT
    TOUT --> NEXT
    NEXT -->|yes| PLAY
    NEXT -->|no| REWARD["End reward: stars for completing, no ranking"]
    REWARD --> C06["C06 Activity completed"]
    PLAY -->|pause| PAUSE["Pause overlay"]
    PAUSE -->|resume| PLAY
    PAUSE -->|exit| EXIT["Exited early: partial results kept, no guilt message"]
    C06 --> Q["Result events queued on device"]
    EXIT --> Q
    Q -->|online or app to foreground| BE[("Backend stores events, de-duplicated")]
    BE --> W01["W01 Ready for review list"]
    W01 --> W07["W07 Progress and results"]
    W07 --> W04["W04 Plan updated by specialist"]
    W07 -. "release, pending D26" .-> P03["P03 Parent progress"]
    W04 --> W06
```

### 3.4 Parent area

```mermaid
flowchart TD
    IN["A04 guardian or A07 from child mode"] --> P01["P01 Parent home"]
    P01 --> SW["Child switcher - siblings"]
    SW --> P01
    P01 --> P02["P02 Home activities and weekly plan"]
    P01 --> P03["P03 Progress"]
    P01 --> P04["P04 Recommendations and notes"]
    P01 --> P05["P05 Child settings"]
    P01 --> A06["A06 Settings"]
    P01 -.-> A08["A08 Notifications - candidate"]
    P02 -->|start child mode| C01["C01 Child home"]
    P03 --- V1["Done or not done: automatic after sync"]
    P03 --- V2["Per-skill progress: after specialist release, pending D26"]
    P01 --> P06["P06 Contact with the center"]
    P01 -.-> OPS["Invoices - after pilot, D20"]
    classDef future fill:#eeeeee,stroke:#9e9e9e,color:#757575,stroke-dasharray: 5 5
    classDef assumption fill:#fff4e5,stroke:#e08a00
    class OPS,A08 future
    class V2 assumption
```

### 3.5 Web dashboard

```mermaid
flowchart LR
    LOGIN["Sign in with MFA"] --> ROLE{"Role from account"}
    ROLE -->|specialist| W01["W01 Specialist home"]
    ROLE -->|admin| W08["W08 Users and invitations"]
    subgraph SPEC["Specialist"]
        W01 --> W02["W02 Children"]
        W02 --> W03["W03 Child profile"]
        W03 --> W04["W04 Plan"]
        W03 --> W07["W07 Progress and results"]
        W04 --> W05["W05 Activity library and preview"]
        W05 --> W06["W06 Assign and configure"]
        W04 --> W06
        W01 --> W07
        W07 --> W04
    end
    subgraph ADMIN["Admin"]
        W08 --- W09["W09 Children and guardians"]
        W08 --- W10["W10 Content review and publish, pending D28"]
        W08 --- W05A["W05 Activity library"]
    end
    W11["W11 Account settings"]
    W01 -.-> W11
    W08 -.-> W11
    FUT["Future: appointments, finance, reception, reports workflow, content builder"]
    ROLE -.-> FUT
    classDef future fill:#eeeeee,stroke:#9e9e9e,color:#757575,stroke-dasharray: 5 5
    classDef assumption fill:#fff4e5,stroke:#e08a00
    class FUT future
    class W10 assumption
```

---

## 4. Where open decisions change the map

| Decision | Recommended option used here | Routes affected | If the user chooses otherwise |
| --- | --- | --- | --- |
| D24 Rewards store | **[Assumption – pending D24]** B: no store; rewards unlock at milestones | C08 | A: add a "Rewards store" sub-screen under C08 with star balance and unlock action (virtual only) |
| D26 What parents see | **[Assumption – pending D26]** C: done/not done automatic; per-skill progress and notes after release | P03, P04, A08, W03, W07 | A: no release action in W07; P03 shows all after sync. B: P03 is empty until release |
| D27 Free play | **[Assumption – pending D27]** B: assigned + free practice switched on per child | C02, W05/W06 | A: C02 shows assigned activities only, no switch. C: C02 shows all published activities |
| D28 Content authoring | **[Assumption – pending D28]** A: JSON in `content/`, review and publish in W10 | W10 | B: add an activity builder route (W12) in the MVP |

---

## 5. Open questions

1. **C09 My progress:** keep it as its own child screen (as in the reference rail), or merge it into C07 to keep the child area smaller (five rail items)?
2. **Child rail Settings:** should it lead to P05 (child settings) or to the full parent area P01 after the gate?
3. **Hidden vs locked activities (D27):** when free practice is off, should unassigned worlds or activities be hidden, or shown greyed? This map assumes hidden, to avoid frustration.
4. **A08 Notifications:** MVP or after the pilot? (already asked in 20-prd-review)
5. **Admin in the app:** is "use the web dashboard" enough for admin-only accounts, or should admins have no app access at all?
6. **Specialist on a personal phone:** does a specialist ever use the app outside the center tablet (S01/S02), e.g. to preview activities? Not mapped.
7. **Arabic screen names:** MSA labels here; should child-facing labels use Egyptian colloquial (as in the reference, e.g. "تطوري")?
8. **Multiple branches** (PRD CM24) would add a branch selector to W01/W08 – not mapped (D20).
9. **Visual approval:** this document defines UI (CLAUDE.md section 6). The Mermaid diagrams need rendering to PNG for the user's approval; they are not screenshots of the app.
