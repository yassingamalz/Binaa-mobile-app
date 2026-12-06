# Skill taxonomy

- Backlog: BK-012 · Phase 1 · Batch 02
- Label: `needs-specialist-review`
- Status: **Draft, pending specialist review.** Gate G1 requires the clinical owner (D6, not yet named) to approve this taxonomy.
- Source: `docs/brief-center.md`, section 4 (developmental domains). Also sections 3, 5, 6, 8 and 9.

Markers used in this document (CLAUDE.md, section 10):

- **[Suggestion]**: Claude's own proposal. Not a decision.
- **[Suggestion – pending specialist review]**: a working definition that the clinical owner has to check.
- **[Unverified]**: a claim with no source checked.

The domains and skill names come from the brief, word for word. The brief has no IDs, Arabic names, definitions, sub-skills or levels. Every one of those in this document is a [Suggestion].

---

## 1. Purpose and how IDs are used

The brief asks for progress to be "measured separately for every skill, rather than relying on a single overall score" (section 8). It also lists "Developmental domain" and "Target skill" as metadata on every activity (section 6). This taxonomy is the fixed list of skills those fields point to.

The skill ID is used in these places [Suggestion]:

| Where | How the skill ID is used |
| --- | --- |
| Activity configuration (brief section 6) | Every activity names one target skill ID. Optional secondary skill IDs, for example a memory game that also trains visual attention. |
| Results (brief section 9) | Every recorded answer (correct or wrong, response time, attempts, hints, help needed) is stored with the activity's skill ID(s). |
| Developmental profile and goals (brief section 8) | Strengths, difficulties and individual goals are written against skill IDs. |
| Progress reports (brief sections 7 and 9) | Charts and reports group results per skill and per domain over time. |
| Learning paths and plans (brief section 7) | A plan is an ordered list of activities, each tied to a skill ID. |
| Content files (`content/`) and translations | The ID stays the same in every language; only the display name changes (ARB files). |

Game results are practice data. They are never presented as a diagnosis or a validated assessment (brief section 9; CLAUDE.md section 10).

---

## 2. ID scheme [Suggestion]

Format: `DOMAIN.SKILL`, for example `COG.MEM`.

| Rule | Detail |
| --- | --- |
| Characters | Upper-case ASCII letters and a dot only. No Arabic or English words that need translation, so the ID is language-neutral. |
| Domain code | 3 letters, one per domain (table below). |
| Skill code | 3 letters, unique within the domain. The same skill code may appear in two domains (for example `COG.MEM`, `VIS.MEM`, `AUD.MEM`); the full ID is always unique. |
| Sub-skills | Reserved extension `DOMAIN.SKILL.NN`, for example `COG.MEM.01` (section 5). Not used until specialists define sub-skills. |
| Stability | An ID never changes when a name, translation or definition changes. |
| No reuse | An ID that is removed or merged is marked `deprecated` (with a pointer to the replacement, if any) and is never given to another skill. Old results keep their original ID. |
| Order | The brief's letters A–I and the order of skills are display order only. They are not part of the ID, so the order can change without breaking data. |
| Owner | The clinical owner (D6) approves new IDs, merges and deprecations. |

Domain codes [Suggestion]:

| Brief letter | Domain (brief) | Domain code | Arabic name [Suggestion] |
| --- | --- | --- | --- |
| A | Cognitive skills | `COG` | المهارات المعرفية |
| B | Attention and concentration | `ATT` | الانتباه والتركيز |
| C | Visual perception | `VIS` | الإدراك البصري |
| D | Auditory perception | `AUD` | الإدراك السمعي |
| E | Speech and language | `LNG` | الكلام واللغة |
| F | Motor skills | `MOT` | المهارات الحركية |
| G | Social and emotional skills | `SOC` | المهارات الاجتماعية والانفعالية |
| H | Academic readiness | `ACA` | الاستعداد الأكاديمي |
| I | Daily living skills | `DLS` | مهارات الحياة اليومية |

---

## 3. Domains and skills

Column notes:

- **English name**: as in the brief (final full stop removed).
- **Arabic name**: [Suggestion] Modern Standard Arabic. A dagger (†) means an Egyptian colloquial or more familiar label might be clearer for parents; see section 3.10.
- **Working definition**: one line, [Suggestion – pending specialist review] for every row.
- **Game types**: numbers and names from brief section 5 that could train the skill [Suggestion]. The final mapping belongs to the game engine catalog (BK-013). "None" means no game type in the brief clearly fits (see section 4.3).

