# 09 – Non-functional requirements

- Backlog: BK-018 · Phase 1 · Batch 03
- Product: **Benaa – بناء** (D9), one modular app (Skill Building module + parent area + thin specialist mode, D10) and a separate Flutter Web dashboard (D2)
- Sources: `docs/brief-center.md` (sections 7, 9, 10, 11, 12, 13, 14), `docs/project/DECISIONS.md` (D1, D2, D3, D4, D5, D7, D8, D11, D14, D15, D16, D17, D18, D19, D22, D23), `CLAUDE.md` (sections 2, 6, 7, 9, 10), `docs/00-vision-scope.md`, `docs/01-market-analysis.md` (section 5), `docs/04-game-engine-catalog.md` (sections 2, 3), `docs/05-personas.md`, `docs/source/Benaa_Unified_Platform_PRD_v0.1.md` sections 10–11 (input only; our decisions win)
- Status: Draft for user review

Labels (CLAUDE.md, section 10): **[Suggestion]** = Claude's proposal, not a requirement from the brief or a user decision. **[Unverified]** = a claim that could not be confirmed. **[Assumption – pending Dx]** = proceeds on an open decision. **To be confirmed by legal check (D7)** = a privacy or legal item that the user's legal adviser must confirm; nothing in this document is legal advice.

---

## 1. How to read this document

- Each requirement has an ID (`NFR-<AREA>-NN`), a testable statement, its source, a verification method and a priority.
- **Priority** (MVP / Later) is a **[Suggestion]** for every row. The final MVP scope is decided in BK-023 and frozen at Gate G1.
- **Source codes:** `B§n` = center brief section n · `Dn` = decision · `CL§n` = CLAUDE.md section n · `CAT§n` = engine catalog section n · `PER:Xn` = persona · `MKT§5` = market analysis, regulation section · `PRD§n` = ChatGPT PRD (input only) · `VIS§n` = vision and scope.
- Requirements whose source is only `[S]` are Claude's own proposals ([Suggestion]).
- **Verification codes:** `GT` golden test · `WT` widget test · `UT` unit test · `IT` integration test (app + backend) · `DB` database/policy test (e.g. RLS tests) · `CI` automated CI check · `CR` code review checklist · `BM` benchmark on reference devices · `MAN` manual test checklist · `UX` test with real users (pilot) · `LEG` legal review · `SPR` specialist review.
- Numbers (timings, sizes) are **targets to be benchmarked**, never measured facts. They become binding only after the user approves them and a reference device is chosen (open question Q3).

Areas: 2 Localisation and RTL · 3 Accessibility · 4 Devices and layout · 5 Performance · 6 Offline and sync · 7 Privacy and data protection · 8 Security · 9 Child safety and ethics · 10 Reliability, backup, observability · 11 Maintainability · 12 Content quality · 13 Traceability · 14 Open questions.

---

## 2. Localisation and RTL (`NFR-L10N`)

| ID | Requirement | Source | Verification | Priority |
| --- | --- | --- | --- | --- |
| NFR-L10N-01 | Arabic (RTL) is the default locale on first launch; English (LTR) is selectable. Every screen of the app and dashboard works in both. | B§12, CL§10 | GT both locales; MAN | MVP |
| NFR-L10N-02 | No hard-coded UI text: every string comes from ARB files in `packages/l10n`. CI fails if a key exists in one locale and not the other. | CL§10 | CI (ARB key parity check) [S]; CR | MVP |
| NFR-L10N-03 | Layouts use direction-aware widgets (start/end, not left/right); UI chrome (back, next, progress) mirrors with the locale. | CAT§2.8, CL§10 | GT both locales | MVP |
| NFR-L10N-04 | Engine reading-direction rules of the catalog apply: ordered content starts at the start edge; content images are not mirrored by default (`mirrorInRtl: false`); spatial words keep the child's real left/right; drag gestures are direction-neutral. | CAT§2.8; brief.md Risks (RTL bugs) | GT per engine state, both locales; SPR of spatial content | MVP |
| NFR-L10N-05 | Every child-facing instruction has Egyptian Arabic audio in the Arabic locale and English audio in the English locale. Released content uses recorded voice; text-to-speech only for drafts. | B§12, D18 | CI content validation (audio file present per locale, `review` status) [S]; SPR | MVP |
| NFR-L10N-06 | Numerals in Arabic content follow the per-child setting (Western 0–9 or Eastern Arabic ٠–٩), with a default chosen by the center. Numeral style is a config/format value, never baked into images or strings. | D16, CAT§2.8, PER:C4 | UT formatter; GT counting/number engines in both styles | MVP |
| NFR-L10N-07 | Dates, times and numbers in adult screens are formatted per locale; mixed-direction text (e.g. English words inside Arabic notes) is shown with correct bidirectional isolation. | B§12; [S] | UT; GT with mixed-text fixtures | MVP |
| NFR-L10N-08 | Fonts render Arabic letter shapes and diacritics correctly at all supported text scales; the font choice is fixed in the design system (BK-019). | PER:C4; [S] | GT; SPR of letter shapes | MVP |
| NFR-L10N-09 | Golden tests cover every screen and every engine state in **both** locales across the device matrix (NFR-DEV-01). | CL§6, CAT§2.8 | CI runs goldens | MVP |
| NFR-L10N-10 | Activities can exist in one locale only (e.g. letters, rhymes); the config lists its `locales`, and the app never offers an activity in a locale it lacks. | CAT§1.3, D17 | UT content loader; CI content validation | MVP |

