# binaa_engine_path

Engine family F5 Path (catalog §5.1), drawn with Flame (D3). Presets:

| Preset | Catalog | Skills | Params |
| --- | --- | --- | --- |
| `ENG.TRACE` | #11 | MOT.TRC, MOT.FNG, MOT.HEC, ACA.WRR | `paths` (line, zigzag, wave, circle, square, triangle), `tolerance` 1–3, `guidance` dotted · faded · start_dot, `showArrows` |
| `ENG.MAZE` | #22 | COG.PLN, VIS.SPA | `cols` / `rows` 3–8, `startCorner` top_left · top_right, `input` tap · drag · pad, `character`, `goal` (content items) |

- Never a wrong answer: leaving the line or hitting a wall is only counted. The play area reports one option when the path or maze is done (`traced;off=2;starts=1`, `goal;dead=1;walls=2`). Results are "screen motor practice", never a diagnosis.
- No game loop runs by itself: the Flame games are paused and redrawn one frame per change (no time pressure, §2.4; widget tests can settle).
- RTL (§2.8): line shapes start at the right in Arabic; mazes and arrow buttons are never mirrored.
- Hints: 2 arrows on the line / the next maze step lit; 3 a wider line / the next stretch lit; 4 the whole way shown.
- Switch access (BK-094): a "draw" step button (an eighth of the path per press) and the arrow buttons are scan targets.
- Not built yet: letters and numerals (stroke data from a teacher or specialist, catalog Q19), `strokeOrderEnforced`, vector mazes. [pending D6]

The rules of `tool/content/rules_path.py` mirror `params()` and `validate()`.