Brief section 5 game types, for reference: 1 Memory matching cards · 2 Find the odd one out · 3 Complete the sequence · 4 Match identical objects · 5 Match related objects · 6 Match sounds with pictures · 7 Sort objects into categories · 8 Find hidden objects · 9 Complete the missing picture · 10 Drag and drop puzzles · 11 Trace paths and shapes · 12 Recognize facial emotions · 13 Arrange daily routines · 14 Follow audio instructions · 15 Remember and repeat sequences · 16 Identify missing objects · 17 Compare sizes and quantities · 18 Build sentences using pictures · 19 Identify appropriate social behavior · 20 Interactive educational stories · 21 Identify objects by their functions · 22 Visual maze activities · 23 Spot the differences · 24 Identify colors and shapes · 25 Interactive counting activities.

### 3.1 A – Cognitive skills (`COG`) – 8 skills

| ID | English name | Arabic name | Working definition [Suggestion – pending specialist review] | Game types |
| --- | --- | --- | --- | --- |
| `COG.MEM` | Memory | الذاكرة | Keeps information in mind and recalls it after a short time. | 1 Memory matching cards; 15 Remember and repeat sequences; 16 Identify missing objects |
| `COG.LOG` | Logical thinking | التفكير المنطقي | Uses rules and patterns to reach a correct conclusion. | 2 Find the odd one out; 3 Complete the sequence; 17 Compare sizes and quantities |
| `COG.PRB` | Problem-solving | حل المشكلات | Finds a way to reach a goal when the way is not given. | 10 Drag and drop puzzles; 22 Visual maze activities |
| `COG.CLS` | Classification | التصنيف | Groups items by a shared feature or category (for example animals, food). | 7 Sort objects into categories; 2 Find the odd one out |
| `COG.SEQ` | Sequencing | ترتيب التسلسل | Puts events, steps or items in the correct order. | 3 Complete the sequence; 13 Arrange daily routines |
| `COG.CAE` | Cause and effect | السبب والنتيجة | Understands that an action or event leads to a result. | None clearly; possibly 20 Interactive educational stories |
| `COG.PLN` | Planning | التخطيط | Thinks of the steps before acting to reach a goal. | 22 Visual maze activities; 10 Drag and drop puzzles |
| `COG.REL` | Understanding relationships | فهم العلاقات | Sees how two items are linked (use, belonging, part and whole). | 5 Match related objects; 21 Identify objects by their functions |

### 3.2 B – Attention and concentration (`ATT`) – 7 skills

| ID | English name | Arabic name | Working definition [Suggestion – pending specialist review] | Game types |
| --- | --- | --- | --- | --- |
| `ATT.VIS` | Visual attention | الانتباه البصري | Directs and keeps attention on what is seen. | 8 Find hidden objects; 23 Spot the differences |
| `ATT.AUD` | Auditory attention | الانتباه السمعي | Directs and keeps attention on what is heard. | 14 Follow audio instructions; 6 Match sounds with pictures |
| `ATT.SEL` | Selective attention | الانتباه الانتقائي | Focuses on the target and ignores distractors. | 8 Find hidden objects; 2 Find the odd one out |
| `ATT.SUS` | Sustained attention | الانتباه المستمر | Keeps attention on one task for a period of time. | None specifically; any engine with longer rounds |
| `ATT.SHF` | Attention shifting | تحويل الانتباه | Moves attention from one task or rule to another. | None clearly; possibly 7 Sort objects into categories with a rule change |
| `ATT.INH` | Response inhibition | كفّ الاستجابة † | Holds back an automatic or wrong response. | None clearly |
| `ATT.VSR` | Visual search | البحث البصري | Scans a scene to find a target. | 8 Find hidden objects; 23 Spot the differences |

### 3.3 C – Visual perception (`VIS`) – 8 skills

