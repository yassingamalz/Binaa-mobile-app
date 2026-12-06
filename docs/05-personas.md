# 05 – User personas

- Backlog: BK-014 · Phase 1 · Batch 03
- Product: **Benaa – بناء** (D9), one modular app with the Skill Building module and a parent area (D10); separate Flutter Web dashboard for specialists and admin (D2, D10)
- Sources: `docs/brief-center.md` (sections 1, 2, 3, 7, 12), `docs/00-vision-scope.md`, `docs/02-curriculum.md`, `docs/04-game-engine-catalog.md`, `docs/project/DECISIONS.md` (D4, D8, D10, D11, D16, D18, D19, D20, D22, D23), `docs/project/USER_INPUT.md`
- Status: Draft for user review

Labels (CLAUDE.md, section 10): **[Suggestion]** = Claude's proposal, not a requirement from the brief or a user decision. **[Unverified]** = a claim that could not be confirmed. **[Assumption – pending Dx]** = work that proceeds on an open decision.

> **All personas are fictional.** Names, ages, families, devices and stories are invented for design work. They are not based on real children, parents or staff of Benaa Center, and they contain no real child data (CLAUDE.md, section 2). Any resemblance to a real person is unintended.

---

## 1. Purpose and method

**Purpose.** Give design, requirements and content work a shared picture of who uses Benaa, where, on which device and with what needs, so that decisions (sitemap BK-016, journeys BK-015, requirements BK-017/BK-018, design system) are checked against concrete users instead of an "average child".

**Method: proto-personas, not research personas.** These personas were built **only from the project documents** listed above: the center brief's target audience (section 3), application structure (section 7) and design/accessibility requirements (section 12), plus the user's decisions and input. **No interviews, observations, surveys or analytics with real users were done.** Needs, frustrations and behaviours below are therefore reasoned assumptions, all of them [Suggestion] unless a source is given.

**Rules used**
- Children are described by **needs, interaction abilities and preferences**, not by diagnosis. The target-audience group from brief section 3 is named only to show coverage; it says nothing about what every child in that group can or cannot do.
- No clinical claims, norms or ages per level. Activities are assigned by functional and developmental level, not by age (brief section 3; `02-curriculum.md`, section 2). Ages are given only to describe context (school, device habits).
- Game results are practice data, never a diagnosis (brief section 9; D19).
- Roles come from the account (D22); child mode is opened from an adult account and left only through the parental gate or specialist PIN (D11).
- Receptionist and center manager roles are **out of scope until after the pilot** (D20) and have no persona here.

**Validation [Suggestion].** Before Gate G1, review these personas with the clinical owner (D6) and 2–3 specialists in one short session (about 45 minutes): mark each statement as "true", "partly true" or "wrong", add missing user types, and replace invented details with anonymised patterns the center actually sees. After the pilot (PLAN.md, Phase 5), update the personas from pilot observations and a short parent survey. Until then, treat every persona detail as a hypothesis.

---

## 2. Persona overview

| ID | Name (fictional) | Role | Brief target group covered (section 3) | Main place of use |
| --- | --- | --- | --- | --- |
| C1 | Youssef, 4 | Child | Speech and language difficulties; developmental delay | Center + home |
| C2 | Malak, 6 | Child | Autism spectrum disorder; sensitive to stimulation | Center + home |
| C3 | Omar, 8 | Child | Attention and concentration difficulties | Home (mostly) + center |
| C4 | Nour, 10 | Child | Learning disabilities (school age) | Home + center |
| C5 | Karim, 7 | Child | Intellectual disability; needs high support | Center (mostly) |
| P1 | Rania | Parent | Busy working parent, phone user | Home |
| P2 | Hagga Samira | Guardian (grandmother) | Limited digital literacy, Arabic only | Home |
| S1 | Dr. Mona | Specialist | Speech and language therapy | Center (tablet) + dashboard |
| S2 | Ahmed | Specialist | Cognitive and learning-difficulty specialist | Dashboard (mostly) |
| A1 | Heba | Admin | Center admin and content library manager | Dashboard |

