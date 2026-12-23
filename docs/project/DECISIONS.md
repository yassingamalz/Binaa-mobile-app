# Decisions

Only the user decides. Claude records the user's answer word for word, with the date.
Accepted decisions get an ADR in `docs/decisions/` (template: `0000-template.md`).

| ID | Topic | Status |
| --- | --- | --- |
| D1 | Backend | Decided |
| D2 | Dashboards | Decided |
| D3 | Game framework | Decided |
| D4 | Offline strategy | Decided |
| D5 | Team and roles | Decided |
| D6 | Clinical owner | Open |
| D7 | Hosting and data protection | Decided in part |
| D8 | Orientation per module/role | Decided |
| D9 | App and module name | Decided |
| D10 | App structure | Decided |
| D11 | Role lock on shared devices | Decided |
| D12 | Facebook page analysis | Decided |
| D13 | Repository folder name | Decided |
| D14 | Supabase or Firebase | Decided |
| D15 | Engine build strategy | Decided |
| D16 | Numerals in Arabic content | Decided |
| D17 | Content folder layout | Decided |
| D18 | Egyptian Arabic voice-over source | Decided |
| D19 | Assessments and play without diagnosis | Decided |
| D20 | Center operations in scope (scheduling, finance, reception) | Decided |
| D21 | App bundle identifier | Decided |
| D22 | Role selection | Decided |
| D23 | Gamification adjustments to the references | Decided |
| D24 | Rewards store (spend stars on rewards) | Decided |
| D25 | Illustrations source | Decided |
| D26 | What parents see, and when | Decided |
| D27 | Free play in the skills world | Decided |
| D28 | Content authoring in the MVP | Decided |
| D29 | Gap engines #26–#28 | Decided |
| D30 | Store category | Decided |
| D31 | Crash reporting tool | Open |
| D32 | Admin access to clinical data | Decided |
| D33 | Child settings editable by guardians | Decided |
| D34 | Layout order of the references in Arabic | Decided |
| D35 | Welcome tagline | Decided |
| D36 | Provisional transparent logo | Decided |
| D37 | Batch 04 scope | Decided |
| D38 | Wave corners in the welcome hero | Decided |
| D39 | Tech stack libraries (state, routing, local DB) | Decided |
| D40 | Shared tablet: who may upload queued events | Decided |
| D41 | Purpose required for admin clinical reads | Decided |
| D42 | Where the specialist PIN hash is stored | Decided |
| D43 | Digits on child screens | Decided |
| D44 | English tagline | Decided |
| D45 | Arrows, page dots and English mirroring on child screens | Decided |
| D46 | Arabic layout order (supersedes D34) | Decided |
| D47 | Gate G1 split while D6 is open | Decided |
| D48 | Which activity versions can be assigned | Decided |
| D49 | English audio in the MVP | Decided |
| D50 | Nature of the project (commercial or not) | Decided |
| D51 | MVP candidates at G1 | Decided |
| D52 | Order of the batches after G1 | Decided |

### D1 – Backend
- Status: Decided
- Question: Which backend for the MVP?
- Options: A) Java Spring Boot + PostgreSQL + object storage (center brief, section 14)  B) BaaS (Supabase or Firebase) (project plan)
- Claude recommendation [Suggestion]: BaaS for the MVP if the team is small; Spring Boot if a Java team already exists. The brief asks to avoid MVP complexity. Depends on D5 and D7.
- User decision: "Supabase/Firebase (BaaS)"
- Date decided: 2026-12-06
- Note: the choice between Supabase and Firebase is open in D14.
- Impact: packages/data, backend/, docs/12-architecture (BK-021), docs/11-database-model (BK-020), roadmap size

### D2 – Dashboards
- Status: Decided
- Question: Which technology for the specialist and admin dashboard?
- Options: A) Flutter Web  B) Separate web stack (e.g. React)
- Claude recommendation [Suggestion]: Flutter Web – one codebase, shared models, design system and l10n with the Benaa app.
- User decision: "Flutter Web (Recommended)"
- Date decided: 2026-12-06
- Impact: apps/dashboard, BK-021

### D3 – Game framework
- Status: Decided
- Question: Flame or plain Flutter widgets for the game engines?
- Options: A) Plain Flutter for all engines  B) Flame for all engines  C) Plain Flutter for most engines, Flame only where real-time rendering is needed (maze, tracing)
- Claude recommendation [Suggestion]: C.
- User decision: "Flutter + Flame dove serve (Recommended)" – option C
- Date decided: 2026-12-06
- Impact: packages/game_engine, packages/engines, BK-013, BK-021

### D4 – Offline strategy
- Status: Decided
- Question: How much works offline?
- Options: A) Full offline with sync  B) Online-first  C) Cache assigned activities and queue results; sync on reconnect
- Claude recommendation [Suggestion]: C. The center brief asks for offline activity support with synchronization.
- User decision: "Gioca e sincronizza poi (Recommended)" – option C
- Date decided: 2026-12-06
- Impact: packages/data, BK-018 (NFR), BK-021

### D5 – Team and roles
- Status: Decided
- Question: Who builds and maintains the platform (team size, Flutter skills, designer, Arabic voice talent)?
- Options: to be provided by the user.
- Claude recommendation [Suggestion]: none – needed to size the roadmap (BK-024).
- User decision: "Solo io con Claude Code"
- Date decided: 2026-12-06
- Impact: roadmap (BK-024), D1, content production (BK-026)

### D6 – Clinical owner
- Status: Open
- Question: Which specialist at Benaa Center validates the skill taxonomy and the content?
- Options: name to be provided by the user.
- Claude recommendation [Suggestion]: name one owner with a fixed weekly review slot (project plan, Risks).
- User comment (2026-12-06): "Te lo dico più avanti"
- User answer (2026-12-22, interactive question): "Build now, name later (Recommended)" – features are finished meanwhile, activities stay drafts until the specialist is named
- Review list ready (2026-12-22): `docs/review/README.md` and `docs/review/specialist-review-list.md`
- User decision:
- Date decided:
- Impact: Gate G1 (specialist approves the skill taxonomy), BK-012, BK-027

### D7 – Hosting and data protection
- Status: Decided in part
- Question: Where are children's data stored, and which legal requirements apply?
- Options: to be defined after a legal check (Egyptian Personal Data Protection Law 151/2020; GDPR where applicable – project plan).
- Claude recommendation [Suggestion]: legal check before Phase 2; data minimisation; no analytics SDKs with child data.
- User comment (2026-12-06): "Chiedo a un consulente" – action on the user: legal check before Phase 2
- User decision (2026-12-22, interactive question): "Free now, paid at launch (Recommended)"
- Date decided: 2026-12-22
- Scope: hosted Supabase Free with FICTIONAL data only while the app is built and tested; Supabase Pro (backups, no pausing) before real families use it. Still open: the legal check (law 151/2020, GDPR) before any real child data, and the region that follows from it.
- Impact: D1, BK-018 (NFR), BK-020, BK-021
- Input from BK-010 (docs/01-market-analysis.md, section on regulation, sources there): under Egypt PDPL 151/2020 children's data is sensitive and needs guardian consent; the Executive Regulations (Decision 816/2025) were reported issued on 1 Nov 2025; licences for controllers and a licence/permit for transfers to hosting outside Egypt are reported. Affects D14 (BaaS hosting region). Legal check still needed.

### D8 – Orientation per module/role
- Status: Decided
- Question: Which orientations does each part of the Benaa app support?
- Options: A) As suggested below  B) Other
- Claude recommendation [Suggestion]: Skill Building module (child) landscape on phone and tablet (brief: "Tablet and landscape mobile support"); parent screens portrait on phone, both on tablet; dashboard on tablet landscape and web. Set per screen in the single app.
- User decision: "Giochi orizzontali, resto libero (Recommended)" – option A
- Date decided: 2026-12-06
- Impact: golden test device matrix, all UI items
- Update 2026-12-06: for phones the entry flow is portrait and landscape starts only inside Skill Building – see D53.

