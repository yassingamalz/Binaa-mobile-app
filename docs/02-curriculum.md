# 02 – Developmental curriculum structure

- Backlog: BK-011 · Phase 1 · Batch 02
- Label: `needs-specialist-review`
- Status: **Draft, pending specialist review.** Depends on D6 (clinical owner, open). No clinical content in this document is approved.
- Sources: `docs/brief-center.md` (sections 3, 4, 6, 7, 8, 9, 11, 12), `docs/03-skill-taxonomy.md`, `docs/00-vision-scope.md`, `docs/project/DECISIONS.md`, `docs/project/USER_INPUT.md`

Markers (CLAUDE.md, section 10):

- **[Suggestion]**: Claude's own proposal. Not a decision.
- **[Suggestion – pending specialist review]**: a working proposal that the clinical owner (D6) has to check.
- **[Unverified]**: a claim with no source checked.
- **[Assumption – pending Dx]**: work that proceeds on an open decision.

The brief gives the domains, skills, the plan workflow and the activity metadata fields. It defines **no** levels, ages per level, norms, mastery thresholds, prompt levels or prerequisites. Everything of that kind in this document is a [Suggestion] placeholder. Game results are practice data, never a diagnosis or a validated assessment (brief section 9).

---

## 1. Purpose

The skill taxonomy (`03-skill-taxonomy.md`) says **what** can be trained: 9 domains, 64 skills with stable IDs. The curriculum says **in what order and at what level**: it turns each skill into a progression of activities that a specialist can pick from when building a child's individual plan.

It serves the brief's workflow (section 8):

```
Initial assessment → Developmental profile → Strengths and difficulties → Individual goals
→ Activity assignment → Training sessions → Performance measurement → Specialist review
→ Updated intervention plan
```

| Workflow step | What the curriculum provides [Suggestion] |
| --- | --- |
| Developmental profile | The specialist records, per skill ID, the developmental level where the child currently works (a specialist judgement, not an app score). |
| Individual goals | A goal = skill ID (or sub-skill) + target level + mastery criteria set by the specialist. |
| Activity assignment | A ready list of activities tagged with skill, level and difficulty, so the specialist assigns from the library instead of building each activity. |
| Training sessions | Ordered activities within a level (learning path, section 4). |
| Performance measurement | Results stored per skill ID (taxonomy section 1), with independent vs assisted responses (section 6). |
| Specialist review | Per-skill progress against the goal's criteria; the specialist decides to stay, move up, move down or change the goal. |

The curriculum is a **library and a structure**, not a fixed course. Every child follows their own plan.

---

## 2. Structure [Suggestion]

```
Domain                    COG                       (9, from brief section 4)
└── Skill                 COG.MEM                   (64, taxonomy section 3)
    └── Sub-skill         COG.MEM.01 …              (defined by clinical owner)
        └── Developmental level   L1, L2, L3 …      (defined by clinical owner)
            └── Activity          engine + config + content
                └── Difficulty    D1, D2, D3 …      (engine settings within the level)
```

This is the same shape as taxonomy section 5, with the activity layer added. It uses the same field names as the engine catalog (`04-game-engine-catalog.md`, section 2: `developmentalLevel`, `difficulty`, hints).

The curriculum covers all 9 domains of the brief (section 4); skill counts from the taxonomy:

| Domain (brief) | Code | Skills |
| --- | --- | --- |
| A Cognitive skills | `COG` | 8 |
| B Attention and concentration | `ATT` | 7 |
| C Visual perception | `VIS` | 8 |
| D Auditory perception | `AUD` | 6 |
| E Speech and language | `LNG` | 9 |
| F Motor skills | `MOT` | 6 |
| G Social and emotional skills | `SOC` | 7 |
| H Academic readiness | `ACA` | 7 |
| I Daily living skills | `DLS` | 6 |

Some skills are better observed off-screen (motor, turn-taking, regulation, independence; taxonomy 4.3). For those, the curriculum level can include off-screen tasks recorded as specialist or parent observation, not app results [Suggestion].

