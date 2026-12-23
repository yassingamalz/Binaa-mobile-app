# Specialist review: how it works

This folder is for the clinical specialist who will approve the content of the app. The person is not named yet (decision D6 is open), so nothing here is approved and all content stays a draft.

| File | What it is |
| --- | --- |
| [specialist-review-list.md](specialist-review-list.md) | Every activity, off-screen task and parent guidance page, with the exact texts and empty fields for the answer. Made by a script, never edited by hand |
| This file | How the review works, and the open clinical questions |

## 1. How the review works

1. **Make a copy of the list** and write in the copy, for example `specialist-review-list-2027-01-15.md`. The original is overwritten each time the script runs.
2. **Look at the activity in the app** (or in the dashboard preview) next to its entry in the list. The list has the words and settings; it cannot show how the game feels.
3. **Choose one answer** for each entry: approve, change or remove. For "change", write what to change in the notes. Fill in the level and the pass criterion where the list says "not set", or write that they should stay empty.
4. **Pictures and their names** have their own table at the start of each picture set, so each one is judged once, not again in every activity.
5. Corrections are then made in the content files and the list is generated again.
6. **The formal approval is given in the dashboard**, on the content review screen, by the signed-in specialist. A tick in the copy is a working note, not an approval (docs/18 §2.3 and Q7).

Some rules that apply to every review (docs/18):

- The reviewer is not the author of the content.
- There are two rounds: first the texts, pictures and settings; then the recorded voices, when they exist.
- The checklist is in docs/18 §4: clinical, language, culture, accessibility, calm presentation, no diagnosis language, rights, and extra checks for AI-made content.
- A changed activity needs a new review.
- The app gives practice, never a diagnosis.

## 2. Order of work

| Step | What | Why first |
| --- | --- | --- |
| 1 | Questions in 4.1 to 4.4 below | The answers fill the empty level and criterion of all 36 activities |
| 2 | Words to avoid (4.7) | The same rule applies to every text |
| 3 | Part 1 of the list, one picture set with its activities in one sitting | This is the review unit of docs/18 §7 |
| 4 | The three gap-engine activities (4.6) | Children do not see them, so they can wait |
| 5 | Parts 2 and 3 of the list: off-screen tasks and parent guidance | Separate texts, for parents |
| 6 | Second round with the recorded voices | The voices do not exist yet |

## 3. What the list does not show

- **Phrases shared by all games**, such as "Well done!", "Try again", "I'm ready" and "Not this one". Children see or hear them, but they are app texts, not content: keys starting with `play` in `packages/l10n/lib/arb/app_ar.arb` and `app_en.arb`. They need the same review.
- **The voice guidance of the app screens** ("turn your phone"), decision D64.
- **Dashboard texts** for specialists and the reports for parents.
- **How a game reacts** (animation, sounds, feedback). See it in the app.

## 4. Open clinical questions

Collected from every "pending D6" mark and every question for the clinical owner in the repository, with duplicates joined. "Now" is the placeholder in use today. A placeholder is not a recommendation.

### 4.1 Who decides

| Question | Now | Where |
| --- | --- | --- |
| Who is the clinical owner? | Nobody named | DECISIONS D6; docs/18 Q1; docs/05 Q7 |
| Can a named deputy approve when the owner is away? | Suggested: yes | docs/18 Q6 |
| Are language and culture separate sign-offs? | Suggested: separate, the same person may do both | docs/18 Q4 |
| Is a fixed weekly review slot possible? | Assumed: yes | docs/18 §7 |
| Who approves the skill list (the clinical part of gate G1), and later changes to it? | Not approved | DECISIONS D47; docs/14 §7.1; docs/03 Q17 |
| Who leads the test sessions with children? | Assumed: the clinical owner with the user | docs/16 Q2 |

### 4.2 Skills