### D9 – App and module name
- Status: Decided
- Question: What is the app called, and what is the games section called?
- Options: A) Benaa – بناء  B) Binet  C) Bena'a – بناء · Section: A) تنمية المهارات / Skill Building  B) ألعاب / Games
- Claude recommendation [Suggestion]: section name تنمية المهارات / Skill Building.
- User decision (2026-12-06, original message): "L'app dovrebbe chiamarsi solo Binet, con il logo che ti ho mandato, perché potrebbe essere che in futuro lo utilizziamo anche per comunicare con i parenti diverse cose. Quindi dovrebbe essere una parte dell'app che si chiama giochi o tenmid maharat o quello che sarebbe, vedi tu. Cioè, giochi o tenmid maharat, not wa tenmid maharat. Au, quindi o."
- User decision (2026-12-06, answers to the follow-up questions): name "Benaa – بناء"; section "تنمية المهارات / Skill Building (Recommended)".
- Date decided: 2026-12-06
- Impact: overrides the name "Benaa Kids – بناء كيدز" in the center brief; app name, store listing, l10n, CLAUDE.md

### D10 – App structure
- Status: Decided
- Question: Separate child and parent apps (center brief, section 7) or one app?
- Options: A) One modular Benaa app, features by role; separate web dashboard  B) Separate apps with Benaa branding  C) Decide later
- Claude recommendation [Suggestion]: none given.
- User decision: "Un'unica app Benaa a moduli"
- Date decided: 2026-12-06
- Impact: apps/benaa_app replaces child_app and parent_app; sitemap (BK-016); architecture (BK-021); D11

### D11 – Role lock on shared devices
- Status: Decided
- Question: In the single app, how is a child kept out of the parent and specialist areas on a shared device (home tablet, center tablet with several children)?
- Options: A) PIN for parent/specialist area  B) Parental gate (e.g. simple adult task) + PIN for specialist  C) Device login per role
- Claude recommendation [Suggestion]: B – a parental gate for the parent area and a specialist PIN with fast child switching on center tablets.
- User comment (2026-12-06), when asked whether to open D11: "La 2 ci sta, potrebbe essere una cosa molto buona."
- User decision: "Gate genitori + PIN specialista (Recommended)" – option B
- Date decided: 2026-12-06
- Impact: BK-018 (NFR), BK-016 (sitemap), auth design in Phase 2

### D12 – Facebook page analysis
- Status: Decided
- Question: The center brief (section 1) asks to analyse the center's Facebook page before proposing the design. Do it now?
- Options: A) Analyse now  B) Not now
- Claude recommendation [Suggestion]: none given (Facebook usually needs a login, so access from here may not work).
- User decision: "Non dobbiamo analizzare Facebook secondo me per il momento perché cosa serve alla fine? Ci sono lì i post, video eccetera."
- Date decided: 2026-12-06
- Impact: BK-009, BK-010 do not include a Facebook analysis; visual identity is based on the logo

### D13 – Repository folder name
- Status: Decided
- Question: Rename the local repository folder from `benaa-kids/` to `benaa/`?
- Options: A) Rename to `benaa/`  B) Keep `benaa-kids/`
- Claude recommendation [Suggestion]: A.
- User decision: "Sì, il nome dovrebbe essere il nome dell'applicativo."
- Date decided: 2026-12-06
- Impact: local folder renamed to `benaa/`; CLAUDE.md updated (BK-008); suggested GitHub repository name `benaa`

### D14 – Supabase or Firebase
- Status: Decided
- Question: D1 chose a BaaS. Which one?
- Options: A) Supabase (PostgreSQL)  B) Firebase (Firestore)
- Claude recommendation [Suggestion]: A – relational PostgreSQL fits per-skill progress, plans and reports (the center brief names PostgreSQL), and Supabase can also be self-hosted, which may matter for D7. To be checked against D7.
- User decision: "Supabase (Recommended)" – option A
- Date decided: 2026-12-06
- Impact: packages/data, BK-020, BK-021, D7

### D15 – Engine build strategy
- Status: Decided
- Question: Build the 25 engines as ~7 shared code families with presets, or as 25 separate engines? (docs/04-game-engine-catalog.md, Q1)
- Options: A) ~7 families, most engines are presets  B) 25 separate engines
- Claude recommendation [Suggestion]: A – less code to maintain for a one-person team (D5); same 25 engines for specialists.
- User decision: "Circa 7 famiglie (Recommended)" – option A
- Date decided: 2026-12-06
- Impact: packages/game_engine, packages/engines, roadmap (BK-024)

### D16 – Numerals in Arabic content
- Status: Decided
- Question: In Arabic, show Western numerals (1 2 3) or Eastern Arabic numerals (١ ٢ ٣)? (catalog Q3)
- Options: A) Eastern Arabic  B) Western  C) Setting per child, default chosen by the center
- Claude recommendation [Suggestion]: C – to be confirmed with the clinical owner (D6), since it affects counting and number-recognition activities.
- User decision: "Scelta per bambino (Recommended)" – option C
- Date decided: 2026-12-06
- Impact: counting and number engines, l10n, content

### D17 – Content folder layout
- Status: Decided
- Question: How is activity content stored in `content/`? (catalog Q2)
- Options: A) One full folder per locale (`content/ar/`, `content/en/`)  B) Shared config per activity + per-locale text and audio
- Claude recommendation [Suggestion]: B – one config per exercise, so ar and en never drift apart.
- User decision: "Un esercizio, testi per lingua (Recommended)" – option B
- Date decided: 2026-12-06
- Impact: content/README.md, engine contract, BK-026

### D18 – Egyptian Arabic voice-over source
- Status: Decided
- Question: Who records the Egyptian Arabic instructions (brief section 12), and is text-to-speech acceptable? (catalog Q6)
- Options: A) Recorded voice (specialist or voice talent)  B) Text-to-speech  C) TTS for drafts, recorded voice for released content
- Claude recommendation [Suggestion]: C.
- User decision: "Sintesi vocale per bozze, voce vera per il rilascio (Recommended)" – option C
- Date decided: 2026-12-06
- Impact: content production (BK-026), all engines with audio

### D19 – Assessments and play without diagnosis
- Status: Decided
- Question: Are assessments recorded by the specialist in the dashboard, with the app never running tests, so game results are never mistaken for a diagnosis? (from BK-009)
- Options: A) Yes  B) The app also runs assessments
- Claude recommendation [Suggestion]: A.
- User decision: "Bk009 corretto. Il bambino cmq non avendo diagnosi fatte da noi può giocare lo stesso avendo solo per noi suggerimenti quando accendiamo al suo profilo"
- Interpretation (Claude): A is confirmed. A child can be assigned and play activities even without an assessment or diagnosis made by the center; any suggestions derived from play are shown only to staff when they open the child's profile, never to the child or as a diagnosis.
- Date decided: 2026-12-06
- Impact: BK-017, BK-020, BK-023, specialist dashboard, child profile

### D20 – Center operations in scope
- Status: Decided
- Question: The ChatGPT PRD (docs/source/Benaa_Unified_Platform_PRD_v0.1.md) adds center operations: reception, appointments, rooms, staff, packages, invoices and payments. Include them, and when?
- Options: A) Skill Building + plans + parent area first (current plan); center operations after the pilot  B) Include scheduling in the MVP, finance later  C) Include all operations in the MVP
- Claude recommendation [Suggestion]: A – with one person (D5) the PRD's 125 screens are not feasible for a first release; the PRD itself says to pilot a small slice first.
- User decision: "Dopo il pilota (Recommended)" – option A
- Date decided: 2026-12-06
- Impact: BK-016, BK-017, BK-020, BK-021, BK-023, roles (receptionist, manager)

