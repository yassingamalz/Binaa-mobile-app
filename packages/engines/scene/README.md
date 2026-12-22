# engines/scene – family F4 Scene

Catalog: docs/04-game-engine-catalog.md §4.2 #8, #14, #23 and §5.1. A calm panel with items placed on it; the child taps items. Until drawn scenes with hotspots exist (catalog §2.3 `scenes[]`), each scene is composed in code from existing content items (pictures or drawn shapes) at normalised 0–1 positions spread over a grid by `planTrials`' `Random`. Scenes are never mirrored in Arabic (catalog §2.8).

| Preset | Engine ID | Parameters (`engineParams`) | Error codes |
| --- | --- | --- | --- |
| Find hidden objects | `ENG.HIDDEN_OBJECTS` | `targetCount` (1–5 targets per scene), `distractorCount` (2–16 other items in the scene, never a target item) | `miss_tap` |
| Follow audio instructions | `ENG.AUDIO_INSTRUCTIONS` | `commands` (list of `{"text": key, "target": itemId, "actionType": "tap"}`; targets distinct; `actionType` optional, only `tap` so far – anything else is rejected as "not supported yet"), `distractorCount` (1–12 other items) | `wrong_object` (`errorDetail` = the item tapped). `wrong_place`, `wrong_order`, `partial` come with drag / multi-step commands |
| Spot the difference | `ENG.SPOT_DIFFERENCE` | `itemCount` (4–12 items per picture), `differenceCount` (1–5, smaller than `itemCount`), optional `changes` (subset of `swap`, `missing`, `recolor`; default all; `recolor` needs items that differ only in their `color` tag) | `miss_tap` |

Trials:
- Hidden objects: one trial per target; `questionCount` must be a multiple of `targetCount`; each group of `targetCount` trials shares one scene. Options are the places, `s<scene>_p<index>`.
- Audio instructions: one trial per command; `questionCount` must be a multiple of the number of commands; each round has one scene with every target and `distractorCount` other items, and plays the commands in a shuffled order. Options are the places, `r<round>_p<index>`.
- Spot the difference: one trial per difference, found in any order; `questionCount` must be a multiple of `differenceCount`. The `DifferenceBoard` is shared by the trials of one pair of pictures and remembers the differences found; only `evaluate` writes it (like `MemoryBoard`). Options are the places, `b<board>_p<index>`, in either picture.
All plans are deterministic for a given `Random`.

Play area:
- `fitScene` fills the given area. In a small one it shows fewer other items (never fewer targets), so that touch areas of at least 64 dp never overlap; a touch goes to the nearest place. In a low area (phone in landscape) the strip or the command stands beside the scene, at the start edge.
- Hidden objects: the target strip (`hiddenStrip`, from the start edge: right in Arabic) above the scene. The current target is framed; found targets keep a tick in the strip and a found mark in the scene and can no longer be tapped. A tap on another item reports `miss_tap` (calm try-again ring, never red); a tap on the empty background does nothing.
- Audio instructions: the command in a `PromptChip` above the scene, addressed to the child (`{"boy","girl"}` texts). The engine does not play sound; the instruction audio stays with the player.
- Spot the difference: the original picture at the start edge and the changed one next to it; stacked (original on top) when the area is too narrow. A tap on a place in either picture counts; a missing item's place can still be tapped. Found differences are marked in both pictures, and fill one circle each (`differenceCounter`) between them.
Every place is a `ScanTarget` (switch access, reading order) with a touch area of at least 64 dp. Tokens only.

Hint levels (§2.7): 1 replay (player); 2 the quarter of the scene with the answer is framed (`sceneSpotlight`; in both pictures for spot the difference); 3 a soft ring around the answer (`sceneMark_ring`; in both pictures for spot the difference); 4 the answer glows (`sceneMark_modelled`) and the child taps it.

[Assumption – pending D6] Engines, parameters, the composed scenes and the hint behaviour still need the specialists' confirmation. No clinical defaults in code: all values come from the activity JSON. Not yet built from the catalog: drawn scenes and hotspot regions, `zoomEnabled`, drag and multi-step commands, `targetAudio`/`instructionAudio`.