---

## 3. Accessibility (`NFR-A11Y`)

| ID | Requirement | Source | Verification | Priority |
| --- | --- | --- | --- | --- |
| NFR-A11Y-01 | Touch targets are at least 48 dp (Android) / 44 pt (iOS) everywhere; child game elements target at least 64 dp [Suggestion]. Targets never shrink below the minimum on `phone_small`; engines reduce items per screen or page them instead (logged, because it changes difficulty). | CL§9, CAT§2.9, PER:C1, C5 | WT asserting minimum sizes [S]; GT on `phone_small` | MVP |
| NFR-A11Y-02 | Spacing between child targets is large enough that a near-miss does not hit another option; the exact value is set in the design system [Suggestion]. | CAT§2.9, PER:C5 | GT; UX | MVP |
| NFR-A11Y-03 | System text scaling is respected in adult screens without clipping or overlap up to at least 200 % [Suggestion]. Child game screens keep layout stable (text there is secondary to audio). | CL§9, PER:C4, P1, P2 | GT at 1.0 / 1.5 / 2.0 text scale [S] | MVP |
| NFR-A11Y-04 | Adult screens (parent area, specialist mode, dashboard) target **WCAG 2.2 level AA** [Suggestion], including text contrast of at least 4.5:1 (3:1 for large text and UI components), focus visibility, keyboard operation on the web dashboard and target-size criteria. | PRD§11 (input); [S] | Automated contrast check on design tokens [S]; MAN WCAG checklist | MVP (core criteria); full audit Later |
| NFR-A11Y-05 | A **high-contrast mode** exists for child and adult screens: strong outlines, meaning never carried by colour alone (except in colour-recognition tasks), high-contrast asset variants where needed. | B§12, CAT§2.9 | GT in high-contrast mode (screenshots per CL§6) | MVP |
| NFR-A11Y-06 | A **low-stimulation mode** exists: no idle animations, no background music, softer feedback sound, plain backgrounds, low-clutter asset variants, no particle effects; item count unchanged. It is a child-profile setting that syncs to all devices. | B§7, CAT§2.9, PER:C2 | GT in low-stimulation mode; IT setting sync | MVP |
| NFR-A11Y-07 | Sound and animation are adjustable (on/off, volume) and every engine honours the global settings; reduced motion follows the OS setting. | B§12, CAT§2.9 | WT with reduced-motion flag; MAN | MVP |
| NFR-A11Y-08 | Every instruction has audio; a large replay control is always visible in play; no reading is required anywhere in child mode. | B§12, CAT§2.4, PER:C1 | GT; MAN checklist per engine | MVP |
| NFR-A11Y-09 | Every drag interaction has a tap alternative (`tapToPlace`: tap item, then tap target), selectable per child. | CAT§2.9, PER:C1, C5 | WT per drag engine | MVP |
| NFR-A11Y-10 | Touch handling tolerates whole-hand and repeated taps (configurable ignore-repeat interval per child) [Suggestion]. | PER:C5 | WT; UX | Later |
| NFR-A11Y-11 | No time pressure by default: no countdown that ends in failure; time limits are off unless the specialist sets them. | CAT§2.4, CAT§2.9, D23 | UT engine config defaults | MVP |
| NFR-A11Y-12 | Adult screens expose screen-reader semantics (labels, roles, reading order in RTL and LTR) for TalkBack, VoiceOver and browser screen readers. Child game screens give semantic labels to controls (replay, hint, exit) [Suggestion]. | PRD§11 (input); [S] | WT semantics tests; MAN with TalkBack/VoiceOver | MVP (adult screens); Later (games) |
| NFR-A11Y-13 | Charts and tables in the dashboard are readable in RTL and LTR and never use colour as the only carrier of meaning. | PER:S2 | GT; MAN | MVP |
| NFR-A11Y-14 | Switch access for children with motor limitations is supported. | CAT§2.9 ("future"), PER:C5 | UX | Later |
| NFR-A11Y-15 | The parental gate (D11) keeps children out without excluding low-literacy adults (no reading-dependent question) [Suggestion]. | D11, PER:P2 | UX with adults and children | MVP |

---

## 4. Devices and layout (`NFR-DEV`)

