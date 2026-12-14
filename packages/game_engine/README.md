# benaa_game_engine

Engine framework of the Benaa app (BK-052; docs/12-architecture.md section 8,
docs/04-game-engine-catalog.md sections 2 and 5.2).

| Part | File | Notes |
| --- | --- | --- |
| Contract | `lib/src/contract.dart` | `EngineFamily`, `EnginePreset`, `EngineContext`, `TrialAttempt`, `DifficultyDimension` |
| Registry | `lib/src/registry.dart` | `engineId` → preset; unknown engine or newer `schemaVersion` is not offered |
| Runner + lifecycle | `lib/src/runner.dart`, `lifecycle.dart`, `runner_view.dart` | State machine of docs/04 2.4; the host supplies non-play screens (all text from ARB) |
| Hint ladder | `lib/src/hints.dart` | Levels 1–4 as configured; button, auto after errors, idle |
| Scoring hooks | `lib/src/scoring.dart` | Counts only, no mastery or overall score; `ScoringObserver` |
| Difficulty hook | `lib/src/difficulty.dart` | MVP `fixed` + lock (FR-AS-05); recommendations logged, never applied when locked |
| Result emitter | `lib/src/emitter.dart`, `result_sink.dart` | FR-RA-01 events; results leave only through `ResultSink` (no `data` dependency) |
| Play area, direction | `lib/src/metrics.dart`, `direction.dart` | Minimum target size, paging; RTL/LTR rules of docs/04 2.8 |

## Testing support (`package:benaa_game_engine/testing.dart`)

For engine packages' tests only:

- `runEngineContractTests(family, fixtureFor: …)` – shared contract suite
  every preset must pass (docs/12-architecture.md 8.7).
- `engineGoldenTests(backlogId: …, preset: …, fixture: …)` – goldens of every
  lifecycle state × ar/en × device matrix (CLAUDE.md sections 6 and 9).
- Checks (`expectValidEventStream`, `expectMinimumTargetSize`,
  `expectNoPunishmentCues`, `expectNoDraggables`, `expectNoIdleAnimation`),
  fakes (`FakeEngineClock`, `RecordingResultSink`, `fictionalPlaySession`).

`test/support/demo_engine.dart` is a tiny demo engine used only to prove the
suite works.