"Typically developing children" (brief section 3) have no own persona [Suggestion]: their needs are a subset of C1–C4 (standard audio instructions, normal stimulation, home play with a parent). Siblings of the personas can be used as examples if needed.

---

## 3. Child personas

Common to all children [Suggestion, based on brief sections 7, 11, 12 and the engine catalog section 2.9]: Arabic RTL with Egyptian Arabic audio instructions (D18); large targets (≥ 64 dp suggested); no time pressure; no punishment, no leaderboards, no streaks or visible time (D23); levels never shown as grades; child mode only through an adult account (D11, D22); Skill Building in landscape (D8).

### C1 – Youssef, 4 · "Listen, see, tap"

| | |
| --- | --- |
| **Context** | Comes to the center twice a week for speech and language sessions (fictional). Lives with both parents and a baby sister. Not yet in school; attends a nursery. Brief group: speech and language difficulties, developmental delay. |
| **Interaction abilities** | Taps reliably on large pictures; dragging is not yet steady; does not read. Understands short spoken instructions better when a picture is shown at the same time. Says few words; points a lot. |
| **Sensory preferences** | Enjoys sounds and short, friendly animations. Gets restless with long instructions. |
| **Where / who supervises** | Center sessions with S1 (Dr. Mona) on a center tablet; at home on the mother's phone (P1) for short rounds. |
| **Goals** (set by adults) | Recognise and understand names of everyday objects; follow one-step spoken instructions; build attention to sound. |
| **Frustrations / risks** | Long or fast audio; text-only instructions; small targets; being asked to speak when the app cannot hear (expressive language is scored by adults, `02-curriculum.md`, section 7). Risk: home rounds become passive screen time without a parent. |
| **Needs from Benaa** | Every instruction spoken in Egyptian Arabic, short and replayable (hint H1); pictures without text; tap-only engines (match identical, sound–picture match); very short rounds; a friendly avatar. |
| **Devices** | Center: shared 10" tablet. Home: mother's mid-range Android phone in landscape. |
| **Key scenarios** | 1) In a session, Dr. Mona opens Youssef's profile, starts "sound–picture match" and taps "adult-assisted" when she helps. 2) At home, the mother opens child mode after work, Youssef plays one 3-minute round, earns a star, the mother returns to the parent area through the gate. |
| **Accessibility needs** | Audio-first; replay button always visible; tap-to-place instead of drag (`tapToPlace`). |
| **Design implications** | Audio replay as a fixed, large control; no reading required anywhere in child mode; phone landscape layout must keep targets large (fewer items per screen rather than smaller items, catalog 2.9). |

### C2 – Malak, 6 · "Calm and predictable"

| | |
| --- | --- |
| **Context** | Attends individual sessions at the center and a mainstream KG class with a shadow teacher (fictional). Brief group: autism spectrum disorder. |
| **Interaction abilities** | Taps and drags accurately; very good at matching and sorting; may repeat a favourite activity many times. Responds better to visual cues than to spoken praise. |
| **Sensory preferences** | Sensitive to loud or sudden sounds, busy backgrounds and flashing effects. Likes the same order every time. |
| **Where / who supervises** | Center with S2 or a speech specialist; home on the family tablet with her father. |
| **Goals** (set by adults) | Recognise emotions in faces; follow routines (daily-routine sequences); widen interests beyond favourite activities. |
| **Frustrations / risks** | Surprise animations, celebration bursts, background music; changes to the home screen layout; an activity that ends abruptly. Risk: the reward animation itself becomes distressing. |
| **Needs from Benaa** | **Low-stimulation mode** set per child by the specialist and kept on every device: no idle animations, no music, soft feedback, plain backgrounds, low-clutter assets (catalog 2.9). Predictable structure: same start screen, a visible "what comes next" (first–then) strip [Suggestion]. Clear end of round. |
| **Devices** | Family 10" Android tablet; center tablet. |
| **Key scenarios** | 1) The specialist turns on low-stimulation mode in the dashboard; at home the setting arrives with the next sync (D4) and the father does not need to find it. 2) Malak finishes a sorting round; feedback is a quiet tone and a static star, then the first–then strip shows the next activity. |
| **Accessibility needs** | Low-stimulation mode; adjustable volume per sound type (instructions vs feedback) [Suggestion]; reduced motion following OS setting. |
| **Design implications** | Low-stimulation must be a profile setting that syncs, not only a device toggle; every engine and reward screen needs a calm variant; consistent layout across sessions; reinforcement density adjustable per child (`02-curriculum.md`, 6.2). |

