# binaa_engine_build_steps

Engine family F10 Build (BK-130, catalog §4.3, #31). Preset `ENG.BUILD_STEPS`: put one thing together on a stage.

| Param | Meaning |
| --- | --- |
| `builds[].item` | item whose visual is a `drawing`; its parts in building order, `fixed` ones are there from the start |
| `builds[].extras` | items that do not belong to it |
| `builds[].anyOrder` | the parts may come in any order (clothes) |
| `showPlace` | the place of the next part is outlined |

- One trial is one build, at most 6 things in the tray. Tap a part or drag it to the stage; it finds its own place.
- Errors: `too_early`, `not_needed`. What is built stays built.

The rules of `tool/content/rules_new_mechanics.py` mirror `params()` and `validate()`.