| ID | English name | Arabic name | Working definition [Suggestion – pending specialist review] | Game types |
| --- | --- | --- | --- | --- |
| `VIS.DSC` | Visual discrimination | التمييز البصري | Sees similarities and differences between images. | 23 Spot the differences; 2 Find the odd one out; 4 Match identical objects |
| `VIS.SHP` | Shape recognition | التعرّف على الأشكال | Recognises and names or selects basic shapes. | 24 Identify colors and shapes |
| `VIS.COL` | Color recognition | التعرّف على الألوان | Recognises and names or selects colours. | 24 Identify colors and shapes |
| `VIS.MEM` | Visual memory | الذاكرة البصرية | Remembers what was seen. | 1 Memory matching cards; 16 Identify missing objects |
| `VIS.FGR` | Figure-ground perception | إدراك الشكل والخلفية | Picks out a figure from a busy background. | 8 Find hidden objects |
| `VIS.SPA` | Spatial relationships | العلاقات المكانية | Understands position and direction (above, under, next to, left, right). | 10 Drag and drop puzzles; 22 Visual maze activities |
| `VIS.CLO` | Visual closure | الإغلاق البصري | Recognises an image when part of it is missing. | 9 Complete the missing picture |
| `VIS.MAS` | Matching and sorting | المطابقة والفرز | Matches same items and sorts items by visible features. | 4 Match identical objects; 7 Sort objects into categories |

### 3.4 D – Auditory perception (`AUD`) – 6 skills

| ID | English name | Arabic name | Working definition [Suggestion – pending specialist review] | Game types |
| --- | --- | --- | --- | --- |
| `AUD.REC` | Sound recognition | التعرّف على الأصوات | Recognises a sound and links it to its source. | 6 Match sounds with pictures |
| `AUD.DSC` | Auditory discrimination | التمييز السمعي | Hears whether two sounds are the same or different. | 6 Match sounds with pictures (with similar sounds) |
| `AUD.MEM` | Auditory memory | الذاكرة السمعية | Remembers what was heard. | 15 Remember and repeat sequences; 14 Follow audio instructions |
| `AUD.SEQ` | Sound sequencing | ترتيب الأصوات | Remembers and reproduces the order of sounds. | 15 Remember and repeat sequences |
| `AUD.INS` | Following spoken instructions | اتباع التعليمات المنطوقة | Carries out an instruction that is heard, without visual cues. | 14 Follow audio instructions |
| `AUD.ENV` | Identifying environmental sounds | التعرّف على أصوات البيئة | Identifies everyday sounds (animals, vehicles, household). | 6 Match sounds with pictures |

### 3.5 E – Speech and language (`LNG`) – 9 skills

| ID | English name | Arabic name | Working definition [Suggestion – pending specialist review] | Game types |
| --- | --- | --- | --- | --- |
| `LNG.REC` | Receptive language | اللغة الاستقبالية | Understands words and sentences. | 6 Match sounds with pictures; 14 Follow audio instructions; 20 Interactive educational stories |
| `LNG.EXP` | Expressive language | اللغة التعبيرية | Uses words and sentences to express meaning. | 18 Build sentences using pictures (non-spoken only; see 4.3) |
| `LNG.VOC` | Vocabulary development | تنمية الحصيلة اللغوية † | Learns and understands new words. | 6 Match sounds with pictures; 21 Identify objects by their functions; 24 Identify colors and shapes |
| `LNG.NAM` | Naming objects | تسمية الأشياء | Gives the name of a pictured or real object. | 6 Match sounds with pictures (as picture choice only; see 4.3) |
| `LNG.SEN` | Sentence construction | بناء الجملة | Puts words together into a correct sentence. | 18 Build sentences using pictures |
| `LNG.QST` | Understanding questions | فهم الأسئلة | Understands question words (who, what, where…) and answers to the point. | 20 Interactive educational stories |
| `LNG.INS` | Following instructions | اتباع التعليمات | Carries out instructions of growing length or complexity. | 14 Follow audio instructions |
| `LNG.STO` | Story comprehension | فهم القصة | Understands the events, characters and order of a story. | 20 Interactive educational stories; 13 Arrange daily routines (story order) |
| `LNG.DES` | Describing pictures | وصف الصور | Tells what is happening in a picture. | 18 Build sentences using pictures (non-spoken only; see 4.3) |

### 3.6 F – Motor skills (`MOT`) – 6 skills

The brief: "Digital activities should complement rather than replace physical motor training."

