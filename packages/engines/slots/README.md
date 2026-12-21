# engines/slots – family F3 Slots

Catalog: docs/04-game-engine-catalog.md §4.2 #7 and §5.1. The child puts an item into a bin or an ordered slot, by dragging it or by tap-to-place (FR-CM-12: tapping always works).

| Preset | Engine ID | Parameters (`engineParams`) | Error codes |
| --- | --- | --- | --- |
| Sort objects into categories (BK-059) | `ENG.CATEGORY_SORT` | `sortBy` (content tag, e.g. `color`, `shape`), `bins` (2–4 values of that tag, in reading order), optional `binLabels` (bin value → key of the bin name in the activity texts), optional `binSamples` (bin value → item drawn on the bin; default the bin's first item) | `wrong_bin` |

Trials: one item per trial, `questionCount` items, each bin equally often (the remainder goes to different bins), never the same item twice in a row, unused items and items other than the bin samples first. Deterministic for a given `Random`. Options are the bins, `t<trial>_b<bin>`.

Play area: the item card (`sortItem`) at the start edge, then the bins (`answerCard_<optionId>`, the shared `AnswerCard`) with their label below; in Arabic the item and the first bin are on the right (catalog §2.8, NFR-L10N-04). Drag the item onto a bin, tap a bin, or tap the item then a bin: each attempt calls `onChoose(binOptionId)` once. Right: the item lands in the bin (tick badge). Wrong: calm "try again" wobble on that bin, the item stays in its place. Targets ≥ 64 dp.

Hint levels (§2.7): 1 replay (player); 2 with two bins: the sample of the right bin pulses, with three or more: one wrong bin fades; 3 two bins: the wrong bin fades, three or more: one wrong bin is removed and another fades (and the right sample pulses); 4 the right bin glows (`modelled`), the others fade.

[Assumption – pending D6] Engine, parameters and hint behaviour still need the specialists' confirmation. No clinical defaults in code: all values come from the activity JSON. Not yet built from the catalog: `binLabel` audio, `ruleChange`, several items per screen.

## Presets of BK-084 and the gap draft of BK-086

| Preset | Engine ID | Parameters (`engineParams`) | Error codes | Demo |
| --- | --- | --- | --- | --- |
| Complete the sequence (#3) | `ENG.SEQUENCE_COMPLETE` | `pattern` (`AB`, `ABB`, `AAB`, `ABC`), `patternBy` (the tag that differs between A, B, C), `visibleLength` 4–8 (the empty place included), `optionsCount` 2–4. Only `sequenceType` `pattern`, `missingPositions` `last`, `answerMode` `tapOption` for now | `wrong_element` (`wrong_position` belongs to the drag mode, not built yet) | `ACT-SEQUENCE_COMPLETE-0001` on `CS-SHAPES-01` (blue shapes) |
| Drag and drop puzzle (#10) | `ENG.DRAG_PUZZLE` | `pieceCount` 4 (2×2 grid cut at run time from one picture), `ghostImageOpacity` 0–60 (percent). Only `pieceShape` `grid`, `rotation` false, `tapToPlace` true | `wrong_slot` (`errorDetail` = first wrong slot, from 1). `dropped_outside` is not reported: the piece goes back to the tray | `ACT-DRAG_PUZZLE-0001` on `CS-OBJECTS-01` (animals) |
| Arrange daily routines (#13) | `ENG.ROUTINE_ORDER` | `steps` (2–6 item IDs in the right order), `prefilledSteps` 0–4 (placed by the engine). Only `layout` `row` | `order_swap` (two neighbours swapped), `order_wrong` | `ACT-ROUTINE_ORDER-0001` on `CS-OBJECTS-01` (bed → toothbrush → T-shirt → bread → bus) |
| Build sentences (#18) | `ENG.SENTENCE_BUILDER` | `sentence` (2–5 cards `{text, item}` in the right order; cards `c1…`), `distractorCards` (0–2, `d1…`), `acceptedOrders` (more right orders, `"c2>c1>c3"`), `scene` (item ID). `readBack` and `showText: false` not supported yet (no audio) | `wrong_card` (`errorDetail` = slot, from 1), `order_wrong` | `ACT-SENTENCE_BUILDER-0001` on `CS-C3B_SENTENCE-01` |
| Rule switch — gap draft #26 (BK-086) | `ENG.RULE_SWITCH` | `rules` (two tags, e.g. `["color","shape"]`), `binSamples` (two items that differ on both rules), `switchAfter` 1–10 (< `questionCount`), `ruleLabels` (rule → text key of the rule cue) | `wrong_bin`, `perseveration` (after the switch, the bin of the old rule) | `ACT-RULE_SWITCH-0001` on `CS-SHAPES-01` |

Ordered slots (routine, sentence): the slots in reading order (`slot_<i>`, the first at the start edge, so Arabic fills from the right), the tray below (`slotCard_<cardId>`). Tap a card: it goes into the first empty slot (tap-to-place); or drag it onto an empty slot; tap a placed card to take it back. When every slot is full the row is reported once as one option, the card IDs in slot order joined by `>`. After "try again" the slots empty (prefilled steps stay). Hints: 2 the next right card is highlighted, 3 the other cards fade, 4 only the next right card can be placed.

Puzzle: tray at the start edge (`puzzlePiece_<part>`), board 2×2 (`puzzleSlot_<slot>`) in picture coordinates, never mirrored. Drag a piece onto a slot, or tap a piece then a slot (tapping a slot with no piece chosen uses the first tray piece). Full board → one option, the part in each slot joined by `>` (`0>1>2>3` is right). Hints: 2 clearer picture under the board and the next piece marked, 3 its slot outlined, 4 only that move is taken.

Sequence: a `ChoiceBoardPreset`; the row is the stimulus panel with the last place covered; the board's ladder fades (2), removes (3) and models (4) options.

Rule switch: a subclass of the category sort (`RuleSwitchTrial extends CategorySortTrial`, `CategorySortPlayArea` under a rule-cue chip `ruleCue_<rule>`). Two bins only; every sort item fits one bin by the first rule and the other by the second. Registered only with `registerSlotsFamily(registry, gapDrafts: true)`. D29: gap engines come after the pilot, with the clinical owner's approval; its activities stay review status `draft` (the validator enforces it) [pending D6].

[Assumption – pending D6] All parameters, hint behaviour and the demo values are placeholders for the specialists. `acceptedOrders` is locale-neutral; a language whose word order differs would need per-locale orders (open question).
