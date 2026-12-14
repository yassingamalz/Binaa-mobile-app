/// Lifecycle phases of an activity (docs/04 2.4; docs/12-architecture.md
/// 8.3).
enum ActivityPhase {
  /// Assets are loaded from the cache and validated.
  loading('loading'),

  /// Calm entry.
  intro('intro'),

  /// Audio instruction plays automatically; replay is possible.
  instructions('instructions'),

  /// One trial at a time.
  play('play'),

  /// A hint step is shown; the trial is then recorded as assisted.
  hint('hint'),

  /// Short reinforcement after a correct answer.
  feedbackPositive('feedback_positive'),

  /// Neutral "try again": no punishment, the trial stays open.
  feedbackTryAgain('feedback_try_again'),

  /// Time limit reached (only if set): gentle move-on, no failure screen.
  timeout('timeout'),

  /// Stars/animation for completing the activity; no ranking.
  endReward('end_reward'),

  /// Summary (no score comparison). Terminal.
  summary('summary'),

  /// Paused from any non-terminal phase.
  paused('paused'),

  /// The child or adult left; partial results are kept. Terminal.
  exitedEarly('exited_early');

  const ActivityPhase(this.wire);

  /// Snake-case name (golden file names, logs).
  final String wire;

  /// True for phases after which nothing happens.
  bool get isTerminal => this == summary || this == exitedEarly;

  /// True for phases in which the engine's play area is shown.
  bool get showsPlayArea => switch (this) {
    play || hint || feedbackPositive || feedbackTryAgain || timeout => true,
    _ => false,
  };
}

/// Thrown for a transition the lifecycle does not allow.
class LifecycleException extends StateError {
  /// Creates the error.
  LifecycleException(ActivityPhase from, ActivityPhase to)
    : super('Illegal lifecycle transition ${from.wire} -> ${to.wire}');
}

/// Explicit state machine of docs/04 2.4.
///
/// ```
/// loading → intro → instructions → play ⇄ hint
///   play → feedback_positive → play (next trial) | end_reward
///   play → feedback_try_again → play | hint
///   play → timeout → play (next trial) | end_reward
///   play → play (next trial, after a modelled answer) | end_reward
///   end_reward → summary
///   paused ⇄ any non-terminal phase · any non-terminal → exited_early
/// ```
class LifecycleMachine {
  /// Starts in [ActivityPhase.loading].
  LifecycleMachine();

  static const Map<ActivityPhase, Set<ActivityPhase>> _next = {
    ActivityPhase.loading: {ActivityPhase.intro},
    ActivityPhase.intro: {ActivityPhase.instructions},
    ActivityPhase.instructions: {ActivityPhase.play},
    ActivityPhase.play: {
      ActivityPhase.play,
      ActivityPhase.hint,
      ActivityPhase.feedbackPositive,
      ActivityPhase.feedbackTryAgain,
      ActivityPhase.timeout,
      ActivityPhase.endReward,
    },
    ActivityPhase.hint: {
      ActivityPhase.play,
      ActivityPhase.feedbackPositive,
      ActivityPhase.feedbackTryAgain,
      ActivityPhase.timeout,
      ActivityPhase.endReward,
    },
    ActivityPhase.feedbackPositive: {
      ActivityPhase.play,
      ActivityPhase.endReward,
    },
    ActivityPhase.feedbackTryAgain: {
      ActivityPhase.play,
      ActivityPhase.hint,
      ActivityPhase.endReward,
    },
    ActivityPhase.timeout: {ActivityPhase.play, ActivityPhase.endReward},
    ActivityPhase.endReward: {ActivityPhase.summary},
  };

  ActivityPhase _phase = ActivityPhase.loading;
  ActivityPhase? _beforePause;

  /// Current phase.
  ActivityPhase get phase => _phase;

  /// Phase to return to after [ActivityPhase.paused].
  ActivityPhase? get beforePause => _beforePause;

  /// Whether [to] is allowed from the current phase.
  bool canMoveTo(ActivityPhase to) {
    if (_phase.isTerminal) return false;
    if (to == ActivityPhase.exitedEarly) return true;
    if (_phase == ActivityPhase.paused) return to == _beforePause;
    if (to == ActivityPhase.paused) return true;
    return _next[_phase]?.contains(to) ?? false;
  }

  /// Moves to [to] or throws [LifecycleException].
  void moveTo(ActivityPhase to) {
    if (!canMoveTo(to)) throw LifecycleException(_phase, to);
    if (to == ActivityPhase.paused) {
      _beforePause = _phase;
    } else if (_phase == ActivityPhase.paused) {
      _beforePause = null;
    }
    _phase = to;
  }
}