| Layer | Meaning | Who defines it | Stored on |
| --- | --- | --- | --- |
| Domain | One of the 9 brief domains | Brief | Taxonomy |
| Skill | Stable skill ID, e.g. `VIS.MAS` | Brief + taxonomy | Taxonomy |
| Sub-skill | A narrower teachable part, ID `DOMAIN.SKILL.NN` (reserved, not used yet) | Clinical owner | Taxonomy |
| Developmental level | Ordered stage of the skill, independent of age (section 3) | Clinical owner | Activity metadata (brief section 6: "Developmental level") |
| Activity | One playable exercise: an **engine** (e.g. memory cards) + a **config** (JSON: items, distractors, hints, success criteria …) + **content** (images, audio, text per locale) | Content author; specialist approves | `content/` |
| Difficulty level | Engine settings inside a level: number of items, distractors, time limit, hint availability (brief section 6: "Difficulty level") | Content author; specialist approves and can override | Activity config |

**Developmental level vs difficulty level.** The brief lists them as two separate fields (section 6), and they are kept separate:

- *Developmental level* changes **what** is asked (the kind of task, the concept, the amount of support built into it). Moving up a level is a specialist decision.
- *Difficulty level* changes **how hard the same task is** (more items, more distractors, fewer hints). It can be adjusted more often, by the specialist or later by an automatic recommendation that the specialist can override (brief section 7).

**Developmental level vs chronological age.** The brief suggests an initial age range of 3–12 but says activities are assigned "according to the child's functional and developmental level rather than chronological age alone" (section 3). Therefore [Suggestion]:

- Levels carry **no age labels** in the app, the dashboard or the content files.
- Age is not used to filter which activities a specialist can assign.
- Content style (pictures, voice, themes) should still be acceptable to older children working at an early level, so a 10-year-old is not shown material that feels babyish. This is a content-design rule, not a level rule.

---

## 3. Level model [Suggestion – pending specialist review]

**These levels are placeholders.** They give the data model and the content team a shape to work with. The clinical owner (D6) must define, rename, merge or replace them, per skill or per sub-skill. They are descriptive, not normative: they say nothing about what a child "should" do at any age, and no age, norm, percentile or mastery threshold is attached to them.

Proposed generic description dimensions (two axes the specialist can describe a level with):

- **Support built into the task**: how much the activity itself guides the child (models, cues, errorless choices).
- **Task complexity**: number of elements, abstraction, steps, amount of information to hold.

| Placeholder | Generic description (shape only) |
| --- | --- |
| **L1 – Supported introduction** | Few elements, concrete and familiar items, strong built-in guidance (model shown first, cues available). Goal: the child understands the task format and responds. |
| **L2 – Guided practice** | More elements or variation, cues fade, items still mostly familiar. Goal: correct responses with less help. |
| **L3 – Independent practice** | Standard task without built-in cues, new items of the same kind. Goal: independent, consistent responses. |
| **L4 – Extension and generalisation** | More abstract items, more steps, mixed or new contexts, combination with other skills. Goal: the skill holds in varied conditions. |

Rules [Suggestion]:

1. The number of levels may differ per skill; L1–L4 is only a starting point.
2. A level definition is written per skill (or sub-skill) by the clinical owner, using these dimensions or the center's own.
3. Level labels in the child UI are not shown as numbers or grades (no "you are level 1"). The child sees paths and rewards; levels are for adults.
4. Until the clinical owner defines levels, content can be authored at L1–L2 only, as drafts **[Assumption – pending D6]**.

---

## 4. Learning paths

### 4.1 Within a skill [Suggestion]

A learning path is an ordered list of activities for one skill (or sub-skill), from L1 upwards, with difficulty steps inside each level.

```
VIS.MAS  Matching and sorting  (illustrative)
L1  A1 match identical (engine 4), D1 → D2 → D3
L2  A2 match identical with distractors (engine 4), D1 → D2
    A3 sort into 2 categories by colour (engine 7), D1 → D2
L3  A4 sort into 3 categories (engine 7), D1 → D3
```

- Within a level, the specialist (or later an automatic recommendation) moves through difficulty steps.
- Moving to the next level happens when the goal's mastery criteria are met **and** the specialist confirms (section 5.5).
- Moving back is normal and not shown to the child as failure (no punishment mechanics, brief section 11).
- The same level should have several equivalent activities (different content sets) so the child practises the skill, not memorises one item set.

### 4.2 Prerequisites between skills [Suggestion – pending specialist review]

Examples only, to show how prerequisites could be modelled. None is a clinical claim.

