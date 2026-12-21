# engines/pairing – family F2 Pairing

Catalog: docs/04-game-engine-catalog.md §4.2 #1, #4, #5 and §5.1. Link item A to item B (tap–tap, drag or flip).

| Preset | Engine ID | Parameters (`engineParams`) | Error codes |
| --- | --- | --- | --- |
| Match identical objects (BK-057) | `ENG.MATCH_IDENTICAL` | `itemsPerTrial` (2–6 option cards, the match included), `basis` (the content tag in which the distractors differ from the target, e.g. `shape`, `color`) | `chose_distractor` |
| Memory matching cards (BK-058) | `ENG.MEMORY_CARDS` | `pairCount` (2–8 pairs per board), `pairType` (optional, only `identical`), `flipBackDelayMs` (0–5000 ms: least time two different cards stay face up; they also stay up through the "try again" feedback) | `mismatch`, `repeat_mismatch` |
| Match related items (BK-084) | `ENG.MATCH_RELATED` | `relation` (optional, only `goes_with`), `itemsPerTrial` (2–4 option cards), `pairs`: list of `{item, related}` (item IDs of the content set) | `wrong_relation`, `visual_lure` (+ item chosen) |

Each trial shows one **target** card (framed in the brand colour, at the start edge: right in Arabic, left in English; on top when the play area is narrow and tall) and `itemsPerTrial` option cards. Exactly one option is the same item as the target. Distractors are different items; when possible they differ from the target in the `basis` tag only (same colour, other shape), then in the basis plus other tags. No two cards show the same item, the target never repeats in consecutive trials, and the match changes place between trials. Planning is deterministic for a given `Random`.

Interaction (all three call `onChoose(optionId)` once per attempt):
- tap an option;
- tap–tap: tap the target (it is highlighted), then tap an option;
- drag the target onto an option (drop = choose). Tap always works as the alternative to drag (FR-CM-12).

Hint levels (§2.7): 1 replay (player), 2 fade one distractor, 3 remove it and fade another, 4 show the answer (the match glows, the other distractors fade). A wrong option gets the calm "try again" ring; a hidden option accepts no drop.

Layout: cards keep the preferred size (`targetSize`), shrink only to fit the play area and never go below 64 dp; the layout (target beside or above the options) is the one that gives the larger cards. Keys: `matchTarget`, `answerCard_<optionId>` (option ids `t<trial>_o<index>`).

[Assumption – pending D6] Engine, parameters, distractor rule and hint behaviour still need the specialists' confirmation. No clinical defaults in code: all values come from the activity JSON.

## ENG.MEMORY_CARDS (BK-058)

Cards face down in a grid (the one that gives the largest cards, e.g. 4 × 2 in landscape; the first card at the start edge). The child taps two cards: a pair stays face up; two different cards stay up during the calm "try again" and turn back when both `flipBackDelayMs` and the feedback are over (or at once when the child taps another card). No time limit, no score, no lost points. The turn is a short flip; instant in low-stimulation mode and with reduced motion. The card back is a purple card with a star, painted with the play palette (C03_01).

**Trial = one pair found.** A board of `pairCount` pairs is `pairCount` trials; `questionCount` must be a multiple of `pairCount` (several boards). Each two cards turned is one attempt (`chosenOptionId` = `<cardA>+<cardB>`); `itemId` is the item of the pair found. The board (`MemoryBoard`) is shared by its trials and records found pairs and wrong pairs; only `evaluate` writes it.

Pairs: different items of the content set; each pick shares the fewest tag values (shape, colour) with the others, so a 4-pair board on CS-SHAPES-01 has 4 shapes in 4 colours.

Hint levels (§2.7): 1 replay (player); 2 the hint pair glows face down (the partner of an open card, else the first pair left in card order); 3 the other pairs fade except one (still tappable); 4 the hint pair turns face up with the glow, the rest fade, and the child taps its two cards (outcome `modelled`). Keys: `memoryCard_<cardId>` (card ids `b<board>_c<index>`), `memoryCardBackGlow`. Screen readers read the back as the activity text `cardBack`.

[Assumption – pending D6] Trial definition, pair choice, hint behaviour and the demo values (4 pairs, 1200 ms) need the specialists' confirmation.

## ENG.MATCH_RELATED (BK-084)

Primary skill `COG.REL`. Same play area as match identical (`MatchIdenticalPlayArea`: target card, tap, tap–tap or drag), but the match is the item that goes with the target (cup – milk), listed by the activity in `pairs`. Every pair once in random order (repeated if `questionCount` is larger); distractors are the related items of other pairs (never one also listed for this target). A distractor with the target's `category` tag ("looks like it") is a `visual_lure`, any other a `wrong_relation`; `errorDetail` is the item chosen. Hints as match identical. Demo: `ACT-MATCH_RELATED-0001` (CS-C3A_OBJECTS-01).

[Assumption – pending D6] Relation modes other than `goes_with`, the `category`-based lure rule and the demo pairs need the specialists' confirmation.