| ID | English name | Arabic name | Working definition [Suggestion – pending specialist review] | Game types |
| --- | --- | --- | --- | --- |
| `MOT.FIN` | Fine motor skills | المهارات الحركية الدقيقة | Controls small hand and finger movements. | 11 Trace paths and shapes; 10 Drag and drop puzzles |
| `MOT.HEC` | Hand-eye coordination | التآزر البصري الحركي † | Guides hand movement with what is seen. | 11 Trace paths and shapes; 22 Visual maze activities |
| `MOT.FNG` | Finger control | التحكم في الأصابع | Moves one finger with control (point, tap, slide). | 11 Trace paths and shapes |
| `MOT.TRC` | Tracing | تتبّع الخطوط والأشكال | Follows a line or shape outline with the finger. | 11 Trace paths and shapes |
| `MOT.DND` | Dragging and dropping | السحب والإفلات | Holds an item on the screen, moves it and lets go on a target. | 10 Drag and drop puzzles; 7 Sort objects into categories; 13 Arrange daily routines |
| `MOT.PLN` | Motor planning | التخطيط الحركي | Plans and carries out a sequence of movements. | 22 Visual maze activities; 11 Trace paths and shapes |

### 3.7 G – Social and emotional skills (`SOC`) – 7 skills

| ID | English name | Arabic name | Working definition [Suggestion – pending specialist review] | Game types |
| --- | --- | --- | --- | --- |
| `SOC.EMR` | Emotion recognition | التعرّف على المشاعر | Recognises feelings from faces and situations. | 12 Recognize facial emotions |
| `SOC.SIT` | Understanding social situations | فهم المواقف الاجتماعية | Understands what is happening between people in a situation. | 19 Identify appropriate social behavior; 20 Interactive educational stories |
| `SOC.RSP` | Appropriate social responses | الاستجابات الاجتماعية المناسبة | Chooses a fitting response in a social situation. | 19 Identify appropriate social behavior |
| `SOC.TRN` | Turn-taking | تبادل الأدوار † | Waits for and takes a turn with another person. | None clearly (see 4.3) |
| `SOC.COM` | Communication | التواصل | Shares needs, ideas and feelings with others (verbal or non-verbal). | 19 Identify appropriate social behavior; 20 Interactive educational stories |
| `SOC.REG` | Emotional regulation | تنظيم الانفعالات † | Manages own feelings and calms down. | None for the skill itself; 20 and 19 can teach coping knowledge only (see 4.3) |
| `SOC.DLY` | Daily life scenarios | مواقف الحياة اليومية | Knows what to do in common everyday social situations. | 19 Identify appropriate social behavior; 20 Interactive educational stories; 13 Arrange daily routines |

### 3.8 H – Academic readiness (`ACA`) – 7 skills

| ID | English name | Arabic name | Working definition [Suggestion – pending specialist review] | Game types |
| --- | --- | --- | --- | --- |
| `ACA.NUM` | Number recognition | التعرّف على الأرقام | Recognises written numerals and links them to their names. | 25 Interactive counting activities; 4 Match identical objects (with numerals) |
| `ACA.CNT` | Counting | العدّ | Counts items one by one and gives the total. | 25 Interactive counting activities |
| `ACA.MTH` | Basic mathematical concepts | المفاهيم الرياضية الأساسية | Understands more/less, big/small, same and order. | 17 Compare sizes and quantities; 25 Interactive counting activities |
| `ACA.LET` | Letter recognition | التعرّف على الحروف | Recognises letters and links them to their names or sounds. | None dedicated; 4 Match identical objects and 6 Match sounds with pictures with letter content |
| `ACA.PHO` | Phonological awareness | الوعي الصوتي | Hears and works with the sounds inside words (syllables, first sound, rhyme). | 6 Match sounds with pictures; 15 Remember and repeat sequences |
| `ACA.RDR` | Reading readiness | الاستعداد للقراءة | Has the early skills needed before learning to read. | 20 Interactive educational stories; 4 Match identical objects (letters, words) |
| `ACA.WRR` | Writing readiness | الاستعداد للكتابة | Has the early skills needed before learning to write. | 11 Trace paths and shapes |

### 3.9 I – Daily living skills (`DLS`) – 6 skills

