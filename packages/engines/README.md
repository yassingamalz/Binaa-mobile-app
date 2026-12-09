# engines

One sub-package per engine family (catalog docs/04-game-engine-catalog.md §5.1, D15); each family registers its presets in the `EngineRegistry` of `packages/game_engine`.

| Family | Package | Presets |
| --- | --- | --- |
| F1 Choice | `choice/` (`benaa_engine_choice`) | `ENG.ODD_ONE_OUT` (BK-055) |

Other families (F2 Pairing, F3 Slots, …) are added as new packages in later batches.