### C3 – Omar, 8 · "Short, clear, done"

| | |
| --- | --- |
| **Context** | Grade 2 at a private school; parents asked the center for help after school feedback about focus (fictional). Brief group: attention and concentration difficulties. |
| **Interaction abilities** | Fast and accurate with touch; reads simple words; often taps before the instruction ends. |
| **Sensory preferences** | Likes movement and rewards; easily drawn to anything that moves on screen. |
| **Where / who supervises** | Mostly home on the mother's phone (P1), sometimes alone in a room while she cooks; center session every two weeks. |
| **Goals** (set by adults) | Sustained and selective attention; waiting for the full instruction; visual search. |
| **Frustrations / risks** | Long rounds; waiting screens; repeating the same activity. Risk: impulsive taps on decoys counted as "wrong" without context; risk that rewards push for longer play (brief section 11 forbids addictive patterns). |
| **Needs from Benaa** | Short rounds with a clear end; options appear after the audio instruction [Suggestion, engine setting]; varied content sets for the same skill (`02-curriculum.md`, 4.1); rewards for effort and finishing, not for time spent. |
| **Devices** | Mother's phone (landscape); occasionally the father's older phone. |
| **Key scenarios** | 1) Omar opens his "today" list of 3 activities assigned by the specialist, plays them, sees "done for today" and child mode stops offering more. 2) S2 reviews his home results: many fast errors at the start of rounds; she raises the "options after instruction" setting. |
| **Accessibility needs** | Minimal distractions on the play screen; no moving decorations; clear completion state. |
| **Design implications** | A daily plan with an end ("done for today") instead of an endless list; engine option "reveal choices after audio"; response time recorded so specialists can see impulsive patterns (brief section 9); no visible timer (D23). |

### C4 – Nour, 10 · "Not babyish"

| | |
| --- | --- |
| **Context** | Grade 4, reads below class level; goes to the center weekly for learning-difficulty intervention (fictional). Brief group: learning disabilities. |
| **Interaction abilities** | Full touch skills; reads short sentences slowly; good spoken language. Can use the app alone once child mode is opened. |
| **Sensory preferences** | Neutral; dislikes cartoon content she feels is for small children. |
| **Where / who supervises** | Home on the family tablet after homework, the mother checks in now and then; center sessions with S2. |
| **Goals** (set by adults) | Phonological awareness, letter–sound links, number concepts; confidence. |
| **Frustrations / risks** | Content that looks made for 4-year-olds; anything that feels like a school test or a grade; seeing a "level" that tells her she is behind. |
| **Needs from Benaa** | Age-respectful visuals at early skill levels (`02-curriculum.md`, section 2); avatar choices that suit older children; levels hidden from the child (D23, curriculum section 3); optional reading support (audio for every text). Arabic numeral style chosen per child (D16). |
| **Devices** | Family tablet; sometimes the mother's phone. |
| **Key scenarios** | 1) Nour chooses an avatar style and plays an assigned phonological activity at L2 without seeing "L2". 2) The specialist switches her numeral setting to Western digits to match her school books. |
| **Accessibility needs** | Audio support for all text; clear font with good Arabic letter shapes; text scaling respected. |
| **Design implications** | The design system needs a visual tone that works from 3 to 12; reward language framed as a journey, not grades (D23); per-child numeral setting (D16). |