### D21 – App bundle identifier
- Status: Decided
- Question: Which identifier do the Android/iOS apps use? It is very hard to change after the first store upload. (from BK-029)
- Options: A) com.benaacenter.benaa_app (current [Assumption])  B) Based on a domain the center owns (reverse domain)
- Claude recommendation [Suggestion]: B if the center owns a domain; otherwise A.
- User comment (2026-12-06): "Decido più avanti" – must be decided before the first store upload
- User decision (2026-12-22, interactive question): "com.binaacenter.mobile"
- Date decided: 2026-12-22
- Applied with BK-112 (Android applicationId and iOS bundle ID).
- Impact: apps/benaa_app android/ios config, store listings

### D22 – Role selection
- Status: Decided
- Question: In the reference (BK-032_02) anyone can pick child, specialist, manager, etc. Should roles come from the account instead?
- Options: A) Roles from the account: login, then only authorised roles; child mode starts from an adult account (D11)  B) Free choice of the 6 roles, as in the reference
- Claude recommendation [Suggestion]: A. Reception and center manager are deferred by D20.
- User decision: "Ruoli dall'account (Recommended)"
- Date decided: 2026-12-06
- Impact: BK-016, BK-017, auth in Phase 2, role-selection screen

### D23 – Gamification adjustments to the references
- Status: Decided
- Question: Which elements of the references conflict with the brief ("avoid ... addictive engagement patterns") and must change?
- Options: remove consecutive days; hide time from the child; keep rewards store; rename "Level 2 – 65%"
- Claude recommendation [Suggestion]: remove streak, hide time, rename the level.
- User decision: "Togli «giorni consecutivi», Tempo nascosto al bambino, «Livello 2 – 65%» rinominato"
- Date decided: 2026-12-06
- Impact: BK-032 and later achievements/completion screens; the child's level becomes a journey stage, never a developmental level

### D24 – Rewards store
- Status: Decided
- Question: Keep the rewards store where the child spends stars to unlock virtual rewards (reference BK-032_09)? The option "lo tengo" was not selected on 2026-12-06.
- Options: A) Keep (virtual rewards only, no real purchases)  B) Remove: rewards unlock automatically at milestones
- Claude recommendation [Suggestion]: B – rewards for effort and milestones, without a spending economy.
- User decision: "No, premi automatici (Recommended)" – option B
- Date decided: 2026-12-06
- Impact: rewards screen (later batch), nav item مكافأتي

### D25 – Illustrations source
- Status: Decided
- Question: How are the illustrations of the references obtained?
- Options: A) Claude writes prompts in ASSET_REQUESTS.md, the user generates them; grey placeholders meanwhile  B) Standard icons for now
- User decision: "Mi scrivi i prompt, le genero io (Recommended)"
- Date decided: 2026-12-06
- Impact: ASSET_REQUESTS.md (AR-003 – AR-006), design/asset-style.md

### D26 – What parents see, and when
- Status: Decided
- Question: Which results do parents see, and when? (from BK-031)
- Options: A) Everything automatically after sync  B) Only what a specialist releases  C) Mixed: activity done/not done automatically; per-skill progress and notes only after specialist release
- Claude recommendation [Suggestion]: C.
- User decision: "Misto (Recommended)" – option C
- Date decided: 2026-12-06
- Impact: parent area, BK-016, BK-017, BK-020

### D27 – Free play in the skills world
- Status: Decided
- Question: Can the child open any activity from the skills world, or only assigned ones? (from BK-031; affects reference BK-032_05)
- Options: A) Assigned activities only  B) Assigned + free practice that the specialist switches on per child (off by default)  C) Any published activity
- Claude recommendation [Suggestion]: B.
- User decision: "Assegnate + libero se attivato (Recommended)" – option B
- Date decided: 2026-12-06
- Impact: skills world screen (BK-032), BK-016, BK-017
- Note: BK-032 builds the skills world as UI only; the rule is applied when activities exist.

### D28 – Content authoring in the MVP
- Status: Decided
- Question: How are new exercises created in the MVP? (from BK-031)
- Options: A) JSON files in `content/`, validated in CI, published from the dashboard  B) Activity builder screen in the dashboard
- Claude recommendation [Suggestion]: A – much less work for one person (D5); builder after the pilot.
- User decision: "File JSON (Recommended)" – option A
- Date decided: 2026-12-06
- Impact: BK-017, BK-021, BK-026, dashboard scope

### D29 – Gap engines #26–#28
- Status: Decided
- Question: Add the engines proposed for skills no brief engine covers (attention shifting, response inhibition – also PRD GE25 –, cause and effect)? (catalog Q9, BK-031)
- Options: A) Keep the 25 brief engines  B) Add them as presets after the pilot, with clinical-owner approval  C) Add them to the MVP
- Claude recommendation [Suggestion]: B.
- User decision: "Dopo il pilota (Recommended)" – option B
- Date decided: 2026-12-06
- Impact: docs/04-game-engine-catalog.md, BK-023

### D30 – Store category
- Status: Decided
- Question: List the app in Apple's Kids Category / Google Play "designed for children", or as a general app with a protected child mode? (from BK-018 Q2) It changes which store rules apply (analytics, ads, links, parental gates).
- Options (BK-021, docs/12-architecture.md, store policy pages read 2026-12-06): A) Kids Category / Play children-only listing  B) General listing with a protected child mode (Apple 2.3.8 and 5.1.4 / Play Families policy may still apply)  C) Private / unlisted distribution for the pilot (rules [Unverified])
- Claude recommendation [Suggestion]: build to the rules of option A whatever the listing; C for the pilot; choose A or B after the D7 legal check.
- User decision (2026-12-22, interactive question): "Private first, then public (Recommended)"
- Date decided: 2026-12-22
- Scope: private or unlisted distribution first, built to the rules of option A; the public category is chosen after the legal check of D7.
- Impact: BK-021, D31, store release

### D31 – Crash reporting tool
- Status: Open
- Question: Which crash/error reporting can be used without child data or third-party analytics? (from BK-018 Q4)
- Options (BK-021): A) Own error records in Supabase (client_errors table via the same queue; Dart errors only, no native crashes)  B) Self-hosted Sentry/GlitchTip (native crashes; one more server to run)  C) Hosted service (Sentry SaaS / Crashlytics; conflicts with NFR-PRIV-05, risky under Kids/Families rules)
- Claude recommendation [Suggestion]: A for MVP and pilot, plus the store consoles' crash reports [Unverified]; review B after the pilot.
- User decision:
- Date decided:
- Impact: BK-021, NFR-REL

### D32 – Admin access to clinical data
- Status: Decided
- Question: Can the admin role see children's clinical data (profiles, plans, results)? (from BK-017)
- Options: A) No – whoever needs it also gets the specialist role  B) Yes
- Claude recommendation [Suggestion]: A (least privilege, brief section 13 role-based access).
- User decision: "Sì" – option B (admin sees clinical data)
- Date decided: 2026-12-06
- Note (Claude): this differs from the [Suggestion]; access by admins to clinical data will be audit-logged (NFR-SEC) and covered by consent text (D7).
- Impact: permission table in docs/08-functional-requirements.md, BK-020, RLS rules

### D33 – Child settings editable by guardians
- Status: Decided
- Question: Which of the child's settings can guardians change? (from BK-017, personas Q6)
- Options: A) Comfort settings only (sound, animation, low-stimulation, high contrast)  B) None  C) All, including difficulty and accommodations
- Claude recommendation [Suggestion]: A – clinical settings stay with the specialist.
- User decision: "Solo comfort (Recommended)" – option A
- Date decided: 2026-12-06
- Impact: P05, FR permissions, BK-020