| ID | Requirement | Source | Verification | Priority |
| --- | --- | --- | --- | --- |
| NFR-DEV-01 | The app works on the CLAUDE.md device matrix: `phone_small` 360 × 800, `iphone` 393 × 852, `tablet_android` 800 × 1280, `ipad11` 834 × 1194, `ipad13` 1032 × 1376 (logical sizes). Sizes are re-checked against current device specs before golden tests are frozen. | CL§9 | GT per screen × locale × device | MVP |
| NFR-DEV-02 | Layouts adapt by width class only: compact < 600, medium 600–839, expanded ≥ 840. No layout depends on a device model. | CL§9 | GT; CR | MVP |
| NFR-DEV-03 | Orientation per screen (D8): Skill Building (child) landscape on phone and tablet; parent screens portrait on phone, both on tablet; specialist mode and dashboard tablet landscape and web. | D8, CL§9 | GT in the supported orientations; MAN rotation test | MVP |
| NFR-DEV-04 | Safe areas (notch, camera cut-out, home indicator) are respected in both orientations; no control sits under a system inset. | CL§9 | GT with simulated insets [S]; MAN on one notched phone | MVP |
| NFR-DEV-05 | Game engines scale the play area to the screen while keeping targets at the minimum (NFR-A11Y-01). | CL§9, CAT§2.9 | GT per engine on all matrix sizes | MVP |
| NFR-DEV-06 | Minimum OS versions (Android, iOS/iPadOS) and the supported browser list for the dashboard are defined in the architecture (BK-021) [Suggestion]; proposal for browsers: current and previous major version of Chrome, Edge, Safari and Firefox [Suggestion]. | [S]; PRD§11 ("supported device list after benchmarking") | Decision record; MAN smoke test per browser | MVP |
| NFR-DEV-07 | Parent area and child mode pass on `phone_small` (older, small Android phones). | PER:P2, C1 | GT `phone_small` | MVP |

---

## 5. Performance (`NFR-PERF`)

All values are **[Suggestion] targets to be benchmarked** on a reference mid-range Android phone and a reference tablet (to be chosen, Q3). They are not measurements.

| ID | Requirement | Source | Verification | Priority |
| --- | --- | --- | --- | --- |
| NFR-PERF-01 | Cold start to the first interactive screen within a target of about 3 s on the reference phone [Suggestion]. | [S] | BM (profile build) | MVP |
| NFR-PERF-02 | An activity already in the cache opens (loading → intro) within a target of about 1 s [Suggestion]; assets are preloaded before play starts. | CAT§2.4 | BM | MVP |
| NFR-PERF-03 | Visual or audio feedback to a tap starts within a target of about 100 ms [Suggestion], so a child connects action and feedback. | PER:C5; [S] | BM; WT timing in profile mode | MVP |
| NFR-PERF-04 | Animations and Flame scenes run without visible jank on the reference devices; target 60 fps [Suggestion]. | D3; [S] | BM (Flutter performance overlay / DevTools) | MVP |
| NFR-PERF-05 | Asset budgets per activity and per content set are defined (image resolution per density, audio format and bitrate) and checked in CI; proposed starting budget: a few MB per activity [Suggestion]. | CAT§2.3 (`assetManifest` sizes); [S] | CI asset-size check [S] | MVP |
| NFR-PERF-06 | App install size and first content download size have a budget agreed with the user after the first build; families on mobile data download content only for assigned activities. | D4, PER:P1 | BM; CI size report | MVP |
| NFR-PERF-07 | Offline play has the same responsiveness as online play: no network call blocks the play loop. | D4 | IT in airplane mode | MVP |
| NFR-PERF-08 | Dashboard (Flutter Web) first load and key views (child profile, per-skill results) have targets set after the first benchmark [Suggestion]; large lists are paginated. | D2, PRD§10 (pagination) | BM in browser | MVP |
| NFR-PERF-09 | Sync of a typical day of queued events completes in the background without blocking the UI [Suggestion]. | D4 | IT with a large fictional queue | MVP |

---

## 6. Offline and sync (`NFR-OFF`)

D4 decided option C: cache assigned activities and queue results; sync on reconnect.

| ID | Requirement | Source | Verification | Priority |
| --- | --- | --- | --- | --- |
| NFR-OFF-01 | Assigned activities, their content sets, assets and the child's settings are cached on the device, so assigned activities can be played without a connection. Only assigned content is cached (no unrestricted clinical data cache). | D4, CAT§3, PRD§10 | IT airplane mode | MVP |
| NFR-OFF-02 | Result events are written to a local, encrypted queue before sending; nothing is lost if the app is killed or the device restarts. | D4, CAT§3, B§13 (encryption) | IT kill-and-restart test | MVP |
| NFR-OFF-03 | The queue is sent on reconnect and when the app comes to the foreground, with retry and backoff. | CAT§3, PRD§10 | IT with network toggling | MVP |
| NFR-OFF-04 | Ingestion is idempotent: every event carries a UUID `eventId`; the backend stores each `eventId` once (unique constraint), so resends never create duplicates. | CAT§2.5, CAT§3, PRD§10 | DB test (duplicate insert); IT resend | MVP |
| NFR-OFF-05 | Result events are append-only; the device never edits or deletes stored events. | [S]; CAT§2.5 | DB policy test; CR | MVP |
| NFR-OFF-06 | Conflict rules [Suggestion]: (a) the server is authoritative for assignments, plans, child settings and permissions; (b) specialist-authored records are never silently overwritten by a device; (c) a change made while the device was offline (assignment paused, activity version changed) applies at the next sync; events from the old version are still accepted and keep their `activityVersion`; (d) device-local preferences that parents may change (e.g. volume) are stored per device (which settings: Q6 of personas). | D4, B§7 (specialist override), CAT§3, PRD§10 | IT conflict scenarios | MVP |
| NFR-OFF-07 | Events keep the device timestamp and time-zone offset; the server adds its own receive time. | CAT§3 | UT; DB | MVP |
| NFR-OFF-08 | The center sees home results **after the next sync**, not in real time; the dashboard shows "last synced" and "last played" per child, and the parent area shows a simple queue status ("will be sent to the center when online") [Suggestion]. | D4, CAT§3, PER:S2, P1 | IT; GT | MVP |
| NFR-OFF-09 | Login, account linking, consent and the parental gate setup need a connection; play of cached activities does not [Suggestion]. | [S] | MAN | MVP |
| NFR-OFF-10 | Cached data has an expiry and is purged on logout or when a child is removed from the device [Suggestion]. | PRD§10 (scoped caches, expiry, logout purge) | IT | MVP |
| NFR-OFF-11 | Queued events that cannot be sent for a long period (threshold to be set) are kept, and staff can see that a device has unsent data [Suggestion]. | [S] | IT | Later |

