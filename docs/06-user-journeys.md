# 06 – User journeys

- Backlog: BK-015 · Phase 1 · Batch 03 · Visual: yes (user flows define UI; the user approves them, CLAUDE.md section 6)
- Sources: `docs/brief-center.md` (sections 7, 8, 9, 10, 11, 12, 13), `docs/project/DECISIONS.md`, `docs/project/USER_INPUT.md`, `docs/05-personas.md`, `docs/02-curriculum.md` (section 5 plan mechanics, 6 hints, 7 center vs home), `docs/04-game-engine-catalog.md` (2.4 lifecycle, 2.5 result events, 3 home monitoring), `docs/20-prd-review.md` and `docs/07-sitemap.md` (route IDs)
- Decisions applied: D2, D4, D8, D10, D11, D16, D19, D20, D22, D23
- Open decisions used as assumptions: D24, D26, D27, D28 (Claude's recommended option, marked **[Assumption – pending Dxx]**); D6 (mastery values) and D7 (consent text) stay open
- Status: Draft for user review

Labels (CLAUDE.md section 10): **[Suggestion]** = Claude's proposal. **[Unverified]** = not confirmed. **[Assumption – pending Dx]** = proceeds on an open decision.

> All people and children below are the **fictional personas** of `docs/05-personas.md`. No real child data. Route IDs (A, C, P, S, W) are working IDs **[Suggestion]** and match `docs/07-sitemap.md`.

---

## 1. Overview

The brief's workflow (section 8) is the spine of the journeys:

> Initial assessment → Developmental profile → Identification of strengths and difficulties → Individual goals → Activity assignment → Training sessions → Performance measurement → Specialist review → Updated intervention plan.

D19 adds one rule: **the assessment step is optional for starting play.** A child can be assigned activities and play before any center assessment; staff-only suggestions appear on the profile.

| # | Journey | Persona(s) | Brief section 8 step | Main routes |
| --- | --- | --- | --- | --- |
| J1 | Onboarding by invitation | Heba (A1), Rania (P1) | (before the workflow) | W08, W09, A02, A03, A05, A04, P01 |
| J2 | Intake → profile → goals → assignment | Ahmed (S2), Omar (C3) | Assessment → profile → strengths/difficulties → goals → assignment | W02, W03, W04, W05, W06 |
| J3 | Center session on a shared tablet | Dr. Mona (S1), Youssef (C1), Karim (C5) | Training sessions (center) | A07, S01, C01–C06, S02 |
| J4 | Home play offline, then sync | Omar (C3), Rania (P1) | Training sessions (home) → performance measurement | P02, C01, C03–C06, A07 |
| J5 | Specialist review and plan change | Ahmed (S2) | Specialist review → updated plan | W01, W07, W03, W04, W06 |
| J6 | Parent follows progress and home tasks | Rania (P1), Hagga Samira (P2) | (feedback to family) | P01–P04, A08 |
| J7 | Low-stimulation child | Malak (C2), her father, Ahmed (S2) | Assignment (accommodations) | W03, W06, P05, C01–C06 |
| J8 | Leaving child mode | Youssef (C1), Rania (P1), Dr. Mona (S1) | – | C05, C01 rail, A07, P01/P05, S01 |
| J9 | Publishing a reviewed activity | Heba (A1), Dr. Mona (S1) | (content for assignment) | W10, W05 |
| J10 | Errors and edge cases | Omar (C3), Karim (C5), Hagga Samira (P2) | all | C05, C06, P02, W07 |

Section 12 has the Mermaid flowchart for the core loop (J4 + J5).

---

## 2. J1 – Onboarding: the center invites a parent

- **Persona:** Heba (A1, admin) and Rania (P1, mother of Youssef C1).
- **Trigger:** Youssef's family joins the center.
- **Principle:** no open self-registration; accounts are created by the center by invitation, and staff verify the guardian [Suggestion] (20-prd-review A03). Roles come from the account (D22).

**Steps**

| # | Who | Route | Action |
| --- | --- | --- | --- |
| 1 | Heba | W09 | Creates the child record (first name or nickname, birth year, language, numeral style default per D16), assigns Dr. Mona as specialist |
| 2 | Heba | W08 | Creates a guardian invitation for Rania's phone number or email, role "guardian", linked to Youssef |
| 3 | Rania | (SMS/email) | Receives the invitation link or code [Suggestion] |
| 4 | Rania | A01 → A02 → A03 | Installs the app, opens it, chooses "accept invitation", sets a password |
| 5 | Rania | A05 | Reads the consent text (what data, who sees it, how to withdraw) and accepts. Text pending D7 |
| 6 | Rania | A04 | Sees only her role and her linked child (D22) |
| 7 | Rania | P01 | Parent home: empty state "Dr. Mona will add Youssef's activities soon" [Suggestion] |
| 8 | Rania | C08 (first run) | Optional: Youssef picks an avatar the first time child mode opens |

- **Emotions / pain points:** Rania is busy and unsure what the app does with her child's data; a long form or a password rule she does not understand makes her give up. Heba fears linking a child to the wrong guardian.
- **System events:** `invitation_created`, `invitation_accepted`, `consent_recorded` (with version and timestamp, audit log – brief section 13) [Suggestion]; no child data before consent.
- **Success outcome:** guardian account active, consent recorded, child linked, specialist assigned.
- **Edge cases:** invitation expired → Heba resends from W08. Wrong phone number → invitation revoked, nothing linked. Two guardians (father too) → second invitation for the same child. Guardian declines consent → child mode is not available for this account; center can still record center sessions only if the legal check allows it [Unverified – D7]. Grandmother Hagga Samira (P2) → parents accept the invitation; Samira uses their device or is invited as a second guardian with help at the center [Suggestion].
- **Design implications:** A03 needs an "accept invitation" sub-flow and no "create account" button; A05 must be short, Arabic-first, with an audio option for low-literacy guardians [Suggestion]; W08/W09 need a confirmation step showing child + guardian side by side before linking.

---

## 3. J2 – Specialist intake → profile → goals → assignment

- **Persona:** Ahmed (S2) for Omar (C3, attention difficulties).
- **Trigger:** Omar is newly assigned to Ahmed; school feedback, no center assessment yet.

**Steps**

| # | Route | Action | Brief step |
| --- | --- | --- | --- |
| 1 | W02 → W03 | Opens Omar's profile (overview tab, empty) | – |
| 2 | W03 | **Optional:** records an assessment entry (instrument name, date, notes, his interpretation) – the app runs no test (D19) | Initial assessment |
| 3 | W03 | Writes strengths and difficulties per domain in the developmental profile | Profile; strengths/difficulties |
| 4 | W04 | Creates the plan: goals per skill ID (sustained attention, visual search), target level, mastery criteria fields (values by D6), review date | Individual goals |
| 5 | W05 | Filters the library by skill and level, previews activities (preview records no child data) | – |
| 6 | W06 | Assigns 3 activities: place (home / center / both), frequency, starting difficulty, mode `fixed`, "reveal choices after audio" on, parent guidance text | Activity assignment |
| 7 | – | Plan version 1 saved; assignments sync to the family device at its next connection (D4) | – |

**D19 variant (play before assessment).** Ahmed skips step 2 and assigns one or two practice activities right away. Omar plays; after a few days W03 shows **staff-only suggestions** (e.g. "many fast errors at round start") [Suggestion]. They are never shown to the child or parent and never worded as a diagnosis.

- **Emotions / pain points:** Ahmed wants to start quickly without a full intake; he dislikes forms that force a score or diagnosis field.
- **System events:** `plan_version_created`, `assignment_created` (assignmentId, activityId + version, difficulty bounds, place); suggestions computed on the backend, flagged `staff_only`.
- **Success outcome:** an active plan with goals and assigned activities; the child can play.
- **Edge cases:** no reviewed activity exists for a goal → goal saved, "no activity yet" shown, off-screen task for parents instead (curriculum 7). Activity version changes later → existing assignments keep their version until Ahmed updates [Suggestion].
- **Design implications:** assessment fields optional, never blocking; plan editor skill-centred, not game-centred; W06 as a side panel so assigning several activities is fast; a visible "staff only" badge on suggestions.

---

## 4. J3 – Center session on a shared tablet

- **Persona:** Dr. Mona (S1) with Youssef (C1) at 10:00 and Karim (C5) at 10:45.
- **Trigger:** session time; tablet is shared by several specialists and children.

**Steps**

| # | Route | Action |
| --- | --- | --- |
| 1 | A04 → A07 (PIN) → S01 | Unlocks specialist mode with her PIN; sees today's assigned children only |
| 2 | S01 → C01 | Picks Youssef; child mode opens with his settings, avatar and cached plan |
| 3 | C03 → C04 → C05 + S02 | Starts "sound–picture match"; the session overlay tags results `center_session` |
| 4 | C05 + S02 | When she points at the screen, she taps **"adult-assisted"** once; the trial is stored as assisted (curriculum 6.1) |
| 5 | C06 | Youssef finishes; calm reward; next activity or back to C01 |
| 6 | C01 → A07 (PIN) → S01 | Session ends: PIN, back to the switcher. **All of Youssef's state is cleared** |
| 7 | S01 → C01 | Picks Karim: 2 large choices, reinforcement after every response (his settings) |
| 8 | S01 | After sessions: optional quick note (observation, private or releasable – D26) |

- **Emotions / pain points:** Dr. Mona has minutes between children; any logout/login breaks the session. Fear of the previous child's data appearing for the next child. Karim's physical help must not look like failure.
- **System events:** `activity_started` (context `center_session`), `trial_result`, `hint_shown`, `adult_assist`, `activity_ended`; queued and synced like home events (center Wi-Fi may also drop).
- **Success outcome:** two sessions run without logout; results stored per child, with assisted vs independent kept apart.
- **Edge cases:** wrong child picked → exit via A07 before play; partial events kept but can be marked "wrong child" by the specialist in W07 [Suggestion]. Specialist forgets to end the session → auto-lock to S01 after inactivity [Suggestion]. Another specialist takes the tablet → her own PIN shows her own children only.
- **Design implications:** child switch in ≤ 2 taps after PIN; "adult-assisted" as one large, unobtrusive button visible only in center context; S01 lists only assigned children; full state purge on switch (20-prd-review: scoped cache, logout purge).

---

## 5. J4 – Home play offline, then sync (core loop, part 1)

- **Persona:** Omar (C3) on Rania's phone (P1 also fits Omar's family) in landscape (D8).
- **Trigger:** evening; Rania wants Omar to do today's practice. Mobile data is weak.
- **Core loop (USER_INPUT, confirmed):** the child plays assigned games on a phone; the center sees and manages statistics and the plan.