### D34 – Layout order of the references in Arabic
- Status: Decided – superseded by D46 (2026-12-06)
- Question: In Arabic, follow the exact order of the references (navigation rail on the left, tiles from the left) or mirror to the RTL start side (rail on the right)? (BK-032 review)
- Options: A) Mirror to RTL (rail on the right)  B) Exact order of the reference
- Claude recommendation [Suggestion]: A (RTL convention) – was implemented in BK-032.
- User decision: "Ordine arabo da destra" selected with the description "Preferisci l'ordine esatto del reference (menu a sinistra, tessere da sinistra)" – option B
- Date decided: 2026-12-06
- Impact: BK-033; CLAUDE.md "every screen works in RTL" still applies to text direction, alignment and reading of content

### D35 – Welcome tagline
- Status: Decided
- Question: Approve the copy taken from the ChatGPT references?
- Options: A) Approved  B) Use the center slogan instead of "تأهيل • تنمية • دعم"  C) Center reviews the texts
- User decision: "Usa lo slogan del centro" – the tagline becomes «احنا بنبني مع بعض» (center brief, section 1); the other texts stay as they are
- Date decided: 2026-12-06
- Impact: BK-033 (ARB welcomeTagline)

### D36 – Provisional transparent logo
- Status: Decided
- Question: The logo in the repo (logo.jpg) has a black background. How to proceed?
- Options: A) Claude removes the black and uses it as provisional logo  B) User sends a transparent PNG
- User decision: "Tolgo io il nero (Recommended)" – provisional PNG derived from logo.jpg; replaced by the vector file (AR-001) when it arrives
- Date decided: 2026-12-06
- Impact: BK-033, AR-001 stays open

### D37 – Batch 04 scope
- Status: Decided
- Question: Which items does Batch 04 contain?
- Options: A) BK-019 + BK-020 + BK-021, then BK-033  B) Only BK-019 + BK-033  C) BK-033 first
- User decision: "BK-019+020+021, poi BK-033 (Recommended)"
- Date decided: 2026-12-06
- Impact: Batch 04 plan, TIMELINE

### D38 – Wave corners in the welcome hero
- Status: Decided
- Question: The hero image has purple/orange waves painted in its corners, and the app draws its own. What to do?
- Options: A) Crop them out and keep the app waves  B) Keep them and remove the app waves on that screen
- User decision: "Le taglio via (Recommended)"
- Date decided: 2026-12-06
- Impact: BK-033 (welcome_hero.png)

### D39 – Tech stack libraries
- Status: Decided
- Question: Accept Riverpod (state), go_router (routing) and drift + SQLCipher (encrypted local queue) as an ADR? (BK-021)
- Options: A) Accept  B) Alternatives (e.g. Bloc, Isar)
- Claude recommendation [Suggestion]: A.
- User decision: "Accetto (Recommended)" – Riverpod, go_router, drift + SQLCipher
- Date decided: 2026-12-06
- Impact: Phase 2 code, ADR

### D40 – Shared tablet: who may upload queued events
- Status: Decided
- Question: On a shared center tablet, may specialist B upload events that specialist A recorded offline, or only A? (BK-021 Q3)
- Options: A) Any specialist assigned to the child  B) Only the specialist who recorded them
- Claude recommendation [Suggestion]: A, with the recorder kept on each event.
- User decision: "Qualsiasi specialista del bambino (Recommended)" – option A; the recorder stays on each event
- Date decided: 2026-12-06
- Impact: BK-020 RLS, sync

### D41 – Purpose required for admin clinical reads
- Status: Decided
- Question: Must the admin state a purpose each time they open clinical data (D32)? (BK-020 Q2)
- Options: A) Choose from a list, with "other + text"  B) Free text  C) No purpose
- Claude recommendation [Suggestion]: A.
- User decision: "Scelta da elenco (Recommended)" – option A: list of purposes plus "other" with text, saved in the audit log
- Date decided: 2026-12-06
- Detail: Purpose list confirmed 2026-12-06 ("Va bene"): case review, specialist absence, guardian request, quality review, safeguarding, data rights request, other + note.
- Impact: BK-020, dashboard

### D42 – Where the specialist PIN hash is stored
- Status: Decided
- Question: Specialist PIN for shared tablets: hash stored on the server, or on the device only? (BK-020 Q3)
- Options: A) Server  B) Device only
- Claude recommendation [Suggestion]: A.
- User decision: "Sul server (Recommended)" – option A: PIN stored as a non-reversible hash on the server
- Date decided: 2026-12-06
- Detail: PIN rule confirmed 2026-12-06 ("Va bene"): 4–8 digits, locked after 5 wrong tries, unlocked by setting a new PIN.
- Impact: BK-020, BK-021

### D43 – Digits on child screens
- Status: Decided
- Question: Arabic-Indic digits (١٢٣) or Western digits (123) in Arabic? The references use Western. (BK-019 Q3)
- Options: A) Western  B) Arabic-Indic
- Claude recommendation [Suggestion]: none – the center knows what children learn at school.
- User decision: "Occidentali 123"
- Date decided: 2026-12-06
- Impact: l10n, BK-033

### D44 – English tagline
- Status: Decided
- Question: English for «احنا بنبني مع بعض» (D35). Proposed: "We build together".
- Options: A) "We build together"  B) Other text
- User decision: "We build together"
- Date decided: 2026-12-06
- Impact: ARB welcomeTagline

### D45 – Arrows, page dots and English mirroring on child screens
- Status: Decided
- Question: BK-033 keeps arrows pointing right and the current page dot on the left in Arabic, as in the references; the English welcome screen is mirrored (hero on the right). Keep?
- Options: A) Keep as built  B) Arabic convention (arrows left, dot on the right)  C) English keeps the reference geometry too
- User decision: "Sì, tutto specchiato" – option B: in Arabic everything is mirrored (menu, tiles, arrows, page dots, pointing boy); English is the opposite
- Date decided: 2026-12-06
- Impact: BK-033

> Note 2026-12-06: BK-020 also raised legal questions (consent of one or all guardians, effect of consent withdrawal, minimum child record fields, hosting per center). They belong to D7 and are listed in docs/11-database-model.md.

### D46 – Arabic layout order (supersedes D34)
- Status: Decided
- Question: BK-033 review – order of the child screens in Arabic.
- User decision: "Vanno bene ora per testare ma devono essere modificate per avvicinare al ref + il deve essere rrl menu deve andare a destra rovicare il tutto"; follow-up: "Sì, tutto specchiato" – in Arabic the menu goes on the right, tiles start from the right, and arrows, page dots and the pointing boy are mirrored (full RTL). Replaces D34.
- Date decided: 2026-12-06
- Impact: BK-034

### D47 – Gate G1 split while D6 is open
- Status: Decided
- Question: If the clinical owner (D6) is not named yet, may G1 be signed in two parts: scope now, clinical part (engines, content) before content approval? (BK-023)
- Options: A) Split  B) Wait for D6
- Claude recommendation [Suggestion]: A.
- User decision: "Approvo in 2 parti (Recommended)" – option A: scope approved now; clinical part (5 engines, content) approved by the clinical owner (D6) when named
- Date decided: 2026-12-06
- Impact: G1, BK-023, BK-024

### D48 – Which activity versions can be assigned
- Status: Decided
- Question: Can a specialist assign an activity once it is "approved", or only once it is "published"? (BK-027; today FR-LIB-07, NFR-CONT-01 and docs/11 §8.2 say "approved")
- Options: A) Published only  B) Approved
- Claude recommendation [Suggestion]: A – one clear moment when content goes live.
- User decision: "Pubblicata (Recommended)" – option A: only published versions can be assigned
- Date decided: 2026-12-06
- Impact: docs/08, docs/09, docs/11, docs/18