| ID | English name | Arabic name | Working definition [Suggestion – pending specialist review] | Game types |
| --- | --- | --- | --- | --- |
| `DLS.HYG` | Personal hygiene | النظافة الشخصية | Knows the steps of hygiene routines (washing hands, brushing teeth). | 13 Arrange daily routines; 19 Identify appropriate social behavior |
| `DLS.DRS` | Dressing | ارتداء الملابس † | Knows which clothes to wear and in which order. | 13 Arrange daily routines; 7 Sort objects into categories (for example weather clothes) |
| `DLS.ORG` | Organizing belongings | تنظيم الأغراض الشخصية | Puts own things in their right place. | 7 Sort objects into categories |
| `DLS.RTN` | Understanding daily routines | فهم الروتين اليومي | Knows the order of daily activities (morning, school, bedtime). | 13 Arrange daily routines |
| `DLS.SAF` | Safety awareness | الوعي بالسلامة | Recognises danger and knows the safe action. | 19 Identify appropriate social behavior; 21 Identify objects by their functions |
| `DLS.IND` | Independence | الاستقلالية † | Does daily tasks with less adult help. | None for the skill itself (see 4.3) |

### 3.10 Arabic labels: notes [Suggestion]

- All Arabic names are MSA proposals. A native-speaking specialist at the center should check each term, because clinical Arabic terms vary between countries and schools of training [Unverified].
- Parent-facing screens may need simpler or Egyptian colloquial labels, while the specialist dashboard keeps the MSA term. Candidates marked † above:

| ID | MSA (specialist) | Possible parent label [Suggestion] |
| --- | --- | --- |
| `ATT.INH` | كفّ الاستجابة | التحكم في التصرف السريع |
| `LNG.VOC` | تنمية الحصيلة اللغوية | الكلمات الجديدة |
| `MOT.HEC` | التآزر البصري الحركي | التوافق بين العين واليد |
| `SOC.TRN` | تبادل الأدوار | استنّى دورك / الدور |
| `SOC.REG` | تنظيم الانفعالات | التحكم في المشاعر / الهدوء |
| `DLS.DRS` | ارتداء الملابس | اللبس |
| `DLS.IND` | الاستقلالية | الاعتماد على النفس |

- The domain name "الكلام واللغة" is a literal translation. Centers in Egypt may use the word "التخاطب" for this field [Unverified]; the clinical owner should choose.
- Arabic names go into the ARB files (`packages/l10n`); the ID never changes with the label.

---

## 4. Challenges [Suggestion]

These are issues found while mapping the brief. Each has options, not a decision. The clinical owner chooses.

### 4.1 Overlaps and possible duplicates

| # | Overlap | Skills | Options |
| --- | --- | --- | --- |
| 1 | Instructions appear twice | `LNG.INS` Following instructions; `AUD.INS` Following spoken instructions | A) Keep both: `AUD.INS` = auditory processing of what is heard (no visual cue); `LNG.INS` = understanding the language of the instruction (any channel, length and complexity). B) Merge into one ID and deprecate the other. C) Keep both, but always record a result under both IDs. |
| 2 | Grouping by category vs by visible feature | `COG.CLS` Classification; `VIS.MAS` Matching and sorting | A) Split by basis: `COG.CLS` = conceptual category (animals, food); `VIS.MAS` = perceptual match or sort (same colour, shape, picture). B) Merge. C) Make `VIS.MAS` a sub-skill level below `COG.CLS`. |
| 3 | Communication in two places | `SOC.COM` Communication; domain E Speech and language | A) `SOC.COM` = social use of communication (starting, responding, asking for help, non-verbal), while domain E = language form and understanding. B) Move `SOC.COM` into domain E. C) Remove `SOC.COM` and rely on domain E. |
| 4 | Memory in three places | `COG.MEM`; `VIS.MEM`; `AUD.MEM` | A) Keep `VIS.MEM` and `AUD.MEM` as the measured skills and use `COG.MEM` only as a roll-up in reports. B) Keep all three as separate targets. C) Make `VIS.MEM` and `AUD.MEM` sub-skills of `COG.MEM`. |
| 5 | Visual attention vs visual search vs figure-ground | `ATT.VIS`; `ATT.VSR`; `VIS.FGR` (and `ATT.SEL`) | The same game (8 Find hidden objects) trains all of them. A) Primary skill per activity, others as secondary. B) Merge `ATT.VIS` into `ATT.SEL`/`ATT.VSR`. |
| 6 | Planning vs motor planning | `COG.PLN`; `MOT.PLN` | A) `COG.PLN` = thinking about steps; `MOT.PLN` = carrying out movement sequences. A maze can record either, set per activity. |
| 7 | Daily scenarios vs daily routines | `SOC.DLY`; `DLS.RTN`; `DLS.HYG` | A) `SOC.DLY` covers social situations only; routines and self-care stay in domain I. |
| 8 | Readiness skills vs their parts | `ACA.RDR` with `ACA.LET`, `ACA.PHO`; `ACA.WRR` with `MOT.TRC`, `MOT.FIN` | A) Treat readiness as a roll-up of other skills in reports, not a target of its own. B) Keep as a target with its own content. |
| 9 | Receptive language vs understanding questions, story comprehension | `LNG.REC`; `LNG.QST`; `LNG.STO` | A) `LNG.REC` as a domain-level roll-up; the specific skills as targets. |

