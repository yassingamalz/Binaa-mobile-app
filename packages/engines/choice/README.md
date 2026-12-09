# engines/choice – family F1 Choice

Catalog: docs/04-game-engine-catalog.md §4.2 #2 and §5.1. One tap on one of several answer cards.

| Preset | Engine ID | Parameters (`engineParams`) | Error codes |
| --- | --- | --- | --- |
| Find the odd one out (BK-055) | `ENG.ODD_ONE_OUT` | `itemsPerTrial` (3–6), `basis` (the content tag in which the odd item differs, e.g. `shape`, `color`, `category`) | `chose_member` |

Trials are planned from the content set: the same item repeated `itemsPerTrial − 1` times plus one item whose `basis` tag differs. When possible the odd item shares every other tag with the others, so only the basis differs. Card order is random. Hint levels (§2.7): 1 replay (player), 2 fade one card that belongs, 3 remove it and fade another, 4 show the answer.

[Assumption – pending D6] Engine, parameters and hint behaviour still need the specialists' confirmation. No clinical defaults in code: all values come from the activity JSON.