### D49 – English audio in the MVP
- Status: Decided
- Question: Do the MVP and the pilot need English audio, or Egyptian Arabic audio only (English text stays)? (BK-023, BK-026)
- Options: A) Arabic audio only  B) Arabic and English audio
- Claude recommendation [Suggestion]: A.
- User decision: "Dipende dalla lingua delle impostazioni" – instructions are played in the language chosen in the settings: Egyptian Arabic audio when the app is in Arabic, English audio when it is in English (so English audio is needed; BK-026 counts +106 clips)
- Date decided: 2026-12-06
- Impact: BK-026 capacity, MVP content

### D50 – Nature of the project
- Status: Decided
- Question: Will Benaa be offered to other centers as a commercial product, shared non-profit, or is this decided after the pilot? (BK-028)
- Options: A) Commercial later  B) Non-profit sharing  C) Decide after the pilot
- Claude recommendation [Suggestion]: C.
- User decision: "Decido dopo il pilota (Recommended)" – option C
- Date decided: 2026-12-06
- Impact: BK-028, D7

### D51 – MVP candidates at G1
- Status: Decided
- Question: Should any of these move into the MVP (each swaps out an item of similar size): emotions engine BK-083, notifications BK-087, printable reports BK-088, off-screen tasks BK-090? (BK-023)
- Options: A) None  B) Choose some
- Claude recommendation [Suggestion]: A.
- User decision: "Nessuna (Recommended)" – option A: MVP stays as in docs/14
- Date decided: 2026-12-06
- Impact: docs/14, BACKLOG

### D52 – Order of the batches after G1
- Status: Decided
- Question: Option A: phases in PLAN order (foundations → engines → apps). Option B: start the engine framework early. (BK-024)
- Options: A  B
- Claude recommendation [Suggestion]: A.
- User decision: "A: per fasi (Recommended)" – option A
- Date decided: 2026-12-06
- Impact: PLAN.md, batches 06+

### D53 – Orientation: portrait entry, landscape only inside Skill Building (updates D8 for phones)
- Status: Decided
- Question: Should the app go to landscape as soon as the child starts, or only when entering the games module?
- Options: A) Phone portrait for splash, welcome, picker and parent area; landscape only inside the Skill Building module; tablet free outside the module  B) Also tablet portrait outside the module
- Claude recommendation [Suggestion]: A.
- User decision (2026-12-06, original message): "Il fatto che quando si iniziano i giochi si passa subito allo schermata orizzontale, secondo me è sbagliato. Il verticale deve entrare, start now, come abbiamo fatto, e lì ci sono le diverse schermate. [...] Lì si inizia solo a ruotare la schermata."
- User decision (follow-up question): "Sì, così (Recommended)" – option A
- Date decided: 2026-12-06
- Impact: docs/21, docs/22, BK-103, all entry screens; D8 stays valid for the games module

### D54 – Tiles of the portrait picker (A04)
- Status: Decided
- Question: Names of the tiles after "ابدأ الآن".
- Options: games module: تنمية المهارات / عالم المهارات / ألعابي · parents: ولي الأمر / أولياء الأمور / عائلتي
- Claude recommendation [Suggestion]: عالم المهارات; parents: none.
- User decision: games module "تنمية المهارات / Skill Building"; parents "ولي الأمر / Parent"
- Date decided: 2026-12-06
- Impact: A04, BK-103, ARB

### D55 – How much to redo per screen ("da zero")
- Status: Decided
- Question: Redo only the graphics (keep routes, tokens, l10n, tests) or also the screen structure?
- Options: A) Only graphics  B) Also structure
- Claude recommendation [Suggestion]: A.
- User decision: "Dipende dalla scteen che facciamo e la logica"
- Date decided: 2026-12-06
- Impact: decided per screen in its backlog item (docs/21 §4)

### D56 – Picker (A04): tap on the card enters, no «متابعة» button
- Status: Decided
- Question: In the portrait picker, select a card and confirm with «متابعة» (as in the reference), or enter directly by tapping the card?
- Options: A) Select + «متابعة»  B) Tap enters, no «متابعة»
- Claude recommendation [Suggestion]: B.
- User decision (2026-12-07, original message): "Secondo me non serve mutabà. Poi tra l'altro non so se qua ci saranno altri moduli che dobbiamo vedere adesso."
- Date decided: 2026-12-07
- Impact: BK-103 (A04); the list of cards must accept more modules later (D10)

### D57 – Third card «الأخصائي / Specialist» in the picker (A04)
- Status: Decided
- Question: Add the specialist as a third card under «تنمية المهارات» and «ولي الأمر»?
- Options: A) Yes, third card (opens «قريبًا» until S01 exists)  B) Later
- Claude recommendation [Suggestion]: A.
- User decision (2026-12-07): sent the specialist pictures (AR-017), then "Sì, terza card (Recommended)"
- Date decided: 2026-12-07
- Impact: BK-103 (A04), S01 later

### D58 – System font size and screen size do not change the layout
- Status: Decided
- Question: How should the screens react when the system font size or the screen size changes?
- Options: A) Follow the system font fully (the screens scroll and words may break)  B) Keep the layout; the text grows only a little
- Claude recommendation [Suggestion]: B, text at most 1.15× (smaller system fonts followed as they are); a screen whose groups would not fit goes back to the reference text size instead of scrolling.
- User decision (2026-12-08, original message): "devi mantenere le dimensioni dell'applicativo a seconda anche del cambiamento di schermo, cambiamento di fonte delle varie schermate."
- Date decided: 2026-12-08
- Impact: BK-105; replaces the "text scale 1.5" layout rule of the earlier batches (layout checks now run at system 2.0 and must equal 1.15). The limit 1.15 is Claude's proposal and can be changed.
- Changed 2026-12-22 by D80: the 1.15 limit stays for the child area, welcome, picker, splash and adult gate; adult pages follow the phone up to 200% and scroll (BK-123).

### D59 – No status bar in the app
- Status: Decided
- Question: Show the status (notification) bar outside child mode?
- Options: A) Hidden on every screen  B) Hidden only in child mode (BK-098)
- User decision (2026-12-08, original message): "Il notification bar a volte si vede, questo non dovrebbe essere fatto, quindi deve nascondersi così il contenuto si vede per bene."
- Date decided: 2026-12-08
- Impact: BK-106

### D60 – Latin spelling of the app name: «Binaa», not «Benaa»
- Status: Decided
- Question: How is بناء written in Latin letters, and where does the change apply?
- Options for the scope: A) Only what the user sees (app name under the icon, English texts, store name)  B) A + code names (package names, folders, `benaa_app`, Android/iOS application ID `com.benaacenter.benaa_app`)
- Claude recommendation [Suggestion]: A now; B only before the first store release, because a new application ID installs as a different app on the device.
- User decision (2026-12-08, original message): "L'app deve essere binaa not benaa" · "Lo fai dopo"
- User confirmation (2026-12-08, voice message, original words): "il nome dell'app deve essere Bina, non Bina con la I"
- Spelling confirmed (2026-12-08, original message): "Binaa"
- User request (2026-12-08, original message): "metti il nome" – applied by Claude to scope A (what the user sees: app name under the icon, English texts, web title) **[Assumption – pending D60 scope]**; code names and application ID unchanged.
- User decision on the scope (2026-12-08, interactive question, answer word for word): "Later, before store (Recommended)" – code names and application ID stay «benaa» now; they change once, just before the first store release (BK-112).
- Date decided: 2026-12-08 (spelling and scope)
- Impact: BK-107, BK-112

