# engines/pairing – family F2 Pairing

Catalog: docs/04-game-engine-catalog.md §4.2 #4 and §5.1. Link item A to item B (tap–tap or drag).

| Preset | Engine ID | Parameters (`engineParams`) | Error codes |
| --- | --- | --- | --- |
| Match identical objects (BK-057) | `ENG.MATCH_IDENTICAL` | `itemsPerTrial` (2–6 option cards, the match included), `basis` (the content tag in which the distractors differ from the target, e.g. `shape`, `color`) | `chose_distractor` |

Each trial shows one **target** card (framed in the brand colour, at the start edge: right in Arabic, left in English; on top when the play area is narrow and tall) and `itemsPerTrial` option cards. Exactly one option is the same item as the target. Distractors are different items; when possible they differ from the target in the `basis` tag only (same colour, other shape), then in the basis plus other tags. No two cards show the same item, the target never repeats in consecutive trials, and the match changes place between trials. Planning is deterministic for a given `Random`.

Interaction (all three call `onChoose(optionId)` once per attempt):
- tap an option;
- tap–tap: tap the target (it is highlighted), then tap an option;
- drag the target onto an option (drop = choose). Tap always works as the alternative to drag (FR-CM-12).

Hint levels (§2.7): 1 replay (player), 2 fade one distractor, 3 remove it and fade another, 4 show the answer (the match glows, the other distractors fade). A wrong option gets the calm "try again" ring; a hidden option accepts no drop.

Layout: cards keep the preferred size (`targetSize`), shrink only to fit the play area and never go below 64 dp; the layout (target beside or above the options) is the one that gives the larger cards. Keys: `matchTarget`, `answerCard_<optionId>` (option ids `t<trial>_o<index>`).

[Assumption – pending D6] Engine, parameters, distractor rule and hint behaviour still need the specialists' confirmation. No clinical defaults in code: all values come from the activity JSON.