### C5 – Karim, 7 · "One step, lots of support"

| | |
| --- | --- |
| **Context** | Attends the center several times a week for developmental and communication sessions (fictional). Brief group: intellectual disability; needs a high level of support. |
| **Interaction abilities** | Taps with the whole hand; accidental touches are common; cannot drag. Understands simple familiar words with gestures. Needs an adult beside him for every activity. |
| **Sensory preferences** | Enjoys a clear voice and a simple happy sound; long activities tire him. |
| **Where / who supervises** | Mostly center sessions with a specialist; at home only occasionally, with a parent sitting next to him. |
| **Goals** (set by adults) | Choice between two pictures; cause and effect; recognising familiar objects and people's roles in daily routines. |
| **Frustrations / risks** | Too many choices; small or close targets; accidental taps registered as answers; feedback that comes too late to connect with his action. Risk: data that looks like "failure" when the adult helped physically. |
| **Needs from Benaa** | Two large choices per screen (difficulty setting); generous spacing; immediate feedback after each response; hint ladder up to modelling (H4); "adult-assisted" tagging by the specialist; off-screen tasks recorded as observations (`02-curriculum.md`, section 2). |
| **Devices** | Center tablet; at home the family tablet. |
| **Key scenarios** | 1) In a session the specialist sets "2 choices, reinforcement after every response" and tags assisted responses with one tap. 2) The parent at home receives one short off-screen task (e.g. "choose between two real cups") with an "it went well / partly / not yet" note. |
| **Accessibility needs** | Large targets with spacing; tap delay or ignore-repeated-taps setting [Suggestion]; tap only; audio plus visual cue for every instruction. Future: switch access (catalog 2.9, "future"). |
| **Design implications** | Engines must work at 2 items without looking empty; touch handling must tolerate whole-hand and repeated taps [Suggestion]; results must store assistance level so progress reads fairly; parent area supports off-screen tasks. |

---

## 4. Parent and guardian personas

### P1 – Rania, 34 · Working mother, phone first

| | |
| --- | --- |
| **Context** | Mother of Youssef (C1) in the examples; also fits Omar's (C3) family. Works full time as an accountant; commutes; checks her phone in short breaks (fictional). Reads Arabic and some English. |
| **Goals** | Know quickly whether the child is progressing; do the assigned home practice without planning; know what the specialist recommends this week. |
| **Frustrations / risks** | Long reports; unclear tasks; notifications at bad times; feeling judged by low "scores"; the child grabbing the phone and reaching settings. |
| **Needs from Benaa** | Parent area home with one clear "today" card (assigned activities, approximate duration); progress in plain words per skill, not percentages to compare; specialist recommendations in short Egyptian Arabic; quiet-hours for notifications [Suggestion]; parental gate between child mode and parent area (D11). |
| **Devices** | Mid-range Android phone, portrait for the parent area (D8); handed over in landscape for child mode. Mobile data, sometimes weak signal (D4: play offline, sync later). |
| **Key scenarios** | 1) On the bus she opens the parent area, reads the specialist's note "practise naming fruits 3 times this week", and sees two home activities. 2) In the evening she opens child mode for Youssef, leaves him for 5 minutes, comes back, passes the gate and sees "2 of 2 done". |
| **Accessibility needs** | Readable at a glance; one-hand use; supports system text size. |
| **Design implications** | Parent area is summary-first; child mode reachable in one tap, exit only through the gate; offline queue status visible in simple words ("will send to the center when online") [Suggestion]. |

### P2 – Hagga Samira, 61 · Grandmother and guardian, Arabic only

