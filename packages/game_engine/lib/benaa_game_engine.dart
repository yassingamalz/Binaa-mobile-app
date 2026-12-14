/// Benaa game engine framework (BK-052; docs/12-architecture.md 8,
/// docs/04-game-engine-catalog.md 2 and 5.2).
///
/// Contract ([EnginePreset], [EngineFamily], [EngineContext]), registry by
/// `engineId`, [ActivityRunner] with the lifecycle state machine, shared
/// hint ladder, scoring hooks, difficulty hook (MVP: `fixed` + lock,
/// FR-AS-05) and the result emitter. Results leave only through
/// [ResultSink]; this package never depends on `data`.
///
/// Contract tests and the golden harness for engine packages are in
/// `package:benaa_game_engine/testing.dart`.
library;

export 'src/activity.dart';
export 'src/clock.dart';
export 'src/contract.dart';
export 'src/difficulty.dart';
export 'src/direction.dart';
export 'src/emitter.dart';
export 'src/hints.dart';
export 'src/lifecycle.dart';
export 'src/metrics.dart';
export 'src/registry.dart';
export 'src/result_sink.dart';
export 'src/runner.dart';
export 'src/runner_view.dart';
export 'src/scoring.dart';
