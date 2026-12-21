# engines/choice – family F1 Choice

Catalog: docs/04-game-engine-catalog.md §4.2 #2, #9, #12, #17, #19, #21, #24, #25, §5.1 and the gap engines #27, #28 (§6.2). One tap on one of several answer cards.

| Preset | Engine ID | Parameters (`engineParams`) | Error codes |
| --- | --- | --- | --- |
| Find the odd one out (BK-055) | `ENG.ODD_ONE_OUT` | `itemsPerTrial` (3–6), `basis` (the content tag in which the odd item differs, e.g. `shape`, `color`, `category`) | `chose_member` |
| Recognize facial emotions (BK-083) | `ENG.EMOTION_FACES` | `taskMode` (only `word_to_face` for now; other catalog modes are refused), `optionsCount` (2–4), `emotionSet` (list of distinct emotion tags, at least `optionsCount`) | `confused_with` |
| Find the missing part (BK-084) | `ENG.MISSING_PART` | `optionsCount` (2–4 pieces), `answerMode` (optional, only `tap`) | `content_lure` (+ item of the piece) |
| Compare quantities / sizes (BK-084) | `ENG.COMPARE` | `mode` (optional, only `select_one`), `dimension` (`size` \| `quantity`), `question` (`bigger`/`smaller` or `more`/`less`), `itemsCount` (2–4), `maxCount` (2–10, quantity only, default 5) | `reversed`, `not_extreme` |
| Social situation choice (BK-084) | `ENG.SOCIAL_CHOICE` | `scenarios`: list of `{picture, prompt, options: [{text, fitting, tag}]}` (2–4 responses, at least one fitting and one not) | `chose_option` (+ the response's `tag`) |
| Object function (BK-084) | `ENG.OBJECT_FUNCTION` | `questionMode` (optional, only `function_to_object`), `optionsCount` (2–4), `functions` (tag values, at least `optionsCount`) | `related_lure`, `unrelated` (+ item) |
| Colours and shapes (BK-084) | `ENG.COLORS_SHAPES` | `taskMode` (`find_colour` \| `find_shape`; `both`, `match` refused), `optionsCount` (2–4), `colours` or `shapes` (values asked) | `colour_confusion`, `shape_confusion` (+ value chosen) |
| Counting (BK-084) | `ENG.COUNTING` | `answerMode` (optional, only `tap_numeral`), `layout` (`line` \| `scattered`), `minCount`, `maxCount` (1–10), `optionsCount` (2–4) | `off_by_one`, `numeral_confusion` (+ numeral chosen) |
| **Draft** – tap only (gap #27, BK-086) | `ENG.TAP_ONLY` | `goTag`, `goValue` (the targets), `goPercent` (30–80 % of trials are targets) | `tapped_no_go`, `skipped_go` |
| **Draft** – cause and effect (gap #28, BK-086) | `ENG.CAUSE_EFFECT` | `optionsCount` (2–4), `pairs`: list of `{cause, effect, prompt?}` (item IDs, prompt a text key) | `wrong_effect` |

## ENG.ODD_ONE_OUT

Trials are planned from the content set: the same item repeated `itemsPerTrial − 1` times plus one item whose `basis` tag differs. When possible the odd item shares every other tag with the others, so only the basis differs. Card order is random. Hint levels (§2.7): 1 replay (player), 2 fade one card that belongs, 3 remove it and fade another, 4 show the answer.

## ENG.EMOTION_FACES

Primary skill `SOC.EMR`. Example:

```json
"engineParams": {
  "taskMode": "word_to_face",
  "optionsCount": 3,
  "emotionSet": ["happy", "sad", "angry", "scared", "surprised", "calm"]
}
```

- Content: face items with tags `emotion` (a value of `emotionSet`) and `character` (`boy` | `girl`), filtered by `contentRef.itemTags`. Every character present needs faces of at least `optionsCount` emotions.
- Trials: the word of the target emotion on top, then `optionsCount` faces of the **same character** (only the expression differs). Characters alternate (random start); the target emotion is not repeated from one trial to the next; the answer card changes position between trials.
- Strings: the word of each emotion is the content string `emotion_<emotion>` (e.g. `emotion_happy`). In Arabic it is a `{ "boy": …, "girl": … }` value and the engine picks the form of the trial's character (`سعيد` / `سعيدة`), not of the child. Each face's `label` is its screen-reader name.
- Error `confused_with`: `EmotionFacesPreset.chosenEmotion(trial, optionId)` gives the emotion chosen, for logging "confused with which emotion".
- Hint levels (§2.7), as the odd one out: 1 replay (player), 2 fade one wrong face, 3 remove it and fade another, 4 show the answer.

[Assumption – pending D6] Engines, parameters, the emotion set and hint behaviour still need the specialists' confirmation. No clinical defaults in code: all values come from the activity JSON.

## BK-084 presets

All six use the shared `ChoiceBoard` (game_engine): optional question chip, stimulus panel, then the answer cards (≥ 64 dp, one or two rows, reading order of the locale). Hint levels (§2.7) are the same for all: 1 replay (player), 2 fade one wrong card, 3 remove it and fade another, 4 show the answer. A wrong card gets the calm "try again" ring. Each card is an `AnswerCard` and so a `ScanTarget` (BK-094 switch access, whole-hand taps). Keys: `choicePrompt`, `choiceStimulus`, `answerCard_<optionId>`. Planning is deterministic for a given `Random`; the answer changes place between trials and the target does not repeat in a row. Task modes not listed are refused with "… is not supported yet".

- **ENG.MISSING_PART** (`VIS.CLO`): the picture with one quarter cut out (`HoleFace`) and pieces cut at runtime (`PartFace`): the missing quarter and the same quarter of other pictures. Any picture of the content works.
- **ENG.COMPARE** (`ACA.MTH`, `COG.LOG`): `size` draws one item at different scales (0.4–1.0), `quantity` draws groups of it (1–`maxCount`). Choosing the opposite extreme is `reversed`; a middle card (3–4 cards) `not_extreme` [Suggestion]. Catalog `distracted_by_size` needs mixed size/quantity cards: not supported yet.
- **ENG.SOCIAL_CHOICE** (`SOC.RSP`, `SOC.SIT`, `SOC.DLY`): the situation picture (an item of the content set) and the question (`prompt`, a text key, in Arabic `{boy, girl}` for the child), then the responses as text cards. Several responses may be `fitting` (catalog "multiple acceptable"). Every scenario once in random order, repeated if `questionCount` is larger. The `tag` describes the response (e.g. `unkind`), never the child. Responses are text until picture responses are drawn [Assumption – pending D6].
- **ENG.OBJECT_FUNCTION** (`COG.REL`, `LNG.VOC`): items with tag `function`; the question is the text `function_<value>` (e.g. `function_drink` "Which one do we drink from?"). One card per other function, so no distractor also fits. A distractor with the target's `group` tag (same room) is a `related_lure` [Suggestion].
- **ENG.COLORS_SHAPES** (`VIS.COL`, `VIS.SHP`): drawn shapes (tags `shape`, `color`). `find_colour`: one shape in different colours, the chip names the colour (`colour_<value>`); `find_shape`: one colour, different shapes (`shape_<value>`). Catalog Q12: high-contrast mode cannot remove colour from a colour task.
- **ENG.COUNTING** (`ACA.CNT`, `ACA.NUM`): a group of `n` pictures (`line` or `scattered`), numeral cards in the child's numeral style (D16, `easternNumerals`). Distractors are the neighbours `n±1` first (`off_by_one`), then other numerals (`numeral_confusion`). Catalog `double_count` / `skipped` need tap-to-count mode: not supported yet.

## Gap drafts #27, #28 (BK-086) – [pending D6]

D29: the gap engines come after the pilot, with the clinical owner's approval. `registerChoiceFamily(registry, gapDrafts: true)` registers them (dashboard preview only); the child app passes `false`, so their activities are never offered. The content validator accepts their activities only with `review.status: "draft"`.

- **ENG.TAP_ONLY** (`ATT.INH`, go / no-go): one picture per trial and a "not this one" card (`IconFace`, screen-reader label from the app strings `playNotThisOne`). Tap the picture when it is a target (`goTag` = `goValue`), "not this one" when it is not. **Untimed**: no reaction-time scoring, no time pressure; `goPercent` of the trials are targets. Error codes `tapped_no_go`, `skipped_go` [Suggestion].
- **ENG.CAUSE_EFFECT** (`COG.CAE`): the cause picture (stimulus) and optional question, the effect pictures as cards; distractors are the effects of other pairs. Error `wrong_effect` [Suggestion]. The demo reuses existing pictures (situation → feeling) until cause/effect pictures exist [Assumption – pending D6].

Demo activities (all `draft`, placeholders pending D6): `ACT-MISSING_PART-0001`, `ACT-COMPARE_SIZE-0001`, `ACT-COUNTING-0001`, `ACT-OBJECT_FUNCTION-0001`, `ACT-TAP_ONLY-0001` (CS-C3A_OBJECTS-01), `ACT-SOCIAL_CHOICE-0001` (CS-C3A_FACES-01), `ACT-COLOR_FIND-0001` (CS-C3A_SHAPES-01), `ACT-CAUSE_EFFECT-0001` (CS-C3A_CAUSE-01).

[Assumption – pending D6] Parameters, error codes marked [Suggestion], tags (`function`, `group`, `category`) and the demo values need the specialists' confirmation. No clinical defaults in code: all values come from the activity JSON.