**Steps**

| # | Route | Action | System |
| --- | --- | --- | --- |
| 1 | P01 → P02 | Rania sees "today: 3 activities, about 10 minutes" and the guidance | Plan read from cache |
| 2 | P02 → C01 | Taps "start child mode", hands the phone to Omar | Device in child mode; adult areas locked (D11) |
| 3 | C01 → C03 | Omar taps "Start now"; today's 3 activities | Assignments and content cached (D4) |
| 4 | C04 → C05 | Audio instruction plays; choices appear after it (his setting) | `activity_started` |
| 5 | C05 | Plays trials; uses one hint; one wrong answer gets a neutral "try again" | `trial_result`, `hint_shown` |
| 6 | C06 | "Well done!"; no time shown (D23) | `activity_ended` (completed) |
| 7 | C03 → … → C06 | After the 3rd activity: **"done for today"**; child mode stops offering more | No endless list (persona C3) |
| 8 | A07 → P01 | Rania passes the gate; P01 shows "3 of 3 done – will send to the center when online" [Suggestion] | Events in encrypted local queue, `queuedOffline: true` |
| 9 | – | Later the phone connects or the app comes to the foreground | Queue sent; backend de-duplicates by `eventId` |
| 10 | – | P01 changes to "sent to the center" | Sync acknowledged |