| Skill (level) | Possible prerequisite | Reason for the example |
| --- | --- | --- |
| `ACA.CNT` Counting (L1) | `ACA.NUM` Number recognition (L1)? or the reverse? | The order is itself a clinical question; the model must allow either. |
| `COG.CLS` Classification (L1) | `VIS.MAS` Matching and sorting (L2) | Conceptual grouping may build on perceptual matching (taxonomy 4.1, row 2). |
| `AUD.INS` / `LNG.INS` two-step instructions | Same skill, one-step instructions | Sub-skill order within a skill. |
| `LNG.SEN` Sentence construction (L1) | `LNG.VOC` Vocabulary development (L2) | Words before sentences. |
| `DLS.RTN` Understanding daily routines (L2) | `COG.SEQ` Sequencing (L2) | Ordering routine steps uses sequencing. |
| Any drag-based activity | `MOT.DND` Dragging and dropping (L1) | Interaction access, not a skill order (taxonomy 4.2). |

Model rules [Suggestion]:

- Prerequisites are **advisory**: the dashboard shows a warning, the specialist can assign anyway.
- A prerequisite points to a skill ID + level, never to an age.
- The clinical owner decides whether prerequisites are used at all.

### 4.3 Cross-domain paths [Suggestion]

Many activities train more than one skill (taxonomy section 1: one target skill + optional secondary skills). A cross-domain path is a themed sequence that combines skills from different domains, for example:

- **"My morning"** (illustrative): `DLS.RTN` order the morning routine → `LNG.VOC` name the objects → `ACA.CNT` count the items in the school bag → `SOC.EMR` how does the child in the story feel?
- **"Listen and find"** (illustrative): `AUD.ENV` identify a sound → `AUD.INS` follow a spoken instruction → `ATT.VSR` find the object in a scene.

Results are always stored under each activity's own skill IDs, so a themed path never hides per-skill progress (brief section 8).

---

## 5. Individual plan mechanics [Suggestion]

### 5.1 Plan contents

| Element | Content | Set by |
| --- | --- | --- |
| Goals | One goal per skill ID (or sub-skill), with a target developmental level and a short goal text | Specialist |
| Mastery criteria | Per goal: which data count and the threshold (e.g. accuracy, share of independent responses, consistency over sessions). **No default values are proposed here.** | Specialist (rules: clinical owner) |
| Assigned activities | Activities from the library linked to each goal, with level and starting difficulty | Specialist |
| Place and frequency | Per activity: center, home or both; how often (e.g. times per week, minutes per session) | Specialist |
| Difficulty override | The specialist can fix the difficulty, lock it, or allow automatic recommendations | Specialist |
| Parent guidance | Short instructions for home practice per activity (section 7) | Specialist |
| Review date | When the plan is next reviewed | Specialist |

### 5.2 Difficulty control

- MVP: the specialist sets difficulty manually (00-vision-scope.md, section 9.2).
- Later: the app may **recommend** a difficulty change from recent results. A recommendation is never applied without the specialist's rule allowing it, and the specialist can always override it (brief section 7).
- The specialist can lock an activity's difficulty, e.g. during an assessment-like observation session.

### 5.3 Review cycle

```
Plan set → practice (center + home) → results sync [Assumption – pending D4]
→ per-skill summary in dashboard → specialist review → plan updated (goal kept, level changed,
  activities swapped, goal closed or new goal added)
```

- Review interval is chosen per plan by the specialist; no default interval is proposed.
- Each plan version is kept (history), so progress can be read against the goals that were active at the time.

### 5.4 How results feed back

Per skill ID, the dashboard summarises the brief's section 9 data for the active goal: correct/incorrect, response time, attempts, independent vs assisted responses, hints, completion, difficulty progression, consistency, error patterns.

- Progress is shown **per skill and per goal**, never as one overall score (brief section 8).
- Results carry their context: center or home, and [Suggestion] a source field (`app`, `specialist_observation`, `parent_report`, taxonomy 4.3), so screen data is not mixed with observed real-world behaviour.
- Wording in reports: "practice results", "indicators", never "diagnosis", "score of ability" or norm comparisons.

### 5.5 Mastery

- The app applies the criteria the specialist set for the goal and shows **"criteria met – ready for review"**. It does not move the child up a level on its own.
- The specialist confirms mastery, which closes the goal or opens the next level.
- Which data count, how many sessions, and whether home results count equally with center results are open questions for the clinical owner (section 10).

---

## 6. Prompting, hints and reinforcement [Suggestion – pending specialist review]

The brief asks to record "independent responses", "responses requiring assistance" and "number of hints" (section 9) and lists "Hint system" and "Reinforcement mechanism" as activity metadata (section 6). The market analysis notes that ABA tools record prompt levels and independence (`01-market-analysis.md`, point 3). The structure below is a proposal; the center's own prompting practice takes precedence.