### 4.2 Interaction modes listed as skills

- **`MOT.DND` Dragging and dropping** is how a child uses the screen, not a developmental skill. Many engines need it (7, 10, 13, 18).
  - Options: A) Keep it as a skill for children who are learning to use a touch screen (prerequisite skill). B) Move it out of the taxonomy into an accessibility or interaction setting per child (for example "tap to select" instead of drag). C) Both: keep the ID, but do not record it automatically for every drag game.
- The same question applies, more weakly, to **`MOT.TRC` Tracing**, which is both a game type (11) and a skill.

### 4.3 Skills that digital activities measure poorly

A game result for these skills may say little about the child's real ability. The brief already says motor activities should complement physical training (section 4F) and that game performance is not a validated assessment (section 9).

| Skill(s) | Why the app measures it poorly | Options |
| --- | --- | --- |
| `SOC.TRN` Turn-taking | Needs another person. A solo tablet game cannot show it. | A) Specialist-observed only: the dashboard records a specialist rating (brief section 7, "Clinical observations"). B) A two-player turn mode on one device, played with an adult. C) Knowledge only ("who goes next?"), labelled as such. |
| `SOC.REG` Emotional regulation | The app can test knowledge of calming strategies, not regulation in real life. | A) Specialist or parent observation only. B) Knowledge activities, tagged as a separate sub-skill (for example "knows coping strategies"). |
| `SOC.COM` Communication | Real communication happens with people. | Same as above: observation, plus knowledge activities. |
| `MOT.FIN`, `MOT.HEC`, `MOT.FNG`, `MOT.PLN` | Finger on glass is different from pencil, scissors or buttons. | A) Record game data as "screen motor practice" only. B) Add specialist observation for real-world motor skills. |
| `LNG.EXP`, `LNG.NAM`, `LNG.DES` | Need a spoken answer. Without Arabic speech recognition (brief section 10, future AI) the app only sees a picture choice, which is receptive. | A) Picture choice now, clearly labelled receptive; spoken answer judged by the specialist or parent ("said it / did not say it"). B) Wait for speech recognition (future). |
| `DLS.IND` Independence, `DLS.DRS`, `DLS.HYG` | The app sees knowledge of steps, not doing them. | A) App = knowledge of steps; real performance = parent or specialist report. |
| `ATT.SUS` Sustained attention | Short, motivating rounds (brief section 11) work against measuring long attention. | A) Derive from performance over a session (consistency, brief section 9), labelled as an indicator only. |
| `ATT.SHF`, `ATT.INH`, `COG.CAE` | No game type in brief section 5 clearly targets them. | A) Add new engine types in BK-013 (for example a rule-switch sort or a "tap only on…" game) [Suggestion]. B) Train them as secondary skills only. C) Leave out of the MVP. |

[Suggestion] A general option: every result carries a **source** field (`game`, `specialist_observation`, `parent_report` – aligned with the engine catalog 2.5 on 2026-12-06) so reports never mix screen data with observed real-world performance.

### 4.4 Other gaps noticed

- The brief lists no skills for **play, imitation, joint attention or pre-verbal communication**, which may matter for younger children and children with autism (brief section 3). This is not a claim that they are missing clinically; it is a question for the clinical owner. Nothing has been added.
- **Arabic-specific literacy** points (for example letter shapes by position, short vowels) are not in the brief. Whether they belong under `ACA.LET` / `ACA.RDR` sub-skills is an open question.

---

## 5. Skill levels and sub-skills [Suggestion]

The brief asks for "Developmental level" and "Difficulty level" on every activity (section 6), activities assigned by functional level rather than age (section 3), and "Skill mastery indicators" (section 9). It does not define any of them.

