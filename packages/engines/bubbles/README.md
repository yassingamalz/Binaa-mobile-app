# binaa_engine_bubbles

Engine family F8 Bubbles (BK-130, catalog §4.3, #29). Preset `ENG.BUBBLES`: pop every bubble with the asked thing.

| Param | Meaning |
| --- | --- |
| `askTag`, `asks` | a tag of the items, and the values asked (one per sky) |
| `askLabels` | text key of each asked word, spoken after the instruction; required with more than one ask |
| `targetCount` 1–5, `otherCount` 1–7 | bubbles in a sky, 8 at most |
| `pace` 0–2 | how fast they float; 0 = still |

- One trial is one sky. Popping a right bubble reports nothing; a wrong tap reports `popped_other`, the last right one completes the trial.
- `BubbleField` places the bubbles: rows at one pace, so they never touch, never leave the area and always come back. No time limit.
- Still bubbles: `pace` 0, low-stimulation mode, animations off, switch scanning.
- While bubbles float a `Ticker` runs: use `pump(duration)` in widget tests, not `pumpAndSettle`.

The rules of `tool/content/rules_new_mechanics.py` mirror `params()` and `validate()`.