- **Emotions / pain points:** Omar wants it short and clear; Rania worries the results are lost without internet and that the child reaches settings.
- **Success outcome:** results stored on the server per child, skill, assignment and plan version, with context `home`. The center sees them **after the next sync, not in real time** (D4).
- **Edge cases:** see J10 (lost connection mid-play, app killed, device clock wrong). Plan changed by the specialist while offline → the device applies it at the next sync; events keep the `activityVersion` they were played with.
- **Design implications:** sync status in plain words in the parent area only, never in child mode; "done for today" end state; no network spinner blocking play.

---

## 6. J5 – Specialist reviews home results and adjusts the plan (core loop, part 2)

- **Persona:** Ahmed (S2), Monday review.
- **Trigger:** W01 shows Omar in "recent home activity" and, later, "criteria met – ready for review" (curriculum 5.5).

**Steps**

| # | Route | Action |
| --- | --- | --- |
| 1 | W01 | Sees review list, "last played" and "last synced" per child [Suggestion]; filter "no home play in 7 days" |
| 2 | W07 | Opens Omar's results **per skill and per goal**, never one overall score; filters home vs center, independent vs assisted, game vs observation/parent report |
| 3 | W03 | Reads staff-only suggestions (D19) and any `difficulty_recommendation` (mode `recommend`) |
| 4 | W06 | **Override:** raises difficulty one step (e.g. more distractors) and locks it; or swaps an activity; or changes frequency |
| 5 | W04 | Confirms mastery of a goal (closes it or opens the next level) – the app never does this alone; plan version 2 saved with history |
| 6 | W07 | **[Assumption – pending D26]** releases a per-skill summary and a short note to the parent |
| 7 | – | Omar's phone receives the new plan at the next sync |