---

## 7. Privacy and data protection (`NFR-PRIV`)

Background: `docs/01-market-analysis.md`, section 5 (Egypt PDPL 151/2020 and Executive Regulations as reported there, Apple Kids Category, Google Play Families). That section is not legal advice; D7 is open and the user has asked a consultant. This document adds **no new legal claims**. Items marked **To be confirmed by legal check (D7)** must be confirmed before Phase 2 (D7 recommendation).

| ID | Requirement | Source | Verification | Priority |
| --- | --- | --- | --- | --- |
| NFR-PRIV-01 | **Parental (guardian) consent** is recorded per child before any child data is processed: who consented, for what, when, which text version; consent can be withdrawn. Form, wording and age rules: **to be confirmed by legal check (D7)**. | B§13, MKT§5, VIS§9.1 (gap 2), PER:A1 | IT consent flow; LEG | MVP |
| NFR-PRIV-02 | **Data minimisation:** only data needed for the plan and results is collected; no precise location, no contacts, no photos/voice of the child, no free text typed by the child. A data inventory lists every field, purpose and retention. | B§13, MKT§5 (Google Play Families: no location) | CR against data inventory [S]; LEG | MVP |
| NFR-PRIV-03 | Result events identify the child only by a **pseudonymous `childRef`**; no name, birth date or other direct identifier in events. The mapping to the child profile is held only in the backend under RBAC. | CAT§2.5, CL§10 | UT event schema; DB | MVP |
| NFR-PRIV-04 | **No child personal data in logs, crash reports or analytics.** Logs may hold pseudonymous IDs only; crash reports strip user data. | CL§10, B§13 | CR; automated log scan in tests [S] | MVP |
| NFR-PRIV-05 | **No third-party analytics or advertising SDKs**, no advertising ID; no data sent to third parties from child mode. | B§13, MKT§5 (Apple 1.3/5.1.4, Google Play Families), brief.md Risks | CI dependency allow-list check [S]; CR | MVP |
| NFR-PRIV-06 | **No public child profiles;** child data is visible only to linked parents/guardians and assigned staff. | B§13 | DB/RLS tests (NFR-SEC-02) | MVP |
| NFR-PRIV-07 | **Retention and deletion:** a written policy defines retention per data type and how a family requests deletion and export; deletion removes or anonymises child data in the database, storage and backups within a defined period. Periods: **to be confirmed by legal check (D7)** and the center. | B§13, PER:A1, PRD§11 | IT deletion flow; LEG | MVP (deletion on request); Later (automated retention jobs) |
| NFR-PRIV-08 | **Hosting region** of database, media storage and backups is chosen only after the legal check (reported licence/permit needs for transfers to cloud hosting outside Egypt, MKT§5). Options include a Supabase region or self-hosted Supabase (D14 note). **[Assumption – pending D7]** until then. | D7, D14, MKT§5 | LEG; decision record | MVP (blocking for production data) |
| NFR-PRIV-09 | Controller/processor roles, processing records, licences and vendor agreements with the BaaS provider are documented: **to be confirmed by legal check (D7)**. | MKT§5, PRD§11 (input) | LEG | MVP |
| NFR-PRIV-10 | A privacy policy (Arabic and English) is available in the app and stores before release; required by the store rules for apps that collect data from minors. | MKT§5 (Apple 5.1.4) | LEG; MAN | MVP |
| NFR-PRIV-11 | No real child data in the repository, test data, screenshots or golden files; all fixtures are fictional. | CL§2 | CR; CI scan for known patterns [S] | MVP |
| NFR-PRIV-12 | AI services never receive identifiable child data without an approved lawful and secure process. | B§10, PRD§11 (input) | LEG; CR | Later (AI is post-MVP) |
| NFR-PRIV-13 | Parents see summaries and specialist notes; raw trial data and staff-only suggestions (D19) are not shown to parents or children [Suggestion]. | D19, CAT§3 | DB/RLS tests; GT | MVP |
| NFR-PRIV-14 | A breach-response procedure exists (who is told, by whom, within what time): **to be confirmed by legal check (D7)**. | PRD§11 (input) | LEG; tabletop exercise [S] | Later (before production data) |

---

## 8. Security (`NFR-SEC`)

