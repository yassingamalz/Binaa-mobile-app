# engines/choice – family F1 Choice

Catalog: docs/04-game-engine-catalog.md §4.2 #2, #6, #12 and §5.1. One tap on one of several answer cards.

| Preset | Engine ID | Parameters (`engineParams`) | Error codes |
| --- | --- | --- | --- |
| Find the odd one out (BK-055) | `ENG.ODD_ONE_OUT` | `itemsPerTrial` (3–6), `basis` (the content tag in which the odd item differs, e.g. `shape`, `color`, `category`) | `chose_member` |
| Recognize facial emotions (BK-083) | `ENG.EMOTION_FACES` | `taskMode` (only `word_to_face` for now; other catalog modes are refused), `optionsCount` (2–4), `emotionSet` (list of distinct emotion tags, at least `optionsCount`) | `confused_with` |
| Match sounds with pictures (BK-056) | `ENG.SOUND_PICTURE` | `soundType` (only `spoken_word` for now; other catalog types are refused), `optionsCount` (2–4), `showTextLabel` (optional, default `false`), `distractors` (optional, `same_group` \| `any`, default `any`) | `semantic_lure`, `unrelated` |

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

## ENG.SOUND_PICTURE

Eligible primary skills `AUD.REC`, `AUD.ENV`, `AUD.DSC`, `LNG.REC`, `LNG.VOC`. Example:

```json
"engineParams": {
  "soundType": "spoken_word",
  "optionsCount": 3,
  "distractors": "same_group"
}
```

- Content: items filtered by `contentRef.itemTags` that have an `audio` object, one bundle path per locale (`"audio": {"ar": "ar/audio/words/fruit_apple.mp3", "en": "en/audio/words/fruit_apple.mp3"}`). The word of an item is its `name` tag (its `itemId` without one); cards of a trial never share a word. Every locale of the activity needs recorded items with at least `optionsCount` different words.
- Trials: the target's word plays (Egyptian Arabic or English, `promptAudio`), then the child taps its picture among `optionsCount` cards. The target has a file in every locale of the activity when possible; the same word never comes twice in a row and the answer card changes position. With `same_group` the other cards share the target's `group` tag when enough exist; the rest of the pool fills up otherwise.
- Player: the word plays after the instruction on the first trial and on its own at each later trial; hint level 1 and the replay button play instruction + word; the round "listen" button (`Key('soundPrompt')`, at least 64 dp) plays the word only.
- Pre-readers: no text on screen by default. `showTextLabel: true` writes the word next to the speaker. With the app's sound switched off (A06) the speaker is shown muted and the word is written, so the adult can say it: a visible notice, never a failure for the child.
- Errors: `semantic_lure` when the chosen picture has the target's `group` tag, else `unrelated`; `errorDetail` is the chosen `itemId`. (`acoustic_lure` needs acoustic-similarity data and comes later.)
- Hint levels (§2.7), as the emotion faces: 1 replay (player), 2 fade one wrong card, 3 remove it and fade another, 4 show the answer.
- Layout: the button on top of the cards, or on the start side of the row on a short play area (phone landscape), whichever gives bigger cards; cards never below 64 dp.

[Assumption – pending D6] Engines, parameters, the emotion set and hint behaviour still need the specialists' confirmation. No clinical defaults in code: all values come from the activity JSON.
