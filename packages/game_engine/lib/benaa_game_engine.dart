/// Benaa game engine framework (BK-052; docs/12-architecture.md 8,
/// docs/04-game-engine-catalog.md 2 and 5.2).
///
/// Contract ([EnginePreset], [EngineFamily], [EngineContext]), registry by
/// `engineId`, [ActivityRunner] with the lifecycle state machine, shared
/// hint ladder, scoring hooks, difficulty hook (MVP: `fixed` + lock,
/// FR-AS-05) and the result emitter. Results leave only through
/// [ResultSink]; this package never depends on `data`.
///
/// Shared play components (BK-054): prompt player with replay
/// ([PromptPlayer], audio behind [PromptAudio]), hint ladder UI
/// ([HintButton], [HintCue], [HintTracker]), feedback without punishment
/// ([PlayFeedback]), drag with a tap alternative ([PlaceSource],
/// [PlaceTarget]), the responsive [PlayGrid] with [ChildTarget]s, and the
/// [PlayChrome] that puts them around a play area.
///
/// Contract tests and the golden harness for engine packages are in
/// `package:benaa_game_engine/testing.dart`.
library;

// Core types used in the engine contract, so engine packages need only
// benaa_game_engine (tool/checks/dependency_rules.sh).
export 'package:benaa_core_models/benaa_core_models.dart'
    show
        ActivityId,
        EngineId,
        ResultEventType,
        SkillId,
        TargetSkills,
        TrialOutcome,
        TrialResultPayload;

export 'src/activity.dart';
export 'src/clock.dart';
export 'src/components/direction_layout.dart';
export 'src/components/feedback.dart';
export 'src/components/hint_ui.dart';
export 'src/components/placement.dart';
export 'src/components/play_chrome.dart';
export 'src/components/play_grid.dart';
export 'src/components/play_scope.dart';
export 'src/components/prompt_audio.dart';
export 'src/components/prompt_player.dart';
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