- **Emotions / pain points:** Ahmed needs context (was a parent helping? did the child play at all?); misleading charts or numbers read as diagnosis worry him.
- **System events:** derived indicators (consistency, trends) on the backend; `plan_version_created`, `assignment_updated` (`lockedBy`), `release_to_parent` [Assumption – pending D26].
- **Success outcome:** plan updated from evidence; change reaches the device; parent sees only released content.
- **Edge cases:** no data since last review → "not played" is shown as information, not as failure; reminder via P04 note. Conflicting edits by two specialists → last-write with version warning [Suggestion]. Suggestions must never be visible to parent or child (D19).
- **Design implications:** W07 skill-centred with context chips (source, place, assisted); "not a diagnosis" wording on every report (brief section 9); override always wins over recommendations (brief section 7).

---

## 7. J6 – Parent follows progress and home tasks

- **Persona:** Rania (P1) on the bus; variant Hagga Samira (P2, low literacy, Arabic only).
- **Trigger:** notification (if A08 is in the MVP) or her own check.
- **[Assumption – pending D26]** option C: activity done / not done appears automatically after sync; per-skill progress and notes only after the specialist releases them.

**Steps**

| # | Route | Action |
| --- | --- | --- |
| 1 | A08 or P01 | "Dr. Mona added a note" (no personal data in the notification preview) |
| 2 | P01 | Child summary: this week's activities done / not done (automatic) |
| 3 | P04 | Reads the released note: "practise naming fruits 3 times this week" |
| 4 | P02 | Weekly plan: home activities + one off-screen task with "how to help" (text and audio [Suggestion]) |
| 5 | P03 | Progress in plain words per skill, only for released skills; no percentages to compare |
| 6 | P02 | After an off-screen task: taps "went well / partly / not yet" → stored as `parent_report`, never mixed with game data |