| ID | Requirement | Source | Verification | Priority |
| --- | --- | --- | --- | --- |
| NFR-SEC-01 | **Role-based access control is enforced on the server,** never only by client navigation. Roles come from the account (D22): admin, specialist, parent; child mode starts from an adult account. | B§13, B§14, D22, PRD§10 | DB/RLS tests; IT with a client that bypasses the UI | MVP |
| NFR-SEC-02 | **Supabase row-level security** is enabled on every table holding child, plan, result or consent data, with policies per role and relationship (parent ↔ own child, specialist ↔ assigned child, center boundary) [Suggestion]. A table without RLS fails CI. | D14; [S] | DB policy test suite; CI check for RLS-enabled tables [S] | MVP |
| NFR-SEC-03 | Every request is checked against the caller's entitlement to the specific child/resource; passing a child ID is never enough. | PRD§10 | DB tests with cross-family and cross-specialist cases | MVP |
| NFR-SEC-04 | A center boundary (tenant ID) exists in the data model and policies, even though multi-center has no UI in the MVP. | B§14 (multi-tenant), VIS§9.2 | DB tests | MVP (model); Later (UI) |
| NFR-SEC-05 | **Parental gate** protects the parent area and any link out, purchase or setting from child mode (D11, store rules). | D11, MKT§5 (Apple 1.3) | UX; WT | MVP |
| NFR-SEC-06 | **Specialist PIN** unlocks specialist mode on shared center tablets with fast child switching; switching clears the previous child's state completely; specialist mode locks after inactivity (period [Suggestion], e.g. a few minutes). | D11, PER:S1 | IT child-switch test; WT | MVP |
| NFR-SEC-07 | **Encryption in transit:** all traffic uses TLS; no plain-HTTP endpoints. | B§13 | MAN; CI config check [S] | MVP |
| NFR-SEC-08 | **Encryption at rest:** server data and backups are encrypted at rest (provider feature to be confirmed for the chosen Supabase plan or self-host setup **[Unverified]**); on the device, cached child data and the event queue are encrypted, with keys in the platform secure storage (Keychain / Keystore). | B§13, CAT§3, PRD§10 | Provider documentation check; CR; IT | MVP |
| NFR-SEC-09 | **Audit log** (append-only) records: login of staff, account and role changes, consent changes, child-profile access by staff, data export and deletion, content publish/approval, setting overrides. Retention per D7. | B§13, PER:A1 | DB test; IT | MVP (write); Later (audit UI, VIS§8.3) |
| NFR-SEC-10 | **Secrets:** no credentials in the repository; only the public client key is shipped in apps; privileged keys (e.g. Supabase service role) live only in server-side functions or CI secrets. | CL§2 | CI secret scan [S]; CR | MVP |
| NFR-SEC-11 | Staff sessions expire; account recovery is defined; multi-factor authentication for admin and specialist accounts where the BaaS supports it [Suggestion] **[Unverified]** (feature availability to be checked in BK-021). | PRD§11 (input) | IT; MAN | MVP (expiry); Later (MFA) |
| NFR-SEC-12 | Private files (reports, documents) use short-lived signed links; asset URLs contain no personal data. | PRD§10 | IT | MVP |
| NFR-SEC-13 | Dependencies are scanned for known vulnerabilities and kept updated; rate limits apply to auth and sync endpoints [Suggestion]. | PRD§11 (input) | CI dependency check [S] | Later |
| NFR-SEC-14 | A security review (threat model + RLS review) is done before the pilot uses real child data [Suggestion]. | [S] | Review report | MVP (before pilot) |

---

## 9. Child safety and ethics (`NFR-SAFE`)

| ID | Requirement | Source | Verification | Priority |
| --- | --- | --- | --- | --- |
| NFR-SAFE-01 | **No leaderboards** or any comparison between children. | B§11, CL§10 | CR; GT review of reward screens | MVP |
| NFR-SAFE-02 | **No punishment mechanics:** no lost stars, lives, buzzers, red crosses or failure screens; "try again" is neutral. | B§11, CAT§2.4 | GT feedback states per engine | MVP |
| NFR-SAFE-03 | **No streaks** ("consecutive days"), **no time shown to the child**, and the child's level is a journey stage, never a developmental level or percentage. | D23 | GT; CR | MVP |
| NFR-SAFE-04 | **No addictive patterns:** daily plans have an end ("done for today"); rewards are for effort and completion, not time spent; no push notifications to the child. | B§11, PER:C3 | MAN; GT | MVP |
| NFR-SAFE-05 | **No diagnosis claims:** results, reports, suggestions and store/marketing text never present play data as a diagnosis or validated assessment; reports carry a clear "practice data, not a diagnosis" statement. Suggestions from play are shown only to staff (D19). | B§9, B§10, D19, MKT§6 risk 1 | CR wording checklist; SPR of report texts | MVP |
| NFR-SAFE-06 | Every result shows its context: center or home, independent or assisted, source (game / specialist observation / parent report). | CAT§2.5, PER:S1, S2, C5 | UT event schema; GT dashboard | MVP |
| NFR-SAFE-07 | **No ads** and no in-app purchases in child mode; no links out of child mode without the parental gate. | B§13, MKT§5 | CR; MAN | MVP |
| NFR-SAFE-08 | **AI-generated content** (when introduced) is marked as AI-generated and cannot be assigned until a specialist approves it. | B§10, CL§10 | DB constraint on `review.status`; SPR | Later (AI post-MVP); rule in schema MVP |
| NFR-SAFE-09 | Images are original, child-appropriate, calm and contain no text; no known characters or brands. | CL§7 | MAN asset acceptance (AR checklist) | MVP |