| | |
| --- | --- |
| **Context** | Cares for her grandson Karim (C5) during the week while his parents work (fictional). Speaks Egyptian Arabic; reads slowly; uses WhatsApp voice notes and video calls, little else. |
| **Goals** | Help Karim practise as the center asked; not "break" the phone; feel confident she is doing it right. |
| **Frustrations / risks** | Text-heavy screens, English words, small buttons, passwords; fear of pressing the wrong thing; not knowing when to help and when to wait. |
| **Needs from Benaa** | Arabic only (default); icons with short labels; **audio explanations** of each home activity and of "how to help" (`02-curriculum.md`, section 7) [Suggestion]; very simple parental gate she can pass reliably; a single "start Karim's practice" button. |
| **Devices** | Older, small Android phone (≈ 360 dp wide, `phone_small`), sometimes the parents' tablet. |
| **Key scenarios** | 1) She presses "listen" on the home activity card and hears a recorded explanation in Egyptian Arabic. 2) After the round she taps one of three faces ("went well / partly / not yet") to send a note to the specialist. |
| **Accessibility needs** | Large text and buttons in the parent area too; audio for key instructions; no reliance on reading English or numbers in tables. |
| **Design implications** | The parental gate must keep children out without excluding low-literacy adults (D11; e.g. a hold-to-open or simple adult task rather than reading a written question) [Suggestion]; audio guidance is a content item per home activity (affects BK-026 volume); the parent area must pass on `phone_small`. Consent and account setup are likely done by the parents or at the center, not by her [Suggestion]. |

---

## 5. Specialist personas

### S1 – Dr. Mona, 38 · Speech-language specialist, center tablet with several children

| | |
| --- | --- |
| **Context** | Runs individual 30–45 minute sessions back to back, several children per day (fictional). Uses the center's shared tablet during sessions and a laptop for notes. |
| **Goals** | Start the right activity for the right child in seconds; record how the child responded (independent or assisted) without breaking the session; send a clear home plan to parents. |
| **Frustrations / risks** | Logging in and out between children; the previous child's data showing for the next child; the app scoring expressive language it cannot hear; content that is not reviewed. |
| **Needs from Benaa** | **Specialist PIN with fast child switching** on the center tablet (D11); session view: today's children, their assigned activities, one-tap "adult-assisted" tag (`02-curriculum.md`, 6.1); quick note after the session; ability to override difficulty (brief section 7); only reviewed content can be assigned (brief section 10). |
| **Devices** | Shared center tablet (child mode and specialist mode); dashboard on laptop or tablet (Flutter Web, D2). |
| **Key scenarios** | 1) 10:00 – she unlocks with her PIN, picks Youssef from today's list, starts child mode; 10:40 – she switches to the next child with the PIN, no logout. 2) After sessions she opens the dashboard, sees per-skill results from center and home, and writes a recommendation for the parent area. |
| **Accessibility needs** | Fast, low-click flows; works on tablet in landscape; Arabic and English UI (she writes notes in both). |
| **Design implications** | Specialist mode in the app is a thin session tool, not the full dashboard [Suggestion]; child switch must clear the previous child's state completely; results show context (center vs home, assisted vs independent). |

### S2 – Ahmed, 45 · Cognitive and learning-difficulty specialist, reviews home play

| | |
| --- | --- |
| **Context** | Coordinates plans for a caseload of children who practise mostly at home (fictional). Spends part of each week reviewing results and updating plans. |
| **Goals** | See what each child did at home since the last session (USER_INPUT, 2026-12-06: the center sees and manages statistics and the plan); adjust activities, difficulty and settings remotely; spot children who have stopped practising. |
| **Frustrations / risks** | Results without context (was a parent helping? did the child play at all?); a single overall score; misleading charts; parents reading numbers as a diagnosis. |
| **Needs from Benaa** | Dashboard child profile with per-skill results over time (brief sections 8, 9); assignment and override of activities and settings (low-stimulation, numerals, hints); staff-only suggestions on the profile, including for children without a center assessment (D19); "last synced" and "last played" per child (D4) [Suggestion]; parent-visible summary he can check before it is shown. |
| **Devices** | Desktop browser and tablet (dashboard, landscape). |
| **Key scenarios** | 1) Monday review: he filters children with no home play in 7 days and sends a short reminder through the parent area's recommendations. 2) He sees Omar (C3) improving at L1 with few hints and moves him to the next difficulty step; the change reaches Omar's phone at the next sync. |
| **Accessibility needs** | Data tables and charts readable in RTL and LTR; colour not the only carrier of meaning (high contrast). |
| **Design implications** | Dashboard is skill-centred, not game-centred; every result shows source (center/home), assistance and sync time; clear "not a diagnosis" wording on reports (brief section 9). |