### D61 – Same size on every phone, or scaled with the screen width?
- Status: Decided
- Question: The user noticed (2026-12-08) that things change size from one phone to another ("le cose stanno cambiando da una dimensione del telefono all'altra. Secondo me deve mantenere dimensione, o sbaglio?"). Today the portrait screens scale everything with the screen width (rule R5, from the reference images).
- Options: A) Keep scaling with the width (same picture on every phone, bigger phones show everything bigger)  B) Text, buttons and logo keep the same size on every phone; pictures and spaces adapt (bigger phones show more room)  C) B with a slightly larger set on tablets
- Claude recommendation [Suggestion]: C – the usual practice on Android and iOS; text stays the same size the user chose in the system settings, and buttons do not grow huge on large phones.
- User decision (2026-12-08, interactive question, answer word for word): "C: same size + tablet (Recommended)"
- Date decided: 2026-12-08
- Impact: BK-103 (welcome, picker), BK-102 (splash), BK-109, later all portrait screens; golden tests → BK-111
- Follow-up (2026-12-08, interactive question on the BK-111 screenshots, answer word for word): tablet size "×1.5 (Recommended)" – tablets use the phone sizes ×1.5.

### D62 – Welcome and picker: same logo place and background
- Status: Decided
- Question: How should the welcome screen and the picker look alike, so the logo does not move and the background does not change between them?
- Options: A) The picker takes the welcome background; logo at the welcome size and place on both  B) The welcome takes the picker background (clouds and leaves) and a scene without background; logo at the picker size and place
- Examples: design/explorations/2026-12-08_welcome_picker_header/
- User decision (2026-12-08, original message): "No, it's okay. Proceed with A."
- Date decided: 2026-12-08
- Impact: BK-108; the picker background picture (BK-103_02c) is no longer shown; D61 (sizes on different phones) still open


### D63 – Look of the "turn your phone" screen (A-ROTATE)
- Status: Decided
- Question: Which of the three looks should the rotate-phone screen take? (BK-109)
- Options: A) Welcome background and waves, logo at its usual place, phone in the middle, outlined «Continue»  B) Welcome background and waves, one white card with phone, sentence and filled «Continue»  C) Plain soft background without waves or logo, bigger phone, «Continue» as a small link
- Examples: design/explorations/2026-12-08_rotate_phone/
- Claude recommendation [Suggestion]: A – the logo stays where it was on the welcome and the picker, so only the content changes (as D62); the phone is the one big thing on the screen.
- User decision (2026-12-08, original message): "Sì, sì, lo stile dell'app da rotatoria è la A, te lo confermo." – option A
- Date decided: 2026-12-08
- Impact: BK-109

### D64 – Spoken guidance with generated voices (Google text-to-speech)
- Status: Decided in part (voices for app guidance); scope vs D18 Open
- Question: The user proposed (2026-12-08, original message): "possiamo generare con l'API di Google che abbiamo voci che possono essere utilizzate, voci gentili che possono essere utilizzate per dare al bambino di indicazioni o consigli. Non so se lo dobbiamo utilizzare già nel welcome screen per dire marhaban bikum fi bine, seleziona lingua o qualcosa di quello." Where should generated voices be used, and may they ship in released versions? D18 says today: text-to-speech for drafts, recorded voice for released content.
- Options: A) Keep D18: generated voices only for drafts and tests, recorded voice for release  B) Generated voices allowed in release for short app phrases (navigation, "turn your phone", praise), recorded voice for activity instructions  C) Generated voices everywhere, recorded voice later where the center asks for it
- Where [Suggestion]: not on the welcome and the picker (adults choose there, the phone may be in a waiting room, and a voice on every start gets tiring); yes on the screens of the child: A-ROTATE ("turn the phone", useful for a child who does not read yet), the child home, praise and instructions in the games. Always with a replay button and the sound setting; never automatic in low-stimulation mode unless the parent turns it on.
- How [Suggestion]: phrases generated once by Claude Code or the user, saved as audio files in the app per language (D49), checked by the center before release; no child data sent to Google; no live calls from the app.
- To check before deciding [Unverified]: whether the Google voices speak Egyptian Arabic or only Modern Standard Arabic, and whether the terms of the user's Google account allow shipping the generated audio in the app.
- Claude recommendation [Suggestion]: B, after hearing two or three sample phrases in Arabic and English.
- Samples (2026-12-08): user asked (original message) "poi la metti anche un audio, genero con Gemini API, magari mi fai vedere quali esempi prima così ti seleziono, chi dice con una voce vivace che dà emozione al bambino, giriamo il telefono per iniziare a giocare, campione". 3 sentences × 4 voices × ar/en generated with the Gemini API: design/explorations/2026-12-08_rotate_phone/voice/
- User decision (2026-12-08, original messages): "Allora, per l'arabo vorrei utilizzare la voce la home, la terza. Per l'inglese vorrei utilizzare la voce book, che è la prima." · "E metti anche le indicazioni vocali, così nell'utilizzo dell'app le persone o un ragazzo sa cosa chiede quella schermata." – generated voices are used for the spoken guidance of the app screens, starting with A-ROTATE: Arabic voice Laomedeia, English voice Puck (Claude's reading of "la home" and "book").
- Sentence: the user did not name one of the three; Claude used sentence 1 (closest to the user's own words "giriamo il telefono per iniziare a giocare, campione") **[Assumption – pending the user's choice of sentence]**.
- Still open: whether D18 (recorded voice for released activity instructions) changes too; the Gemini terms for shipping generated audio [Unverified].
- User answers (2026-12-08, original message): "la voce in inglese è sbagliata, porta ancora la prima parte dell'indicazione. La voce arabo sia corretta [...] lasci adesso le parole in arabo tradizionale come abbiamo messo, la parola al maschile va bene anche quello lì." – on-screen text stays in Modern Standard Arabic; masculine «يا بطل» kept for now (boy/girl choice: D66, BK-110). English clip generated again without any prefix (Puck, sentence 1).
- English version chosen (2026-12-08, interactive question, user's answer word for word): "Version  rotate phone" – the version already in the app (version 3 of design/explorations/2026-12-08_rotate_phone/voice/en_no_prefix/).
- Note on generation (2026-12-08): the Gemini voice models of the user's key (gemini-3.8-flash-tts, gemini-3.8-flash-lite-tts, gemini-3.1-flash-tts-preview) refuse a separate style instruction ("Developer instruction is not enabled for this model"); the style goes as a short prefix in the text, so every clip is checked by a transcription before use.
- Date decided: 2026-12-08 (guidance voices); rest open
- Impact: D18, D49, BK-109, docs/17 Q5, BK-026

### D65 – How questions and requests reach the user
- Status: Decided
- Question: How should Claude Code ask the user questions and requests?
- User decision (2026-12-08, original message): "Per le prossime volte metti anche questa regola generale nel repository. Le domande o le richieste devono avvenire in un artefatto in cui ti do le risposte direttamente lì, almeno se servono a qualcosa le ho messo anche lì come nota, o in forma di domande interattive qua."
- Date decided: 2026-12-08
- Impact: CLAUDE.md section 11, every batch report

### D66 – Boy / girl choice before Skill Building
- Status: Decided
- Question: The user proposed (2026-12-08, original message): "Magari anche possiamo mettere un selettore di ragazzo o ragazza anche quando hai fatto andiamo a giocare, si fa 2 moduli tipo ragazza o ragazzo, così si hanno poi quando gli chiede di girare il telefono 2 noti diversi. Metterlo come placeholder per il momento e mettere anche nel backlog". Open points: where exactly the choice appears (after «تنمية المهارات» on the picker, or once in the child profile), whether it is asked every time or remembered on the device, and how it fits the child profile and consent (D7) when the backend exists.
- Options: A) Two cards «ولد / بنت» after «تنمية المهارات», remembered on the device  B) Part of the child profile set by the parent or specialist (no question to the child)  C) A first, B when profiles exist
- Claude recommendation [Suggestion]: C.
- User decision (for now, 2026-12-08): "la parola al maschile va bene anche quello lì" – the masculine «يا بطل» stays until the choice exists; the choice is a backlog placeholder (BK-110).
- User decision (2026-12-08, interactive question, answer word for word): "C: cards now, profile later (Recommended)" – two cards «ولد / بنت» after «تنمية المهارات», remembered on the device; later taken from the child profile set by the parent or specialist.
- User decision (2026-12-23, interactive question, answer word for word): "Tutto al femminile (Recommended)" – girl's picture and «يا بطلة» on the home; the question is skipped when the parent has already chosen the child.
- Date decided: 2026-12-08; completed 2026-12-23
- Impact: BK-147, BK-110, BK-109 (second Arabic voice «يا بطلة»; English needs no change), AR-018, AR-019