---

## 10. Reliability, backup and observability (`NFR-REL`)

| ID | Requirement | Source | Verification | Priority |
| --- | --- | --- | --- | --- |
| NFR-REL-01 | Backend outage does not stop play of cached activities (follows from D4). | D4 | IT with backend unreachable | MVP |
| NFR-REL-02 | Backups of database and storage run at least daily [Suggestion]; a restore is tested before the pilot and then periodically. Backup frequency and retention depend on the Supabase plan or self-host setup **[Unverified]**. | PRD§11 (input); [S] | Restore drill record | MVP (before pilot) |
| NFR-REL-03 | Recovery objectives (how much data may be lost, how long the service may be down) and an availability target are agreed with the center [Suggestion]; proposal for the pilot: business-hours support, no 24/7 commitment, since one person runs the platform (D5). | D5, PRD§11 (input) | Agreed document | MVP |
| NFR-REL-04 | **Crash reporting without PII:** crashes are reported with app version, device class and stack trace only; no child data, no free text. Tool choice must respect NFR-PRIV-05 (open question Q4). | CL§10, PRD§11 | CR of crash payload; IT | MVP |
| NFR-REL-05 | Structured server logs with pseudonymous IDs, error rates of sync ingestion and auth failures are visible to the maintainer [Suggestion]. | PRD§10 (structured logs) | MAN | MVP |
| NFR-REL-06 | Staff can see sync health per child/device ("last synced", unsent events) (see NFR-OFF-08). | D4, PER:S2 | GT; IT | MVP |
| NFR-REL-07 | Schema migrations are versioned and reversible or forward-fixable, and tested on a copy of a fictional dataset before production. | [S] | CI migration test | MVP |
| NFR-REL-08 | Old app versions keep syncing after a backend change, or are asked to update (minimum supported app version) [Suggestion]; events carry `appVersion`. | CAT§2.5 | IT with previous app build | Later |

---

## 11. Maintainability (`NFR-MAINT`)

One person builds and maintains the platform with Claude Code (D5), so maintainability is a primary quality.

| ID | Requirement | Source | Verification | Priority |
| --- | --- | --- | --- | --- |
| NFR-MAINT-01 | One monorepo managed with Melos (pub workspaces): `apps/benaa_app`, `apps/dashboard`, shared packages (`design_system`, `l10n`, `core_models`, `data`, `game_engine`, `engines`). | CL§8, D2, D10, repo `pubspec.yaml` | CI bootstrap | MVP |
| NFR-MAINT-02 | CI runs on every change: format check, `analyze`, unit/widget/golden tests, with a pinned Flutter version so goldens are reproducible. Merging requires green CI. | CL§5, `.github/workflows/ci.yml` | CI | MVP |
| NFR-MAINT-03 | Engines are data-driven: a new exercise needs only JSON config and content, no code change (Gate G3); about 7 shared code families with presets (D15). | CL§1, D15, CAT§1–2 | IT: add an exercise from JSON only | MVP |
| NFR-MAINT-04 | Activity configs and content sets are validated against a versioned schema in CI (`schemaVersion`); invalid content fails the build. | CAT§2.2, PRD§10 | CI | MVP |
| NFR-MAINT-05 | Colours, spacing and fonts come only from design-system tokens; no hex values in app code (lint or CI grep check [Suggestion]). | CL§10 | CI check [S] | MVP |
| NFR-MAINT-06 | Test coverage targets per package are set (higher for `game_engine`, `data` sync and RLS policies) [Suggestion]; the shared engine contract has contract tests every engine must pass. | CAT§2; [S] | CI coverage report | MVP |
| NFR-MAINT-07 | Architecture decisions are recorded as ADRs in `docs/decisions/`; changes follow CLAUDE.md commit discipline (one commit per task, no history rewrite). | CL§2, CL§4, brief.md Risks | CR | MVP |
| NFR-MAINT-08 | Avoid unnecessary complexity in the MVP: BaaS instead of a custom backend, no microservices, Flame only where real-time rendering is needed. | B§14, D1, D3 | CR at architecture review (BK-021) | MVP |
| NFR-MAINT-09 | Dependencies are kept minimal; each new third-party package is justified in the PR (licence, maintenance, privacy impact) [Suggestion]. | D5, NFR-PRIV-05 | CR | MVP |

---

## 12. Content quality (`NFR-CONT`)