---

## 6. Admin persona

### A1 – Heba, 30 · Center admin and content library manager (MVP)

| | |
| --- | --- |
| **Context** | Handles the center's administration and is the person who sets up the app for the center (fictional). Not a clinician. |
| **Goals** | Create and deactivate accounts (specialists, parents, children) and link them correctly; record parental consent; keep the activity library tidy; publish only content that a specialist has approved. |
| **Frustrations / risks** | Linking a child to the wrong parent; giving a role too much access; families asking for data deletion with no clear process; publishing unreviewed or AI-generated content by mistake. |
| **Needs from Benaa** | Account management with role-based permissions (brief section 7; roles from account, D22); consent record per child (brief section 13); library view with review status per activity; publish only after specialist approval (brief section 10; clinical owner D6) [Suggestion]; simple usage reports. |
| **Devices** | Desktop browser (dashboard). |
| **Key scenarios** | 1) A new family joins: she creates the parent account, the child profile, records consent and assigns the child to Dr. Mona. 2) A content batch arrives: she sees which activities are "approved by specialist" and publishes them to the library. |
| **Accessibility needs** | Standard web accessibility; Arabic and English UI. |
| **Design implications** | Content review status is a first-class field; the admin cannot approve clinical content alone [Suggestion]; audit log for account and consent changes (brief section 13). |

**Deferred roles (D20, after the pilot):** receptionist (appointments, check-in) and center manager (rooms, staff, packages, invoices, multi-center). The ChatGPT PRD in `docs/source/` describes them; they get personas when center operations enter scope. Multi-center and subscription administration (brief section 7) are also later.

---

## 7. Persona × feature matrix

● primary user · ○ occasional or indirect use · – not used. Features are grouped by the parts of the product (D10).

| Feature | C1 | C2 | C3 | C4 | C5 | P1 | P2 | S1 | S2 | A1 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **Child mode (Skill Building)** | | | | | | | | | | |
| Avatar and rewards | ● | ○ | ● | ● | ○ | – | – | – | – | – |
| Today's activities / plan | ● | ● | ● | ● | ● | ○ | ○ | ○ | – | – |
| Audio instructions and replay | ● | ● | ● | ○ | ● | – | – | – | – | – |
| Tap-to-place instead of drag | ● | – | – | – | ● | – | – | – | – | – |
| Low-stimulation mode | ○ | ● | ○ | – | ○ | – | – | – | – | – |
| High-contrast mode | – | – | – | ○ | ○ | – | – | – | – | – |
| Offline play, sync later (D4) | ● | ● | ● | ● | ○ | ○ | ○ | – | – | – |
| **Parent area** | | | | | | | | | | |
| Parental gate (D11) | – | – | – | – | – | ● | ● | – | – | – |
| Home activities and "how to help" guidance | – | – | – | – | – | ● | ● | – | – | – |
| Progress overview in plain words | – | – | – | – | – | ● | ○ | – | – | – |
| Specialist recommendations | – | – | – | – | – | ● | ● | – | – | – |
| Off-screen task feedback | – | – | – | – | – | ○ | ● | – | – | – |
| Notifications | – | – | – | – | – | ● | ○ | – | – | – |
| **Specialist features in the app (center tablet)** | | | | | | | | | | |
| Specialist PIN and fast child switching (D11) | – | – | – | – | – | – | – | ● | ○ | – |
| Session view and "adult-assisted" tag | – | – | – | – | – | – | – | ● | ○ | – |
| **Web dashboard – specialist** | | | | | | | | | | |
| Child profile and per-skill results | – | – | – | – | – | – | – | ● | ● | – |
| Plan, goals and activity assignment | – | – | – | – | – | – | – | ● | ● | – |
| Difficulty and setting overrides | – | – | – | – | – | – | – | ○ | ● | – |
| Staff-only suggestions on profile (D19) | – | – | – | – | – | – | – | ○ | ● | – |
| Recommendations to parents | – | – | – | – | – | – | – | ● | ● | – |
| **Web dashboard – admin** | | | | | | | | | | |
| Accounts, roles, consent | – | – | – | – | – | – | – | – | – | ● |
| Activity library and publishing | – | – | – | – | – | – | – | ○ | ○ | ● |
| Reports (usage) | – | – | – | – | – | – | – | – | ○ | ● |

