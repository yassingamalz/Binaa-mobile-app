import 'package:flutter/widgets.dart';

import 'contract.dart';
import 'direction.dart';
import 'lifecycle.dart';
import 'metrics.dart';
import 'runner.dart';

/// Builds what the host shows in a phase without the play area (loading,
/// intro, instructions, end reward, summary, paused, exited early). The
/// host owns these screens so every text comes from its ARB files.
typedef ActivityStageBuilder = Widget Function(
  BuildContext context,
  ActivityPhase phase,
  ActivityRunner runner,
);

/// Wraps the play area with host chrome (hint button, replay, progress)
/// in the play phases.
typedef ActivityChromeBuilder = Widget Function(
  BuildContext context,
  ActivityRunner runner,
  Widget playArea,
);

/// Shows an [ActivityRunner]: the preset's play area in the play phases
/// (play, hint, feedback, timeout), the host's [stageBuilder] otherwise.
///
/// Metrics come from the available size, the direction from the ambient
/// [Directionality] (docs/04 2.8).
class ActivityRunnerView extends StatelessWidget {
  /// Creates the view.
  const ActivityRunnerView({
    super.key,
    required this.runner,
    this.stageBuilder = emptyStage,
    this.chromeBuilder,
    this.minTarget,
  });

  /// Runner to show.
  final ActivityRunner runner;

  /// Non-play phases.
  final ActivityStageBuilder stageBuilder;

  /// Optional chrome around the play area.
  final ActivityChromeBuilder? chromeBuilder;

  /// Minimum target size override (default: child target, 64 dp).
  final double? minTarget;

  /// Default [stageBuilder]: an empty area.
  static Widget emptyStage(
    BuildContext context,
    ActivityPhase phase,
    ActivityRunner runner,
  ) => const SizedBox.expand();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: runner,
    builder: (context, _) {
      final phase = runner.phase;
      if (!phase.showsPlayArea) return stageBuilder(context, phase, runner);
      return LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final metrics = minTarget == null
              ? PlayAreaMetrics(size)
              : PlayAreaMetrics(size, minTarget: minTarget!);
          final EngineContext engineContext = runner.contextFor(
            metrics: metrics,
            direction: DirectionHelper(Directionality.of(context)),
          );
          final area = KeyedSubtree(
            key: ValueKey('playArea_${runner.preset.engineId.value}'),
            child: runner.preset.build(engineContext, runner.activity),
          );
          return chromeBuilder?.call(context, runner, area) ?? area;
        },
      );
    },
  );
}