Proposed structure (shape only, no clinical content):

```
Domain (COG)
└── Skill (COG.MEM)
    └── Sub-skill (COG.MEM.01, COG.MEM.02 …)      ← defined by specialists
        └── Developmental level (L1, L2, L3 …)    ← defined by specialists
            └── Activities, each with a difficulty level (engine settings)
```

| Layer | What it is | Who defines it |
| --- | --- | --- |
| Sub-skill | A narrower, teachable part of a skill. Example of the shape only: under `AUD.INS`, "one-step instruction" and "two-step instruction". | Clinical owner |
| Developmental level | An ordered stage of the skill, independent of age. Labels such as L1–L5 are placeholders. | Clinical owner |
| Difficulty level | Engine settings within a level: number of items, distractors, time limit, hints (brief section 6). | Content author, approved by the specialist |
| Mastery criteria | When a child counts as having mastered a level (for example accuracy, independence, consistency over sessions). | **Clinical owner – open point** |

Rules for this document:

- No ages, clinical norms, percentiles or mastery thresholds are given here. They must come from the specialists.
- Developmental level and difficulty level are kept separate, because the brief lists them as two fields.
- Automatic difficulty changes stay recommendations; the specialist can override them (brief section 7).
- Data fields from brief section 9 (correct/incorrect, response time, attempts, independent vs assisted responses, hints, consistency, error patterns) are the inputs that specialists can use when they set mastery criteria.

### External frameworks

No external clinical framework or standard is referenced in this draft. Whether the taxonomy should be aligned with one is an open question for the clinical owner (question 12). If one is chosen, its source URL will be added here.

---

## 6. Open questions for the clinical owner (D6)

Gate G1 requires specialist approval of this taxonomy. D6 (clinical owner) is still open, so these questions have no one to answer them yet.

1. Is the list of 9 domains and 64 skills from the brief complete for the center's work, or should skills be added, merged or removed?
2. `LNG.INS` vs `AUD.INS`: keep both, merge, or record under both (4.1, row 1)?
3. `COG.CLS` vs `VIS.MAS`: keep split by conceptual vs perceptual basis, merge, or nest (4.1, row 2)?
4. `SOC.COM` vs domain E: where does communication belong (4.1, row 3)?
5. Memory in three domains: which IDs are measured targets and which are report roll-ups (4.1, row 4)?
6. Should `MOT.DND` Dragging and dropping stay a skill, or become an interaction setting (4.2)?
7. For turn-taking, emotional regulation, communication, motor skills and independence: is specialist or parent observation recorded in the app, and should it be kept apart from game data (4.3)?
8. Until Arabic speech recognition exists, how should expressive language, naming and describing be scored (4.3)?
9. Should new game types be added for attention shifting, response inhibition and cause and effect, or are they secondary only (4.3)?
10. What are the sub-skills and developmental levels for each skill (section 5)?
11. What are the mastery criteria per level, and which data from brief section 9 count?
12. Should the taxonomy align with an external framework or the center's own assessment tools? If yes, which one?
13. Are the Arabic names (MSA) correct, and which Egyptian colloquial labels should parents see (3.10)? Is the domain called "الكلام واللغة" or "التخاطب"?
14. Are the working definitions in section 3 acceptable as a basis?
15. Should activities have one target skill only, or one primary plus secondary skills?
16. Are play, imitation, joint attention or pre-verbal communication needed for the younger or autistic children in the target group (4.4)?
17. Who approves new IDs, merges and deprecations after G1, and how often is the taxonomy reviewed?

---

## 7. Summary

| Letter | Domain | Code | Skills |
| --- | --- | --- | --- |
| A | Cognitive skills | `COG` | 8 |
| B | Attention and concentration | `ATT` | 7 |
| C | Visual perception | `VIS` | 8 |
| D | Auditory perception | `AUD` | 6 |
| E | Speech and language | `LNG` | 9 |
| F | Motor skills | `MOT` | 6 |
| G | Social and emotional skills | `SOC` | 7 |
| H | Academic readiness | `ACA` | 7 |
| I | Daily living skills | `DLS` | 6 |
| | **Total** | | **64** |

All 64 skills are taken from brief section 4. None are added, removed or merged in this draft; possible merges are listed in section 4 as options only.