**Coverage check [Suggestion].** Every MVP preview area of `00-vision-scope.md` (section 8.3) has at least one primary persona. Low-stimulation, tap-to-place and the parental gate each have a persona who depends on them, so they should not be cut from the MVP. Communication with specialists (brief section 7) is a future module (D9, D10); the personas P1 and P2 suggest a one-way "note to specialist" may be enough for the pilot.

---

## 8. Cross-persona design implications [Suggestion]

1. **Audio-first everywhere a child is,** and audio support in the parent area for low-literacy guardians (C1, C5, P2).
2. **Settings live in the child's profile and sync** (low-stimulation, numerals, tap-to-place, reinforcement density), so the specialist sets them once for all devices (C2, C4, S2).
3. **Daily plans have an end.** "Done for today" protects against addictive patterns (C3; brief section 11).
4. **Context on every result:** center or home, independent or assisted, last sync (S1, S2, C5).
5. **One visual tone for 3–12,** with age-respectful options for older children at early levels (C4).
6. **Fast, safe role switching** on shared devices: parental gate that low-literacy adults can pass; specialist PIN with full state reset between children (P2, S1; D11).
7. **Small phones count:** the parent area and child mode must work on `phone_small` (P2, C1).

---

## 9. Open questions for the center

| # | Question | Affects |
| --- | --- | --- |
| Q1 | Do these 5 child personas match the children the center sees most? Which group is missing or over-represented? | All personas, MVP priorities |
| Q2 | Who usually supervises home practice: mothers, fathers, grandparents, siblings, nannies? Is a low-literacy guardian (P2) common? | Parent area, audio guidance, gate design |
| Q3 | Which devices do families use most (phone vs tablet, Android vs iPhone, shared or the child's own)? | Device matrix priority, offline needs |
| Q4 | How many children does one specialist see per day, and is one center tablet shared between specialists? | D11 switching flow, session view |
| Q5 | Do specialists want to tag "adult-assisted" during sessions, or record it afterwards? | Specialist mode, data model |
| Q6 | Which settings should parents be allowed to change (volume, low-stimulation), and which only specialists? | Permissions, parent area |
| Q7 | Who will be the MVP admin, and who gives final clinical approval of content (D6)? Can one person be both admin and reviewer? | A1, review workflow BK-027 |
| Q8 | Is there a child with physical/motor limitations who needs switch access in the pilot? | Accessibility scope (catalog 2.9) |
| Q9 | How should parents send feedback to specialists in the pilot (one-tap note, voice note, nothing)? | Parent area, future communication module |
| Q10 | Are there children who use the app without any parent at home (e.g. C3 alone in a room)? Is that acceptable to the center? | Home supervision guidance, child-mode design |
| Q11 | Can the center hold a 45-minute persona review with the clinical owner and 2–3 specialists before Gate G1? | Validation (section 1) |