- **Hagga Samira variant:** presses "listen" on the activity card to hear Egyptian Arabic guidance; one big "start Karim's practice" button; faces instead of text for feedback.
- **Emotions / pain points:** fear of being judged by low numbers; long reports; notifications at bad times. Samira fears "breaking" the phone.
- **Success outcome:** the parent knows what to do this week and sees progress without clinical numbers.
- **Edge cases:** nothing released yet → P03 shows "your specialist will share progress after the next review" (not an empty chart). Two children → child switcher in the P01 header. If D26 is decided as A or B, P03 shows all after sync (A) or nothing until release (B).
- **Design implications:** summary-first P01; audio guidance as a content item per home activity (affects BK-026 volume); quiet hours for notifications [Suggestion]; `phone_small` layout must pass.

---

## 8. J7 – Child with low-stimulation needs (Malak)

- **Persona:** Malak (C2, autism spectrum, sensitive to sound and motion), her father at home, Ahmed (S2).
- **Trigger:** Ahmed knows from sessions that celebration bursts distress Malak.

**Steps**

| # | Route | Action |
| --- | --- | --- |
| 1 | W03 / W06 | Ahmed turns on **low-stimulation** in Malak's profile (no idle animation, no music, soft feedback, plain backgrounds), reinforcement at end of round, separate volume for instructions vs feedback [Suggestion] |
| 2 | – | Setting syncs to the family tablet and the center tablet (profile setting, not a device toggle) |
| 3 | P05 | Father sees the setting as **read-only "set by specialist"** [Suggestion]; no need to find it |
| 4 | C01 | Same start screen every time; a first–then strip shows what comes next [Suggestion] |
| 5 | C05 | Calm instruction; correct answer → quiet tone and a static star; wrong → neutral cue |
| 6 | C06 | Calm end screen; clear end of round; first–then strip shows the next activity or "finished" |

- **Emotions / pain points:** surprise sounds or a reward animation can end the session in distress; layout changes upset her.
- **System events:** `activity_started` records `accessibility settings in use`, so results are read with the setting in mind.
- **Success outcome:** Malak plays a full round calmly on both devices with the same settings.
- **Edge cases:** setting changed while the tablet is offline → device keeps the old setting until sync; P01 shows "new settings will apply when online" [Suggestion]. OS "reduce motion" is on → app follows it as well. Father wants more sound → he can lower, but not raise above, what the specialist set [Suggestion – needs decision with D6].
- **Design implications:** every engine and reward screen needs a calm variant (screenshots required, CLAUDE.md 6); settings stored on the child profile and synced; layout stability is a requirement for child mode.

---

## 9. J8 – Child leaves child mode → parental gate (D11)

- **Persona:** Youssef (C1, 4, cannot read) at home; Rania (P1); variant Dr. Mona (S1) at the center.
- **Trigger:** Youssef taps the Settings rail item or the pause button and "exit"; or Rania wants the phone back.

**Steps**

| # | Route | Action |
| --- | --- | --- |
| 1 | C05 (pause) or C01 rail "Settings" | Child taps; A07 opens |
| 2 | A07 | **Guardian:** parental gate (simple adult task, e.g. press-and-hold or an instruction a 4-year-old cannot follow; design must work for low-literacy adults like P2) [Suggestion]. **Specialist:** PIN |
| 3a | A07 → P01 or P05 | Adult passes → parent area (or S01 for a specialist) |
| 3b | A07 → C01 | Child fails or cancels → back to C01 calmly, no error sound, no lock-out message |
| 4 | – | If exit happened mid-activity: `activity_ended` with `completed: false` (`exited_early`); partial results kept |

- **Emotions / pain points:** Youssef may tap randomly and get frustrated; Rania needs to get out quickly with one hand.
- **Success outcome:** adults pass in seconds; the child cannot reach adult areas, plan or settings.
- **Edge cases:** Android back button and system gestures inside child mode go to C01 or open A07 [Suggestion]. Repeated failed gate attempts → no lock-out, gate simply stays (a lock-out would block the parent) [Suggestion]. Specialist forgets PIN → reset from the dashboard (W11/W08) [Suggestion]. App goes to background and comes back → stays in child mode.
- **Design implications:** one A07 component for every exit; gate pattern tested with low-literacy adults; no adult data or external links visible in child mode (20-prd-review: protected child mode).

