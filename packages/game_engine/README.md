# game_engine

Engine framework of the Benaa app (docs/04-game-engine-catalog.md §2 and §5.2, docs/12-architecture.md §8).

| Part | File |
| --- | --- |
| Activity configuration (§2.2), validated with exact field paths | `lib/src/activity_config.dart` |
| Content set (§2.3) and per-locale content strings (D17) | `lib/src/content_set.dart`, `lib/src/content_strings.dart` |
| Engine contract and registry (§8.2) | `lib/src/engine.dart` |
| Activity runner: lifecycle (§2.4), attempts, hint ladder (§2.7), scoring | `lib/src/runner.dart` |
| Result events (§2.5) through a `ResultSink` | `lib/src/results.dart` |
| Shared play components (BK-054): item picture, progress dots, prompt bar, feedback banner | `lib/src/widgets/` |

Engines live in `packages/engines/<family>/` and implement `EnginePreset`. The runner never stores results itself: they leave through `ResultSink` (the app's outbox later, BK-050).

[Suggestion – first version, BK-052 minimal slice of D71] Not yet: JSON Schema files and the content validator CLI (BK-053), difficulty policy (fixed only), timeouts, adult assist.
