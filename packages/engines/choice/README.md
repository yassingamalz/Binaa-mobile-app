# engines/choice – family F1 Choice

Catalog: docs/04-game-engine-catalog.md §4.2 #2, #12 and §5.1. One tap on one of several answer cards.

| Preset | Engine ID | Parameters (`engineParams`) | Error codes |
| --- | --- | --- | --- |
| Find the odd one out (BK-055) | `ENG.ODD_ONE_OUT` | `itemsPerTrial` (3–6), `basis` (the content tag in which the odd item differs, e.g. `shape`, `color`, `category`) | `chose_member` |
| Recognize facial emotions (BK-083) | `ENG.EMOTION_FACES` | `taskMode` (only `word_to_face` for now; other catalog modes are refused), `optionsCount` (2–4), `emotionSet` (list of distinct emotion tags, at least `optionsCount`) | `confused_with` |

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
