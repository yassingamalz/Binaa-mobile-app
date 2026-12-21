# engines/story – family F7 Story

Catalog: docs/04-game-engine-catalog.md §4.2 #20 and §5.1. A picture story read page by page, with questions after some pages.

| Preset | Engine ID | Parameters (`engineParams`) | Error codes |
| --- | --- | --- | --- |
| Story with questions | `ENG.STORY` | `pages` (1–12 `{"picture": itemId, "text": key}`; the narration key is in the activity texts), `questions` (≥ 1 `{"text": key, "afterPage": n, "answerPage": n, "answer": itemId, "options": [itemId, …]}`; pages counted from 1; `afterPage` in page order; `answerPage` ≤ `afterPage`; 2–4 distinct options including the answer) | `wrong_answer` from the embedded question (`errorDetail` = the card chosen) |

Trials: one trial per question, in order; `questionCount` must equal the number of questions. Each trial shows the pages not read yet for an earlier question (from the page after the previous question's `afterPage` up to its own `afterPage`), then the question. The answer cards are shuffled with the plan's `Random` (deterministic). Options are the item IDs.

Play area: one page at a time (picture and narration, `storyPage_<index>`) with large page buttons (≥ 64 dp, `ScanTarget`): `AppLocalizations.playPreviousPage` at the start edge and `playNextPage` at the end edge, so in Arabic the next page comes from the left. "Next" on the last page before the question opens the question, drawn by the shared `ChoiceBoard` (question chip and picture cards); "previous" from the question goes back through the pages. Narration is shown as text; the engine does not play sound.

Hint levels (§2.7): 1 replay (player); 2 goes back to the page with the answer (framed), and "next" there returns straight to the question; the `ChoiceBoard` also fades one wrong card; 3 one wrong card is removed and another fades; 4 the question is shown with the answer card modelled.

[Assumption – pending D6] Engine, parameters and hint behaviour still need the specialists' confirmation. No clinical defaults in code: all values come from the activity JSON. Not yet built from the catalog: narration audio per page, question types other than picture choice.