| ID | Requirement | Source | Verification | Priority |
| --- | --- | --- | --- | --- |
| NFR-CONT-01 | Every activity has a review status (`draft` · `in_review` · `approved`, approver, date); only `approved` activities can be assigned or published. The admin cannot approve clinical content alone [Suggestion]. | B§10, CAT§2.2, PER:A1 | DB constraint; IT | MVP |
| NFR-CONT-02 | Activities and content sets are versioned; every change increments `version`; result events carry `activityVersion`, so results stay interpretable after edits. | CAT§2.2, CAT§3 | UT; DB | MVP |
| NFR-CONT-03 | One config per exercise with per-locale text and audio (D17); Arabic and English versions cannot drift apart; CI reports missing locale parts for activities that declare both locales. | D17, CAT§1.3 | CI | MVP |
| NFR-CONT-04 | Released audio is recorded Egyptian Arabic (and English) voice; TTS is allowed only in `draft`. Audio has consistent loudness and format per the content production guide (BK-026) [Suggestion]. | D18, MKT§6 risk 5 | CI (TTS flag vs status) [S]; SPR listening check | MVP |
| NFR-CONT-05 | Each asset in the manifest records origin and licence note; images follow `design/asset-style.md` and contain no text. | CAT§2.3, CL§7 | CI manifest check; MAN | MVP |
| NFR-CONT-06 | Success criteria, levels, hint levels and mastery rules come from the specialist/clinical owner (D6), never from defaults in code. | CAT§2.2, CAT§2.6, VIS§9.1 | CR; SPR | MVP |
| NFR-CONT-07 | Low-stimulation and high-contrast asset variants exist where the base asset would violate those modes. | CAT§2.3, CAT§2.9 | GT in both modes | MVP |

---

## 13. Traceability (NFR → source)

Each row lists the main sources; full detail is in the tables above.

| NFR | Brief (`brief-center.md`) | Decisions | Other sources |
| --- | --- | --- | --- |
| L10N-01 | §12 | – | CL§10 |
| L10N-02 | – | – | CL§10 |
| L10N-03 | §12 | – | CAT§2.8 |
| L10N-04 | – | – | CAT§2.8, brief.md Risks |
| L10N-05 | §12 | D18 | – |
| L10N-06 | – | D16 | CAT§2.8, PER:C4 |
| L10N-07 | §12 | – | [S] |
| L10N-08 | §12 (clear typography) | – | PER:C4 |
| L10N-09 | – | – | CL§6, CAT§2.8 |
| L10N-10 | – | D17 | CAT§1.3 |
| A11Y-01, -02 | §12 (large elements) | – | CL§9, CAT§2.9, PER:C1, C5 |
| A11Y-03 | – | – | CL§9, PER:C4, P1, P2 |
| A11Y-04 | – | – | PRD§11, [S] |
| A11Y-05 | §12 | – | CAT§2.9 |
| A11Y-06 | §7, §11 | – | CAT§2.9, PER:C2 |
| A11Y-07 | §12 | – | CAT§2.9 |
| A11Y-08 | §12 | – | CAT§2.4, PER:C1 |
| A11Y-09 | – | – | CAT§2.9, PER:C1, C5 |
| A11Y-10 | – | – | PER:C5 |
| A11Y-11 | §6 (time limits if appropriate) | D23 | CAT§2.4 |
| A11Y-12 | – | – | PRD§11, [S] |
| A11Y-13 | – | – | PER:S2 |
| A11Y-14 | – | – | CAT§2.9, PER:C5 |
| A11Y-15 | – | D11 | PER:P2 |
| DEV-01, -02, -05 | §12 (tablet and landscape mobile) | – | CL§9 |
| DEV-03 | §12 | D8 | CL§9 |
| DEV-04 | – | – | CL§9 |
| DEV-06 | – | – | PRD§11, [S] |
| DEV-07 | – | – | PER:P2, C1 |
| PERF-01 – PERF-09 | §14 (offline) | D2, D3, D4 | CAT§2.3, PRD§10, [S] |
| OFF-01 – OFF-03 | §14 | D4 | CAT§3, PRD§10 |
| OFF-04, -05, -07 | – | D4 | CAT§2.5, CAT§3, PRD§10 |
| OFF-06 | §7 (specialist override) | D4 | CAT§3, PRD§10 |
| OFF-08 | – | D4 | CAT§3, PER:S2, P1 |
| OFF-09 – OFF-11 | – | D4 | PRD§10, [S] |
| PRIV-01 | §13 | D7 | MKT§5, VIS§9.1 |
| PRIV-02 | §13 | D7 | MKT§5 |
| PRIV-03, -04 | §13 | – | CAT§2.5, CL§10 |
| PRIV-05 | §13 | D7 | MKT§5, brief.md Risks |
| PRIV-06 | §13 | – | – |
| PRIV-07 | §13 | D7 | PRD§11 |
| PRIV-08, -09 | §13 | D7, D14 | MKT§5 |
| PRIV-10 | §13 | – | MKT§5 |
| PRIV-11 | – | – | CL§2 |
| PRIV-12 | §10 | – | PRD§11 |
| PRIV-13 | – | D19 | CAT§3 |
| PRIV-14 | §13 | D7 | PRD§11 |
| SEC-01, -03 | §13, §14 | D22 | PRD§10 |
| SEC-02 | §13 | D14 | [S] |
| SEC-04 | §14 (multi-tenant) | – | VIS§9.2 |
| SEC-05 | – | D11 | MKT§5 |
| SEC-06 | – | D11 | PER:S1 |
| SEC-07, -08 | §13 (encryption) | – | CAT§3, PRD§10 |
| SEC-09 | §13 (audit logs) | – | PER:A1 |
| SEC-10 | – | – | CL§2 |
| SEC-11 – SEC-13 | – | – | PRD§10–11 |
| SEC-14 | – | – | [S] |
| SAFE-01, -02 | §11 | – | CL§10, CAT§2.4 |
| SAFE-03 | §11 | D23 | – |
| SAFE-04 | §11 | – | PER:C3 |
| SAFE-05 | §9, §10 | D19 | MKT§6 |
| SAFE-06 | §9 | – | CAT§2.5, PER:S1, S2 |
| SAFE-07 | §13 | – | MKT§5 |
| SAFE-08 | §10 | – | CL§10 |
| SAFE-09 | §12 (original assets) | – | CL§7 |
| REL-01, -06 | §14 | D4 | PER:S2 |
| REL-02, -03 | – | D5 | PRD§11 |
| REL-04, -05 | §13 | – | CL§10, PRD§10–11 |
| REL-07, -08 | – | – | CAT§2.5, [S] |
| MAINT-01, -02 | – | D2, D5, D10 | CL§5, CL§8, CI workflow |
| MAINT-03, -04 | §5, §6 | D15 | CL§1, CAT§2 |
| MAINT-05 | §12 (branding) | – | CL§10 |
| MAINT-06, -07, -09 | – | D5 | CL§2, CL§4 |
| MAINT-08 | §14 | D1, D3 | – |
| CONT-01 | §10 | D6 (open) | CAT§2.2, PER:A1 |
| CONT-02 | – | – | CAT§2.2, CAT§3 |
| CONT-03 | – | D17 | CAT§1.3 |
| CONT-04 | §12 | D18 | MKT§6 |
| CONT-05 | §12 | D25 | CL§7, CAT§2.3 |
| CONT-06 | §6, §9 | D6 (open) | CAT§2.6, VIS§9.1 |
| CONT-07 | §7, §12 | – | CAT§2.9 |

