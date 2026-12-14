# engines/slots – family F3 Slots

Catalog: docs/04-game-engine-catalog.md §4.2 #7 and §5.1. The child puts an item into a bin or an ordered slot, by dragging it or by tap-to-place (FR-CM-12: tapping always works).

| Preset | Engine ID | Parameters (`engineParams`) | Error codes |
| --- | --- | --- | --- |
| Sort objects into categories (BK-059) | `ENG.CATEGORY_SORT` | `sortBy` (content tag, e.g. `color`, `shape`), `bins` (2–4 values of that tag, in reading order), optional `binLabels` (bin value → key of the bin name in the activity texts), optional `binSamples` (bin value → item drawn on the bin; default the bin's first item) | `wrong_bin` |

Trials: one item per trial, `questionCount` items, each bin equally often (the remainder goes to different bins), never the same item twice in a row, unused items and items other than the bin samples first. Deterministic for a given `Random`. Options are the bins, `t<trial>_b<bin>`.

Play area: the item card (`sortItem`) at the start edge, then the bins (`answerCard_<optionId>`, the shared `AnswerCard`) with their label below; in Arabic the item and the first bin are on the right (catalog §2.8, NFR-L10N-04). Drag the item onto a bin, tap a bin, or tap the item then a bin: each attempt calls `onChoose(binOptionId)` once. Right: the item lands in the bin (tick badge). Wrong: calm "try again" wobble on that bin, the item stays in its place. Targets ≥ 64 dp.

Hint levels (§2.7): 1 replay (player); 2 with two bins: the sample of the right bin pulses, with three or more: one wrong bin fades; 3 two bins: the wrong bin fades, three or more: one wrong bin is removed and another fades (and the right sample pulses); 4 the right bin glows (`modelled`), the others fade.

[Assumption – pending D6] Engine, parameters and hint behaviour still need the specialists' confirmation. No clinical defaults in code: all values come from the activity JSON. Not yet built from the catalog: `binLabel` audio, `ruleChange`, several items per screen.
