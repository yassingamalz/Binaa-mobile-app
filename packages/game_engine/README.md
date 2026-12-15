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

## Shared play components (BK-054, `lib/src/components/`)

| Component | File | Notes |
| --- | --- | --- |
| Prompt player + replay | `prompt_player.dart` | Autoplay per prompt `id`, 72 dp always-visible `ReplayButton` (FR-CM-06, NFR-A11Y-08) |
| Audio interface | `prompt_audio.dart` | `PromptAudio` (implemented by the app), `SilentPromptAudio`, `FeedbackCue` (no "wrong"/buzzer cue), `PlaySoundSettings` |
| Scope + motion | `play_scope.dart` | `PlayScope` gives audio and sound settings; `PlayMotion` follows mode tokens and OS reduced motion |
| Hint ladder UI | `hint_ui.dart` | `HintButton`, `HintCue`, `HintTracker` (steps of the trial, `HintEffects` that persist) |
| Feedback | `feedback.dart` | `PlayFeedback` positive / neutral try again, `PlayReinforcement`, `ContinueButton` (FR-CM-08, NFR-SAFE-02) |
| Tap-to-place | `placement.dart` | `PlacementController`, `PlaceSource`, `PlaceTarget`: no `Draggable` with `tapToPlace`; tap path always works (FR-CM-12) |
| Play grid | `play_grid.dart` | `PlayGrid` (reading order, ≥ 64 dp, paging + `onFit`), `ChildTarget` states by outline and badge |
| Direction | `direction_layout.dart` | `directionOf(context)`, `DirectionLayout` extension (edges, `forward`, `readingX`, `contentPicture`) |
| Chrome | `play_chrome.dart` | `PlayChrome` / `playChromeBuilder` for `ActivityRunnerView.chromeBuilder`: control column at the start edge, status strip under the play area; it calls `proceed` after feedback |

Tests use `FakePromptAudio` from `testing.dart`. `test/support/choice_demo_engine.dart`
is a demo engine built from these components (contract suite + BK-054 goldens).

Note: `ActivityRunnerView` computes `EngineContext.metrics` from the whole
area before the chrome is applied; engines inside a chrome should lay out
with `PlayGrid` (own `LayoutBuilder`) rather than `context.metrics`.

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