### 6.1 Hint hierarchy inside the app

Hints are offered from least to most support. Each step is an engine setting per activity. H0–H4 match levels 0–4 of the shared hint ladder in `04-game-engine-catalog.md` (section 2.7).

| Step | In-app hint (example) | Response recorded as |
| --- | --- | --- |
| H0 | No hint: the child answers | Independent |
| H1 | Repeat the audio instruction | Assisted – instruction repeated |
| H2 | Visual cue: the correct area or item gently highlighted | Assisted – visual cue |
| H3 | Reduce choices (remove some distractors) | Assisted – choices reduced |
| H4 | Model: the app shows the correct answer, then the child does it | Assisted – modelled |

- The order, the number of steps and whether hints appear automatically (after a wait) or on request are per-activity settings that the specialist approves.
- **Adult help outside the app** (a specialist or parent pointing, guiding the hand) cannot be seen by the app. [Suggestion] In center sessions the specialist can tag a response or round as "adult-assisted" with one tap; at home this is optional for parents and recorded with the `parent_report` source.
- Levels and hints interact: built-in support defines the level (section 3); hints are extra support within the level and are counted in results.

### 6.2 Reinforcement

- Positive, calm feedback after correct responses (sound, short animation, star), adjustable and reducible in low-stimulation mode (brief sections 7, 11, 12).
- Neutral, encouraging feedback after errors, with a chance to try again; no lost points, no negative sounds, no punishment (brief section 11).
- Rewards (stars, badges, avatar items) are personal and tied to effort and completion, never compared with other children (brief section 11).
- [Suggestion] The specialist can set the reinforcement density per child (e.g. after every response vs at the end of a round), since children differ in how much feedback helps or distracts.

---

## 7. Center vs home use [Suggestion]

| Suitable for home (under parental supervision) | Better kept for center sessions |
| --- | --- |
| Activities at a level the child already handles with few hints (practice and consolidation) | New levels and first introduction of a skill |
| Activities with clear audio instructions that need no adult interpretation | Activities where scoring needs adult judgement (e.g. expressive language until speech recognition exists, taxonomy 4.3) |
| Short rounds that fit daily routines | Activities used by the specialist to observe or review progress |
| Content the specialist has approved for home | Skills where real-world practice matters more than the screen (motor, daily living, turn-taking); the app gives the parent an off-screen task instead |

Parent guidance per home activity [Suggestion]:

- What the activity trains, in plain Egyptian Arabic (no clinical jargon).
- How to help: when to wait, when to use the in-app hint, and when not to give the answer.
- How long and how often (from the plan).
- What to do if the child is frustrated: stop, praise effort, try later.
- A reminder that the app complements, not replaces, sessions and physical practice (brief section 4F).
- Results are shared with the specialist; the parent sees progress in plain words, not scores to compare.

Home results reach the specialist after sync **[Assumption – pending D4]**. The child must not reach the parent area or plan settings on a shared device **[Assumption – pending D11]**.

---

## 8. Content requirements per level

| Requirement | Source |
| --- | --- |
| Arabic first (RTL); every activity exists in Arabic | Brief section 12; CLAUDE.md |
| Egyptian Arabic voice instructions for children | Brief section 12 |
| English optional, per activity | Brief section 12 |
| Original illustrations, no text inside images | Brief section 12; CLAUDE.md section 7 |
| Every activity reviewed by a specialist before assignment (also AI-generated content) | Brief section 10 |

Per level, content needs differ [Suggestion]: L1 needs few, very clear, familiar items with modelled instructions (more audio per item); higher levels need more items and more variation (more images). Equivalent content sets per level (section 4.1) multiply the need.

**Volume for a one-person team (D5: "Solo io con Claude Code").** A rough way to estimate content per skill [Suggestion]:

```
content items ≈ levels × activities per level × content sets per activity × items per set
audio clips   ≈ instructions + hint prompts + feedback phrases + (item names, if spoken) × languages
```

Illustrative arithmetic, not a plan: 4 levels × 2 activities × 2 sets × 10 items = 160 images for one skill, before audio and English. Across 64 skills this is far beyond what one person can produce and get reviewed. Consequences [Suggestion]:

1. Build the curriculum **per MVP skill**, not per domain: a few skills fully covered at L1–L3 rather than all skills at L1.
2. **Reuse picture banks** across skills (the same fruit images for matching, sorting, naming, counting), tagged in a shared asset library.
3. Keep audio generic where possible ("find the same one") and record item names once per locale.
4. Arabic first; add English later per activity.
5. Who records Egyptian Arabic audio and who reviews content are open (BK-026, BK-027, D6). Claude Code cannot record voice or replace specialist review.

---

## 9. Worked example (illustrative, fictional)

> **Fictional.** "Child A" is invented. Levels, activities and frequencies are illustrative and not recommendations. Mastery criteria are left as placeholders because they must come from the specialist. Engine numbers refer to brief section 5.

**Profile (entered by the specialist):** Child A, works best with short rounds and audio instructions. Specialist notes: matching is a strength; following two-step instructions and recognising emotions are current difficulties.

| Goal | Skill | Current → target level | Activities (engine) | Place / frequency (fictional) | Mastery criteria |
| --- | --- | --- | --- | --- | --- |
| G1 | `AUD.INS` Following spoken instructions, sub-skill "two-step" (placeholder `AUD.INS.02`) | L1 → L2 | "Put the ball in the box, then…" (14 Follow audio instructions), D1 → D2 | Center weekly with specialist; home 3 short rounds/week | `<set by specialist>` |
| G2 | `SOC.EMR` Emotion recognition | L1 → L2 | Match face to emotion word (12 Recognize facial emotions); story "How does Sara feel?" (20, later) | Center only at first; home after specialist approves | `<set by specialist>` |
| G3 | `COG.CLS` Classification | L2 → L3 | Sort food / clothes / toys (7 Sort objects into categories), D2; odd one out (2), D1 | Home 3 short rounds/week | `<set by specialist>` |

**Settings:** G1 difficulty locked by the specialist for the first period; G3 allows difficulty recommendations, specialist approves each. Hints H1–H3 on; H4 off for G3 (the child already works at L2). Low-stimulation mode on.

**Parent guidance (G3, shortened):** "اللعبة دي بتدرّب [الطفل] على التصنيف. سيبه يحاول لوحده الأول، ولو احتاج مساعدة استخدم زرار المساعدة في اللعبة." (illustrative text; final wording by the specialist).

**Review (fictional outcome):**

- G1: results show mostly assisted responses (H1 repeat instruction). Specialist keeps L1, adds a center activity with real objects off-screen.
- G2: criteria not yet met; specialist adds a second content set with photos instead of drawings.
- G3: dashboard shows "criteria met – ready for review" from home and center results. Specialist confirms, moves G3 to L3, sets a new review date.

---

## 10. Open questions for the clinical owner (D6)

These need an answer before content production at scale. Taxonomy questions 10 and 11 (sub-skills, levels, mastery) are the same topic and are not repeated in full.

1. How many developmental levels per skill, and what is the definition of each? Are the generic L1–L4 descriptions (section 3) a usable starting point?
2. Should levels be defined per skill, per sub-skill, or once generically for all skills?
3. Which mastery criteria apply per goal (which data, thresholds, number of sessions), and are there center-wide defaults?
4. Do home results count toward mastery the same way as center results?
5. Should prerequisites between skills be modelled? If yes, which ones (section 4.2 examples)?
6. Which prompting hierarchy does the center use, and how should it map to in-app hints (section 6.1)? Should specialists tag adult-assisted responses in the app?
7. What reinforcement settings should specialists be able to change per child (section 6.2)?
8. Which activities and levels are suitable for home practice, and who approves home assignment (section 7)?
9. What is the default review interval for a plan, if any?
10. Should the curriculum align with the center's own assessment tools or an external framework (taxonomy question 12)?
11. Which skills should be fully covered first for the MVP (input for BK-023 and BK-026)?
12. Who writes and approves the parent guidance texts, and in which register of Arabic?
13. How should a developmental level be recorded in the child's profile at intake (specialist judgement, center assessment result, or both)?

---

## 11. Summary of what is decided vs proposed

| Item | Status |
| --- | --- |
| 9 domains, 64 skills | From the brief (taxonomy) |
| Levels assigned by developmental/functional level, not age alone | From the brief (section 3) |
| Developmental level and difficulty level as separate fields | From the brief (section 6) |
| Specialist can override difficulty | From the brief (section 7) |
| Per-skill progress, no overall score | From the brief (section 8) |
| Structure, level placeholders, paths, prerequisites, hint hierarchy, plan fields, home rules | [Suggestion], pending D6 |
| Level definitions, mastery criteria, prerequisites, prompt levels | **Open – clinical owner** |