**Coverage of brief section 13** (privacy and safeguarding): parental consent → PRIV-01 · secure storage → SEC-08, OFF-02 · RBAC → SEC-01–03 · data minimisation → PRIV-02, PRIV-03 · encryption → SEC-07, SEC-08 · audit logs → SEC-09 · retention and deletion → PRIV-07 · no advertising → PRIV-05, SAFE-07 · no public profiles → PRIV-06 · no unnecessary sensitive data → PRIV-02 · Egyptian law and GDPR where applicable → PRIV-01, -07, -08, -09, -14 (all pending D7).

---

## 14. Open questions

| # | Question | For | Affects |
| --- | --- | --- | --- |
| Q1 | Legal check (D7): consent form and age rules, retention periods, hosting region (in Egypt or abroad with licence/permit), controller licence, breach-notification duties, whether GDPR applies. | User's legal adviser | PRIV-01, -07, -08, -09, -14; SEC-08; D14 region |
| Q2 | Will the app be listed in the Apple Kids Category / Google Play "Families" (designed for children) or as a general app with a child mode? The single app has adult roles (D10). The listing changes which store rules apply. | User (+ legal) | PRIV-05, SAFE-07, SEC-05, crash-reporting choice |
| Q3 | Which reference devices (mid-range Android phone, tablet) are used for performance benchmarks? Depends on the devices families actually use (personas Q3). | User / center | NFR-PERF-01 – 09 |
| Q4 | Which crash-reporting tool is acceptable without third-party analytics? Options: a self-hosted or privacy-focused tool, the BaaS's own logs, or none in child mode. | User | REL-04, PRIV-05 |
| Q5 | Which settings may parents change on their device (volume, low-stimulation) and which only specialists? | Center (personas Q6) | OFF-06(d), A11Y-06 |
| Q6 | In Arabic, do adult screens and child-mode UI numerals also follow the per-child numeral setting (D16 covers content), or only content? | User / clinical owner (D6) | L10N-06 |
| Q7 | Recovery and availability expectations of the center for the pilot (business hours only?). | User / center | REL-02, REL-03 |
| Q8 | Is MFA for staff required for the pilot, or later? | User (+ legal) | SEC-11 |
| Q9 | Written Arabic register in the UI: Modern Standard Arabic or Egyptian Arabic for adult screens (audio is Egyptian, D18)? | User / center | L10N-01, content (BK-026) |
| Q10 | Are WCAG 2.2 AA (adult screens) and the proposed numeric targets accepted as project targets? | User | A11Y-04, PERF |

---

## 15. Assumptions

- **[Assumption – pending D7]** Production child data is not stored until the legal check confirms hosting, consent and licences; development and tests use fictional data only.
- Supabase (D14) is the backend; RLS, storage and auth features are taken from Supabase as a PostgreSQL-based BaaS; exact plan features (backups, encryption at rest, MFA, regions) are **[Unverified]** and are checked in BK-021.
- The engine contract and result events of `docs/04-game-engine-catalog.md` section 2 (themselves [Suggestion]) are the basis for the offline, privacy and content requirements.
- AI features are post-MVP (VIS§9.2; PRD§12); AI-related NFRs are rules for later.