---

## 10. J9 – Admin publishes a reviewed activity (content lifecycle)

- **Persona:** Heba (A1, not a clinician) and Dr. Mona (S1, reviewer).
- **Trigger:** a new content batch (e.g. 10 "fruits" items for `ENG.SOUND_PICTURE`) is ready.
- **[Assumption – pending D28]** option A: content is authored as JSON in `content/` (D17: shared config + per-locale text and audio), validated in CI; W10 shows review status and publishes. No builder UI in the MVP.

**Steps**

| # | Who | Route | Action | Status |
| --- | --- | --- | --- | --- |
| 1 | (author, Claude Code/user) | `content/` | JSON + ar/en texts + TTS draft audio (D18) | draft |
| 2 | CI | – | Schema validation, assets present, both locales present | validated |
| 3 | Heba | W10 | Imports the version; sees it in "awaiting review" | in review |
| 4 | Dr. Mona | W10 / W05 preview | Plays the activity in preview (no child data recorded); approves or requests changes with comments | approved / changes requested |
| 5 | (voice) | – | Recorded Egyptian Arabic voice replaces TTS for release (D18) | ready |
| 6 | Heba | W10 | Publishes the approved version; she **cannot approve clinical content alone** [Suggestion] | published |
| 7 | Specialists | W05 → W06 | Activity appears in the library and can be assigned | – |

- **Emotions / pain points:** Heba fears publishing unreviewed or AI-generated content by mistake (brief section 10: AI content needs specialist review).
- **System events:** `content_version_imported`, `review_decision` (reviewer, comment), `content_published` (version), audit log.
- **Success outcome:** only reviewed, voiced content is assignable; versions are traceable in result events (`activityVersion`).
- **Edge cases:** reviewer is the clinical owner – not yet named (D6). A published version has an error → "withdraw" hides it from new assignments; existing assignments flagged for the specialist [Suggestion]. TTS still in place → cannot publish.
- **Design implications:** review status as a first-class column in W05/W10; publish button disabled until approval and final audio; if D28 becomes B, an activity builder route (W12) is added.

---

## 11. J10 – Errors and edge cases (no punishment, no failure)

- **Personas:** Omar (C3), Karim (C5), Hagga Samira (P2).

| Situation | What the user sees | What the system does |
| --- | --- | --- |
| Connection lost during play (Omar) | Nothing; play continues | Events queued locally (encrypted); sent on reconnect or app foreground (D4) |
| First launch with no connection and nothing cached | Child: calm picture "let's play when the phone is online"; parent: plain explanation | No crash, no technical error text [Suggestion] |
| Wrong answer (Karim) | Neutral "try again" cue; same trial stays open; after the configured attempts the engine **models** the answer and moves on | `trial_result` outcome `modelled`; no lost stars, no lives, no buzzer, no red cross (brief section 11) |
| Many wrong answers in a row | Hint ladder steps in (H1 → H4) | Trials recorded as assisted; specialist sees the pattern, child sees no "score" |
| Time limit (only if set) | Gentle move-on | `timed_out`, no failure screen |
| Abandoned activity (child walks away, app closed, battery dies) | Next time: C01 as usual, the activity still in "today", no guilt message | `exited_early`; partial results kept and sent; W07 shows "not completed", never "failed" |
| App killed before sync | – | Queue persists; re-sent later; `eventId` prevents duplicates |
| Device clock wrong | – | Device timestamp + offset kept, server receive time added |
| Assignment removed while offline | Activity disappears after the next sync; already played results still sent | Events keep their `assignmentId` and version |
| Hagga Samira taps the wrong card | Back is always visible; nothing is lost | – |
| Expressive language the app cannot hear | No spoken-answer scoring; adult rates it (center) or parent report (home) | Source `specialist_observation` / `parent_report` |