### D67 – Side of the corner buttons in Arabic and English
- Status: Decided
- Question: Corner buttons (back, language) swap sides with the language today – top right in Arabic, top left in English (D46). Keep it?
- Options: A) Mirrored as now  B) Same side in both languages
- Claude recommendation [Suggestion]: A.
- User decision (2026-12-08, interactive question, answer word for word): "Mirrored as now (Recommended)"
- Date decided: 2026-12-08
- Impact: none (confirms D46 for the corner buttons)

### D68 – Side menu (rail) of the child screens C01–C09
- Status: Decided
- Question: The new references show four different menus (narrow rail with icon above label, wide rail with icon beside label, one white pill per item, hamburger button, no rail). Which one does the app use?
- Options: A) narrow floating panel, icon above label (BK-101, today)  B) narrow panel against the screen edge  C) icons only, label on the selected item  D) wide panel, icon beside label  E) wide, one white pill per item  F) hamburger button. Examples: design/explorations/2026-12-08_rail_styles/
- Claude recommendation [Suggestion]: A or B – six items always visible for a child who does not read yet, little width on a phone in landscape.
- User answers (2026-12-08, interactive questions, word for word): style "Show me different styles and i will select it"; logo "Tablet only (Recommended)"; game screens C05/C06 "No rail, full screen (Recommended)"; icons "Simple purple icons (Recommended)".
- User decision (style, 2026-12-08, interactive question on the rendered examples, word for word): "B – narrow at the edge"
- Date decided: 2026-12-08
- Impact: BK-099, BK-101, C03–C09


### D69 – Same style as the references in the whole app (fonts, icons, spacing, sizes)
- Status: Decided
- Origin: user 2026-12-09 (verbatim): "Fonts and icons and spaces should also be, and sizes should be also like the reference. This is for the whole application, at least for giving the same style."
- Question: How to match the references app-wide: font weight, rail, icons, scope and order. Sheets: design/explorations/2026-12-09_style_match/ (the reference font is Cairo, about weight 800).
- Options: font Cairo 800 / 900 / keep 700; rail B bigger like the reference / switch to the C02 pills; icons purple bigger / coloured 3D; scope tokens first then all screens / after BK-110.
- Claude recommendation [Suggestion]: Cairo 800; B bigger; purple bigger; tokens first, then all screens.
- User decision (2026-12-09, interactive questions, word for word): font "Cairo 800 (Recommended)"; rail "B, bigger like ref (Recommended)"; icons "Purple, bigger (Recommended)"; scope "Tokens first, then all (Recommended)".
- Date decided: 2026-12-09
- Impact: BK-113 (before BK-110); design system tokens; splash, welcome, picker, C01, C02, coming soon; D68 stays B

### D70 – BK-110 scope and details of the boy / girl choice
- Status: Decided
- Question: Scope of BK-110 (clean AR-018 poses; choice screen in the picker style with the AR-004 boy and the cleaned girl; flow picker → Skill Building → choice → turn-phone → C01, value only on the device; second Arabic clip «يا بطلة» with Laomedeia; goldens, reference sheet, APK binaa-…); how often the choice appears; whether the Arabic on-screen turn-phone text changes for a girl; how the card scene is made.
- Options: scope "OK, go" / "OK, voice later" / change; frequency "Every time, last marked" / "Only the first time"; Arabic text "Text and voice" / "Only the voice"; card scene "Drawn in Flutter" / "Cropped from reference".
- Claude recommendation [Suggestion]: OK, go; every time, last marked; text and voice; drawn in Flutter.
- User decision (2026-12-09, interactive questions, word for word): scope "OK, go (Recommended)"; frequency "Every time, last marked (Recommended)"; Arabic text "Text and voice (Recommended)"; card scene "Drawn in Flutter (Recommended)".
- Date decided: 2026-12-09
- Impact: BK-110, BK-109 (girl text «أديري الهاتف لنبدأ اللعب» and clip «يا بطلة»), AR-018, AR-019

### D71 – First game: scope, engine, item images, character
- Status: Decided
- Question: What to build so the user can see a game running on a game engine; which engine first; pictures for the items; the character next to the game (C05 reference).
- Options: Scope: A) Playable slice (BK-052 minimal + BK-054 + BK-055 + player C05 and simple end screen)  B) Engine framework only  C) Screens first, no engine. Engine: odd one out / memory cards / match identical / sort into categories. Images: ChatGPT assets + placeholder / shapes drawn in Flutter / both. Character: follows boy/girl choice / always the girl / no character.
- Claude recommendation [Suggestion]: Playable slice; Find the odd one out; ChatGPT assets + placeholder; follows boy/girl choice.
- User decision: "Playable slice (Recommended)"; "Find the odd one out (Recommended)"; "Both"; "Follows boy/girl choice (Recommended)"
- Date decided: 2026-12-09
- Impact: BK-052, BK-054, BK-055, part of BK-065 anticipated (D52 phase order relaxed for this slice by the user's choice); engine choice still [Assumption – pending D6]

### D72 – Encryption library for the local database (BK-050)
- Status: Decided
- Question: D39 chose drift + SQLCipher. The local outbox (packages/data, BK-050) works with SQLCipher or with SQLite3MultipleCiphers (sqlite3mc); the code is the same, only one line in the root pubspec.yaml (`hooks: user_defines: sqlite3: source: …`) changes. Which one should the app ship?
- Options: A) SQLCipher, as in D39 (well known; on Android it links OpenSSL and may ship an older SQLite)  B) SQLite3MultipleCiphers (no OpenSSL, current SQLite, also supports the SQLCipher format)
- Claude recommendation [Suggestion]: A) for now, as already decided in D39; revisit only if the Android build size or the SQLite version becomes a problem.
- User decision (2026-12-14, interactive question, word for word): "SQLCipher (Recommended)"
- Date decided: 2026-12-14
- Impact: BK-050 (app wiring of the outbox), BK-080

### D73 – Generate image assets with Codex CLI (ChatGPT subscription), Claude as quality gate
- Status: Decided
- Question: Should Claude Code generate the image assets itself through Codex CLI with the user's ChatGPT Plus subscription (no paid API), instead of the user pasting the prompts in ChatGPT?
- Options: A) Codex CLI run by Claude: Claude prepares the prompts, checks every file and redoes the ones that fail; the user approves the first image of each family  B) As before: the user generates the images in ChatGPT and delivers them
- Claude recommendation [Suggestion]: A), with B) as fallback when Codex is not available (plan, login, usage limits). Tested on 2026-12-19 with AR-028 `apple_red.png`. Procedure: `design/asset-generation-codex.md`; lessons L29–L39.
- User decision (2026-12-19, chat, word for word): "registra entrambi, fa il commit e il push e sistema anche il main, così procediamo con il resto."
- Date decided: 2026-12-19
- Impact: CLAUDE.md section 7, ASSET_REQUESTS.md from AR-028 on, `design/asset-generation-codex.md`, `tool/assets/codex_generate.ps1`, `tool/assets/check_asset.ps1`