| Question | Now | Where |
| --- | --- | --- |
| Is the list of 9 areas and 64 skills complete? Are play, imitation, joint attention or pre-verbal communication needed? | List from the brief, unchanged | docs/03 Q1, Q16 |
| Keep or join overlapping skills: `LNG.INS` and `AUD.INS`; `COG.CLS` and `VIS.MAS`; `SOC.COM` and the language area; memory in three areas? | All kept separate | docs/03 Q2 to Q5 |
| Is drag and drop (`MOT.DND`) a skill or only a way to answer? | A skill | docs/03 Q6 |
| Are the working definitions acceptable? | Drafts | docs/03 Q14 |
| One skill per activity, or one primary plus secondary skills? Do secondary skills count in reports? | One primary plus secondary skills | docs/03 Q15; docs/04 Q22 |
| Are the Arabic skill names right? "الكلام واللغة" or "التخاطب"? Which names do parents see? | "الكلام واللغة" | docs/03 Q13 and §3.10 |
| Should the skills follow an outside framework or the center's own assessment tools? | No | docs/03 Q12; docs/02 Q10 |
| Which skills should be covered first? | Not decided | docs/02 Q11; docs/14 §5 |

### 4.3 Levels and difficulty

| Question | Now | Where |
| --- | --- | --- |
| How many developmental levels are there, what does each mean, and are they set per skill or once for all? | General drafts L1 to L4 in the document; no level in any activity; the database table is empty | docs/02 §3, Q1, Q2; docs/03 Q10; `20261206090300_content.sql:20` |
| How is a child's level recorded at the start? | Free text for the target level of a goal | docs/02 Q13; `20261219400001_specialist_work.sql:33` |
| What do the difficulty labels mean? | D1, D2, D3 without a definition; 34 activities are D1 and 2 are D2 | `assign_panel.dart:11`; `recommendations.dart:43` |
| When should the dashboard suggest a harder or easier level? | At least 20 answers; harder from 80 % without help; easier below 40 % | `recommendations.dart:23` |
| May the app change the difficulty by itself? | No, it only suggests | docs/04 Q15; `specialist_models.dart:540` |
| Do some skills need others first? | Examples only | docs/02 Q5 and §4.2 |

### 4.4 Pass criteria and goals

| Question | Now | Where |
| --- | --- | --- |
| Which measure and which value does an activity need to be passed? | Measure "accuracy without help"; no value in any activity | docs/04 Q10; docs/03 Q11; docs/02 Q3 |
| Is the format of the goal criteria right? | Accuracy without help, accuracy with hints, or completed sessions; a limit; 1 to 50 sessions in a row; home, center or both. All fields start empty | `specialist_models.dart:51`; `20261219700001_new_results_window.sql:97`; BK-068 |
| Do home, free play and center results count the same? | The specialist chooses home or center for each goal; free play is not counted; the difficulty suggestion joins home and center | docs/02 Q4; docs/08 Q3; docs/11 Q8; `recommendations.dart:127` |
| How often is a plan reviewed? | No default | docs/02 Q9 |
| Which targets show that the pilot helped? | None set | docs/00 §6; docs/16 §6 |
| Which scale is used to rate an observation, and which skills are observed instead of played? | Free text, no scale | docs/03 Q7; `evidence.dart:243`; docs/11:1032 |
| How are speaking, naming and describing scored without speech recognition? | Not scored | docs/03 Q8 |

### 4.5 Help, attempts and rewards

| Question | Now | Where |
| --- | --- | --- |
| Are the four help steps right, for every skill? | 1 hear again, 2 focus, 3 fewer choices, 4 show the answer | docs/02 Q6; docs/04 §2.7, Q11 |
| When does help start by itself, and when is the answer shown? | Help after 2 wrong answers, the answer after 3; not in the maze, tracing and memory games | Entries in the list |
| What counts as "with help"? Should an adult be able to mark it? | Any hint counts as help; no button for adults | docs/04 Q11; docs/02 Q6; docs/05 Q5 |
| How many questions, and how long is a session? | 2 to 8 questions; no session length | docs/04 Q21 |
| Are time limits ever allowed? | None used | docs/04 Q14 |
| What do the stars reward, and how much reward can a specialist set per child? | Stars for finishing; reward setting without values | docs/04 Q13; docs/02 Q7; `child.dart:372` |
| Are the error types useful to specialists? | Drafts per game | docs/04 Q18; `packages/engines/*/README.md` |

### 4.6 Games