- **Design implications:** calm, picture-based versions of empty, offline and error states for child mode; "not completed" wording everywhere; sync errors visible only to adults.

---

## 12. Core loop – Mermaid flowchart (J4 + J5)

```mermaid
flowchart TD
    A["W06 Specialist assigns activities: place, frequency, difficulty"] --> B["Plan and content cached on child device, D4"]
    B --> C["P02 Parent starts child mode"]
    C --> D["C03 Today's activities"]
    D --> E["C05 Child plays: instructions, trials, hints"]
    E --> F{"Answer"}
    F -->|correct| G["Calm positive feedback"]
    F -->|wrong| H["Neutral try again, no punishment"]
    H --> E
    G --> I{"More trials"}
    I -->|yes| E
    I -->|no| J["C06 Activity completed"]
    E -->|exit via A07| K["Exited early: partial results kept"]
    J --> L["Result events queued on device, encrypted"]
    K --> L
    L --> M{"Online"}
    M -->|no| N["Keep queue, child keeps playing"]
    N --> M
    M -->|yes| O[("Backend stores events, de-duplicated by eventId")]
    O --> P["W01 Review list: recent home activity, ready for review"]
    P --> Q["W07 Results per skill and goal, home vs center, assisted vs independent"]
    Q --> R["W03 Staff-only suggestions, D19"]
    R --> S{"Specialist decision"}
    S -->|keep| T["No change"]
    S -->|adjust| U["W06 Override difficulty, swap activity, change frequency"]
    S -->|mastery confirmed| V["W04 Close goal or open next level, new plan version"]
    U --> B
    V --> B
    Q -. "release, pending D26" .-> W["P03 Parent sees released progress"]
```

---

## 13. Cross-journey design implications [Suggestion]

1. **One gate component (A07)** for every exit and adult entry; different content for guardian (gate) and specialist (PIN).
2. **Context on every result:** place (home / center), source (game / observation / parent report), assisted vs independent, activity version, sync time.
3. **Sync is an adult concern:** status in plain words in the parent area and dashboard; never shown to the child.
4. **Child settings live on the profile** (low-stimulation, numerals, choices, reinforcement) and follow the child across devices.
5. **Ending is designed:** "done for today", "not completed" (never "failed"), clear end of each round.
6. **Staff-only content is marked** (suggestions, private observations) and filtered by role on the backend, not only hidden in the UI.
7. **Invitation-only onboarding** with consent before any child data.

## 14. Open questions

1. **Onboarding channel:** SMS, email or a code given at the center desk? Does the center want to verify guardians in person? (J1)
2. **Consent refused:** may the center still record center-session results for a child whose guardian declined app consent? (J1, D7)
3. **Parent override of specialist settings:** can a parent lower stimulation or sound below/above what the specialist set? (J7, D6)
4. **Wrong child on the center tablet:** should the specialist be able to move or delete mis-attributed events in W07? (J3)
5. **Gate pattern:** which adult task works for low-literacy guardians and keeps out a 10-year-old (Nour, C4)? Needs testing. (J8)
6. **Second specialist edits:** how are concurrent plan edits handled? (J5)
7. **Withdrawn content:** what happens to active assignments of a withdrawn activity version? (J9)
8. **Pending decisions that change these journeys:** D26 (J5, J6), D27 (free practice in J4), D28 (J9), D24 (rewards in C06/C08), D6 (mastery criteria in J5, reviewer in J9), D7 (consent text in J1).

## 15. Assumptions used

- [Assumption – pending D26] option C (done/not done automatic, progress and notes after release).
- [Assumption – pending D27] option B (assigned activities; free practice only if the specialist enables it) – J4 uses assigned activities only.
- [Assumption – pending D28] option A (JSON in `content/`, review and publish in W10).
- [Assumption – pending D24] option B (no rewards store; rewards unlock at milestones).
- Invitation-only accounts and staff-verified guardians [Suggestion] (20-prd-review A03).
- A08 Notifications is a candidate route; J6 works with or without it.