### D74 – Language and location of the content validator (BK-053)
- Status: Decided
- Question: BK-053: BACKLOG and docs/12 §8.4 ask for a Dart validator CLI in packages/content (dart run benaa_content:validate), with schemas in packages/game_engine/schemas. My brief limits me to tool/content/** and a new content.yml. Which language and location should the validator use?
- Options: A) Python in tool/content  B) Dart CLI in tool/content  C) Dart in packages/content
- Claude recommendation [Suggestion]: A
- User decision (2026-12-19, interactive question, word for word): "Python in tool/content (Recommended)"
- Date decided: 2026-12-19
- Impact: BK-053; docs/12 §2 and §8.4 updated; schemas live in `tool/content/schemas`, not `packages/game_engine/schemas`

### D75 – Missing picture in content (BK-053)
- Status: Decided
- Question: Missing audio is a warning. What about a referenced image file that is missing (the app then shows a labelled placeholder in development)?
- Options: A) Error  B) Warning
- Claude recommendation [Suggestion]: A
- User decision (2026-12-19, interactive question, word for word): "Error (Recommended)"
- Date decided: 2026-12-19
- Impact: BK-053, BK-055, BK-061

### D76 – Local and CI database on PostgreSQL 17, Supabase CLI pinned (BK-114)
- Status: Decided
- Question: The Supabase CLI accepts only db.major_version 15 or 17 (no CLI version ever accepted 16). Which version for the local database, the `backend` CI image, and which CLI version in CI?
- Options: database 15 or 17; align the `backend` job image or not; CLI `latest` or a fixed version
- Claude recommendation [Suggestion]: 17, align, fix 3.7.0
- User decision (2026-12-19, interactive questions, word for word): "17 (Recommended)"; "Sì, allinea (Recommended)"; "Fissa a 3.7.0 (Recommended)"
- Date decided: 2026-12-19
- Impact: BK-114, D1, D7 (the hosted Supabase project must also be on PostgreSQL 17, the default for new projects – check when it is created), docs/16 §2

### D77 – Audio in the dashboard activity preview (BK-069, BK-062)
- Status: Decided
- Question: The W05/W10 preview runs the real engine without sound. Bundle the activity audio into the dashboard as well?
- Options: A) Silent preview (today; smaller web app)  B) Bundle the audio (preview like the child hears it; larger download)  C) Stream audio from storage once the backend exists (D7)
- Claude recommendation [Suggestion]: C, with A until D7.
- User decision: "Muta ora, streaming dopo (Recommended)" – option C (silent until D7, then audio streamed from storage)
- Date decided: 2026-12-19
- Impact: BK-069, BK-062

### D78 – What counts as "new home results" in the specialist home (BK-073)
- Status: Decided
- Question: The W01 ready-for-review list flags children with new home results. Count new sessions since the specialist's last "mark reviewed", or since a fixed period?
- Options: A) Since the last review mark (built this way)  B) Last 7 days  C) Both, configurable per center
- Claude recommendation [Suggestion]: A.
- User decision: "Configurabile per centro" – option C; new item BK-118
- Date decided: 2026-12-19
- Impact: BK-073

### D79 – Download budget per activity (NFR-PERF-05)
- Status: Decided
- Question: The validator fails an activity whose pictures and audio together exceed a budget (docs/17 §6.2: set after measuring the first real content set). Measured 2026-12-21: the largest activities use 1,001,002 bytes (all 36 CS-OBJECTS-01 pictures, 512 px WebP, no audio yet). Which limit?
- Options: A) 2 MiB per activity (room for the voices of BK-119)  B) 1.5 MiB  C) 5 MiB
- Claude recommendation [Suggestion]: A – about twice today's largest activity; the voices add tens of kB per word.
- User decision: "2 MB (Recommended)" – option A
- Date decided: 2026-12-22
- Impact: BK-115 (`BUDGET_BYTES_PER_ACTIVITY` in `tool/content/validate.py`, 2 MiB), BK-061, BK-119

### D80 – UI/UX review 2026-12-22: apply the suggested fixes
- Status: Decided
- Question: The review found 24 problems (3 critical, 15 major, 6 minor). Which suggestions are applied? Three change earlier choices: a neutral pose instead of the pointing child in games (D45, D71); a child leaves a game freely, without the adult check (FR-CM-09, D11 unchanged for adult areas); adult pages follow the phone's text size, the child area keeps 1.15 (D58).
- Options: A) All, with the suggested fix for the three  B) Only a chosen list
- Claude recommendation [Suggestion]: A, starting with what children meet first. The three points were named to the user as needing their decision.
- User decision (2026-12-22, chat, word for word): "Okay, proceed with the fixing. If you need, you can also use codex of ChatGPT, CLI, to generate assets that you need, or reference. To improve a whole screen, you can make ChatGPT to generate it as a reference." – read by Claude as option A, the three points included; told to the user at the start of the work
- Date decided: 2026-12-22
- Impact: BK-121 to BK-125; D45, D58, D71, FR-CM-09, FR-CM-03

### D81 – Communication module now or later (BK-030)
- Status: Decided
- Question: On 2026-12-22 the user asked to leave center–parent communication "under build". With "completare il tutto", is it built now?
- Options: A) Only the announcements  B) The whole module: announcements, messages with the specialist, appointments, documents and forms  C) Leave it under construction
- Claude recommendation [Suggestion]: A.
- User decision (2026-12-22, interactive question): "Tutto il modulo" – option B
- Date decided: 2026-12-22
- Impact: BK-030, P06, D7 (more personal data: covered by the legal text before real families)

### D82 – "How it went": ready answers of the parent
- Status: Decided
- Question: After a home activity, may the parent tap a ready answer ("he liked it", "was tired", "too difficult") that the specialist sees? It is a new piece of data about the child.
- Options: A) Yes, fixed optional answers, no free text, visible to the child's specialist  B) No
- Claude recommendation [Suggestion]: A.
- User decision (2026-12-22, interactive question): "Sì, risposte pronte (Recommended)" – option A
- Date decided: 2026-12-22
- Impact: BK-136, D7, D26

### D83 – Messages of a family when the specialist is absent
- Status: Decided
- Question: May an administrator answer a family in place of the assigned specialist?
- Options: A) No, another specialist is assigned to the child (as built)  B) Yes, administrators may write in every conversation
- Claude recommendation [Suggestion]: A. It keeps the circle of readers small; assigning a colleague takes a moment.
- User decision (2026-12-23, interactive question, options in Arabic): "الإدارة ترد بنفسها" – option B ("أي حد من الإدارة يقدر يكتب في محادثات كل الأسر.")
- Date decided: 2026-12-23
- Impact: BK-030. First built on A, changed to B with BK-144. The time messages are kept (730 days) and the emergency wording belong to D7.

### D84 – Language of the tips for parents
- Status: Decided
- Question: The tips and game pages mix Egyptian Arabic («إزاي تساعدوا») and Standard Arabic. Which one?
- Options: A) Simple Standard Arabic, as in the rest of the app  B) Egyptian Arabic  C) The Arabic expert decides
- Claude recommendation [Suggestion]: A.
- User decision (2026-12-23, interactive question): "Arabo standard semplice (Recommended)" – option A
- Date decided: 2026-12-23
- Impact: BK-147, BK-128, BK-136. The spoken voices of the child stay in Egyptian Arabic.

### D85 – Limit of the enlarged text on child screens
- Status: Decided
- Question: The system's enlarged text changes the parent pages but hardly the child screens (limit 1.15, D58). Keep it?
- Options: A) Keep the limit; pictures and voices guide the child  B) Raise it where there is room
- Claude recommendation [Suggestion]: A.
- User decision: "Tieni il limite (Recommended)"
- Date decided: 2026-12-23
- Impact: BK-149

### D86 – Boy or girl in the center's child profile
- Status: Decided
- Question: Today the app keeps "boy or girl" only on the device where the parent (or the first game) said it: a second phone asks again. Should the center store it in the child's profile?
- Options: A) Only on the device, asked once per phone  B) In the child's profile, set by the center or the parent (one more personal datum on the server: consent text and D7 to check)
- Claude recommendation [Suggestion]: A for now; B together with the real accounts, when the legal text is reviewed.
- User decision: "Solo sul telefono (Recommended)"
- Date decided: 2026-12-23
- Impact: BK-147, D7, D66