| Question | Now | Where |
| --- | --- | --- |
| Are the five first games right? Should emotions replace one? | Memory, odd one out, same picture, sorting, sound and picture | docs/14 §4; docs/04 Q16 |
| Are the rules of each game right (number of cards, wrong answers, how long cards stay open)? | For example 4 pairs, open for 1.2 seconds | `packages/engines/*/README.md` |
| May the three gap games be shown to children: rule change (#26), tap only (#27), cause and effect (#28)? | Hidden from children | DECISIONS D29; `activity_catalog.dart:75`; BK-086 |
| What about turn-taking and expressive language, which have no game? | None | docs/04 Q17; docs/03 Q9 |
| Are the six feelings and the social situations right for the culture? | Happy, sad, angry, scared, surprised, calm; each answer is a picture with a short sentence | docs/04 Q20; `social_choice.dart:42` |
| How are colour tasks handled for children with colour-vision differences? | No special handling | docs/04 Q12 |
| Which source gives the stroke order for tracing Arabic letters? | Letters not built | docs/04 Q19; `packages/engines/path/README.md:15` |

### 4.7 Words

| Question | Now | Where |
| --- | --- | --- |
| Which words must never appear? | In the code: diagnos, disorder, abnormal, delay, failed, score, IQ, تشخيص, اضطراب, غير طبيعي, تأخر, فشل, رسب, درجة الذكاء. docs/18 also has "test / اختبار" and "normal / طبيعي" | `labels.dart:14`; docs/18 §4 F, Q5; docs/08 Q9 |
| Egyptian colloquial or Modern Standard Arabic, for children and for parents? | Mixed (see section 5) | docs/04 Q7; docs/02 Q12 |
| Is the wording of the dashboard suggestions right? | Three kinds: criteria met, much help used, no home activity | `specialist_models.dart:831` |

### 4.8 Home, parents and access

| Question | Now | Where |
| --- | --- | --- |
| Which activities are suitable at home, and who approves that? | Every activity counts as suitable for home by default | docs/02 Q8 |
| Are the 8 off-screen tasks and their times per week right? | 2, 3 or 5 times a week | Part 2 of the list; BK-090 |
| Are the 9 parent guidance pages right? | Drafts | Part 3 of the list; `parent_general_guidance.dart:8` |
| Which child settings may parents change? | Not decided | docs/06 Q3; docs/08 Q4; docs/05 Q6 |
| Are the movement-access settings right? | All off; when scanning is on, 2 seconds per step (0.75 to 10 possible) | `motor_access.dart:11`; `20261221950001_motor_access.sql:7` |

## 5. Things that do not match

Found while making the list. Numbers 1 and 2 were corrected: each of the others needs a decision.

1. **"What do I do?", situation 2** (`ACT-SOCIAL_CHOICE-0001`): corrected 2026-12-22 (UX U08). The picture is a girl, and the question now says صديقتك too.
2. **Two activities have the same name** in both languages: corrected 2026-12-23 (BK-149, C95). `ACT-MEMORY_ANIMAL-0001` is now "Animal memory" / ذاكرة الحيوانات, `ACT-MEMORY_SHAPE-0001` "Shape memory" / ذاكرة الأشكال.
3. **Different Arabic words for the same thing:** حليب and لبن, خبز and عيش, كوب and الكوباية, سيارة and العربية. The planned voice list (`design/explorations/2026-12-21_bk056_words/words.json`) has برتقانة where the picture is named برتقالة.
4. **Different spellings:** ايه and إيه; اخضر, ازرق and أخضر, أزرق.
5. **Two registers:** some instructions are in Modern Standard Arabic (اختر الصورة المطابقة), others in Egyptian colloquial (دور على اللون ده).
6. **No entry has a learning objective or specialist notes**, although docs/04 lists them for every activity.
7. **"Suitable for home" and "made with AI"** are on the docs/18 checklist, but the activity files have no field for them.
8. **`ENG.SOUND_PICTURE` has two activities since 2026-12-22** (`ACT-SOUND_WORD-0001`, `0002`), with draft text-to-speech words (BK-119).
9. **The two lists of words to avoid differ** (4.7).
10. **The same measure has two names:** `accuracy_independent` in the activities and `independent_accuracy` in the goals.

## 6. For the project team

Run from the repository root after any change in `content/`, in the skill names (docs/03) or in the game names (docs/04), and commit the result:

```
python3 tool/content/review_list.py            # write the list
python3 tool/content/review_list.py --check    # only check; fails when the list is out of date
```

The test `tool/content/tests/test_review_list.py` runs the same check with the other content tests. File names above without a folder are unique in the repository; the number after the colon is the line when this page was written.
