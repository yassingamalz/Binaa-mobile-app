# engines

One sub-package per engine family (catalog docs/04-game-engine-catalog.md §5.1, D15); each family registers its presets in the `EngineRegistry` of `packages/game_engine`.

| Family | Package | Presets |
| --- | --- | --- |
| F1 Choice | `choice/` (`binaa_engine_choice`) | `ENG.ODD_ONE_OUT`, `ENG.EMOTION_FACES`, `ENG.MISSING_PART`, `ENG.COMPARE`, `ENG.SOCIAL_CHOICE`, `ENG.OBJECT_FUNCTION`, `ENG.COLORS_SHAPES`, `ENG.COUNTING`; gap drafts `ENG.TAP_ONLY`, `ENG.CAUSE_EFFECT` |
| F2 Pairing | `pairing/` (`binaa_engine_pairing`) | `ENG.MATCH_IDENTICAL`, `ENG.MEMORY_CARDS`, `ENG.MATCH_RELATED` |
| F3 Slots | `slots/` (`binaa_engine_slots`) | `ENG.CATEGORY_SORT`, `ENG.SEQUENCE_COMPLETE`, `ENG.DRAG_PUZZLE`, `ENG.ROUTINE_ORDER`, `ENG.SENTENCE_BUILDER`; gap draft `ENG.RULE_SWITCH` |
| F4 Scene | `scene/` (`binaa_engine_scene`) | `ENG.HIDDEN_OBJECTS`, `ENG.AUDIO_INSTRUCTIONS`, `ENG.SPOT_DIFFERENCE` |
| F5 Path | `path/` (`binaa_engine_path`, Flame per D3) | `ENG.TRACE`, `ENG.MAZE` |
| F6 Recall | `recall/` (`binaa_engine_recall`) | `ENG.REPEAT_SEQUENCE`, `ENG.WHAT_IS_MISSING` |
| F7 Story | `story/` (`binaa_engine_story`) | `ENG.STORY` |
| F8 Bubbles | `bubbles/` (`binaa_engine_bubbles`) | `ENG.BUBBLES` |
| F9 Coloring | `coloring/` (`binaa_engine_coloring`) | `ENG.COLORING` |
| F10 Build | `build_steps/` (`binaa_engine_build_steps`) | `ENG.BUILD_STEPS` |

F8–F10 were added after the 25 engines of the brief (BK-130, catalog §4.3).

## Gap drafts (BK-086)

The gap engines #26–#28 come after the pilot, with the clinical owner's approval (D29) [pending D6]. They are registered only with `gapDrafts: true` (the dashboard preview); the child app keeps `gapEngineDraftsInChildApp = false`, and the content validator accepts their activities only with review status `draft`.

## Motor access (BK-094)

`MotorAccessScope` (packages/game_engine) wraps every play area in the player. It reads the child's accommodations: ignore repeated touches, whole-hand taps (first touch only), and switch scanning (`auto` or `step`). Every tappable target of the engines is an `AnswerCard` or a `ScanTarget`, so the scan reaches it; the Path family adds a step button (trace) and arrow buttons (maze).
