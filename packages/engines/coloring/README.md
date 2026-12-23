# binaa_engine_coloring

Engine family F9 Coloring (BK-130, catalog §4.3, #30). Preset `ENG.COLORING`: tap a colour, tap a part of the picture.

| Param | Meaning |
| --- | --- |
| `mode` | `model` (like the small coloured picture) or `free` |
| `pictures` | items whose visual is a `drawing` (`Drawing`, packages/game_engine) |
| `pots` 2–6 | colours offered; free colouring at most 5, beside the finish button |

- One trial is one picture. In `free` every colour is right and can be changed; the child taps the tick when it is finished. Its results only say that the child took part, never how well.
- A part to colour is at least 37 % of the picture wide and high (64 dp on a small phone).
- Free colouring allows only hint level 1 and no `attemptsBeforeModel`.

The rules of `tool/content/rules_new_mechanics.py` mirror `params()` and `validate()`.
