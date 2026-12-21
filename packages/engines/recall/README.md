# engines/recall – family F6 Recall (BK-085)

Catalog: docs/04-game-engine-catalog.md §4.2 #15, #16 and §5.1. The child sees something, then repeats or recalls it. No time pressure: a demonstration is never a countdown, and the study step waits for the child.

| Preset | Engine ID | Parameters (`engineParams`) | Error codes | Demo |
| --- | --- | --- | --- | --- |
| Remember and repeat sequences (#15) | `ENG.REPEAT_SEQUENCE` | `padCount` 2–6, `sequenceLength` 2–6, `playbackIntervalMs` 600–3000. Only `modality` `visual`, `direction` `forward`, `growWithinActivity` false (sound belongs to BK-056) | `wrong_item_at` (`errorDetail` = position, from 1), `order_swap`, `omission` (`errorDetail` = skipped position) | `ACT-REPEAT_SEQUENCE-0001` on `CS-OBJECTS-01` (animals) |
| Identify missing objects (#16) | `ENG.WHAT_IS_MISSING` | `itemsShown` 3–6, `optionsCount` 2–4, optional `studySeconds` 3–30 (moves on by itself). Only `removedCount` 1, `answerMode` `chooseOption`, `shuffleAfter` false | `chose_present_item`, `unrelated` | `ACT-WHAT_IS_MISSING-0001` on `CS-OBJECTS-01` (fruit) |

Repeat sequence: the same pads (content items) for the whole activity, in reading order (`pad_p1`…). The pads light one by one (`modelled` state) under a "Watch" chip (`playWatchLabel`); then "Your turn" (`playYourTurnLabel`). The taps are collected and reported once as one option, e.g. `p1>p3>p2`. "Show me again" (`playShowAgain`, ≥ 64 dp, a switch-scan target) replays and clears the taps; "try again" does the same. Hints: 1 replay (player), 2 the first pad is marked, 3 slower replay (×1.5), 4 the next pad is shown and only it is taken.

What is missing: the study step shows the items in reading order and an "I'm ready" button (`playReadyAction`, gendered); without `studySeconds` it waits for ever. Then a `ChoiceBoard`: the picture with the missing place covered and the option cards (one never-shown item first, then items still in the picture). Hint 2 goes back to the study step (the original again); the board fades (2), removes (3) and models (4) options.

[Assumption – pending D6] All parameters and demo values are placeholders for the specialists; not a clinical setting.
