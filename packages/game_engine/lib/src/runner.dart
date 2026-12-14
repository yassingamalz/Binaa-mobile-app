import 'dart:async';

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:flutter/foundation.dart';

import 'activity.dart';
import 'clock.dart';
import 'contract.dart';
import 'difficulty.dart';
import 'direction.dart';
import 'emitter.dart';
import 'hints.dart';
import 'lifecycle.dart';
import 'metrics.dart';
import 'result_sink.dart';
import 'scoring.dart';

/// Owns the lifecycle of one activity run (docs/12-architecture.md 8.3).
///
/// Engines only render a trial and report outcomes through an
/// [EngineContext]; the runner moves the state machine, runs the hint
/// ladder, scores trials, calls the difficulty hook and writes every result
/// event to the [ResultSink] before the phase changes (docs/12 8.6).
///
/// As a [ValueListenable] it notifies on every change (also a new trial in
/// the same phase); [value] is the current phase.
///
/// Calls are serialised: a report that arrives while an earlier one is
/// still being written waits for it. Reports in a phase where they make no
/// sense (e.g. a double tap during feedback or pause) are ignored.
class ActivityRunner extends ChangeNotifier
    implements ValueListenable<ActivityPhase> {
  /// Creates a runner. Throws [ArgumentError] if [preset] cannot play
  /// [activity].
  ActivityRunner({
    required this.preset,
    required this.activity,
    required PlaySession session,
    required ResultSink sink,
    EngineClock clock = const SystemEngineClock(),
    DifficultyPolicy difficultyPolicy = const FixedDifficultyPolicy(),
    List<ScoringObserver> observers = const [],
    UuidV4? uuid,
  }) : _clock = clock,
       _policy = difficultyPolicy,
       _observers = List.unmodifiable(observers),
       _ladder = HintLadder(activity.hints),
       _emitter = ResultEmitter(
         sink: sink,
         session: session,
         activity: activity,
         clock: clock,
         uuid: uuid,
       ) {
    if (preset.engineId != activity.engineId) {
      throw ArgumentError.value(
        activity.engineId,
        'activity.engineId',
        'does not match preset ${preset.engineId}',
      );
    }
    if (activity.schemaVersion > preset.maxSchemaVersion) {
      throw ArgumentError.value(
        activity.schemaVersion,
        'activity.schemaVersion',
        'above maxSchemaVersion ${preset.maxSchemaVersion}',
      );
    }
  }

  /// Engine preset that renders the play area.
  final EnginePreset preset;

  /// Activity being played.
  final ResolvedActivity activity;

  final EngineClock _clock;
  final DifficultyPolicy _policy;
  final List<ScoringObserver> _observers;
  final HintLadder _ladder;
  final ResultEmitter _emitter;
  final LifecycleMachine _machine = LifecycleMachine();
  final List<TrialResultPayload> _trials = [];

  Future<void> _queue = Future<void>.value();
  ActivityTotals _totals = const ActivityTotals();
  TrialScorer? _trial;
  int _trialIndex = 0;
  bool _modelPending = false;
  bool _ended = false;
  HintStep? _currentHint;
  DateTime? _startedAt;
  DateTime? _pausedAt;
  Duration _pausedTotal = Duration.zero;

  /// Current phase.
  ActivityPhase get phase => _machine.phase;

  @override
  ActivityPhase get value => _machine.phase;

  /// Zero-based index of the current trial.
  int get trialIndex => _trialIndex;

  /// Trials of the activity.
  int get trialCount => activity.questionCount;

  /// True when the engine should model the answer (docs/04 2.4).
  bool get modelPending => _modelPending;

  /// Hint step shown now, else null.
  HintStep? get currentHint => _currentHint;

  /// Closed trials so far.
  List<TrialResultPayload> get trials => List.unmodifiable(_trials);

  /// Totals so far.
  ActivityTotals get totals => _totals;

  /// Phase to return to after a pause.
  ActivityPhase? get phaseBeforePause => _machine.beforePause;

  /// Builds the context an engine receives for a play area of [metrics] in
  /// [direction].
  EngineContext contextFor({
    required PlayAreaMetrics metrics,
    required DirectionHelper direction,
  }) => _RunnerEngineContext(this, metrics, direction);

  /// `loading` → writes `activity_started` → `intro`.
  Future<void> start() => _serial(() async {
    if (phase != ActivityPhase.loading) return;
    _startedAt = _clock.now();
    await _emitter.emit(ResultEventType.activityStarted, {
      'difficulty': activity.difficulty.toJson(),
      'developmentalLevel': activity.developmentalLevel,
      'accessibility': activity.accessibility.toJson(),
      'trialsTotal': activity.questionCount,
    });
    _move(ActivityPhase.intro);
  });

  /// Leaves the current phase once it has been shown: intro →
  /// instructions → play; hint → play; feedback/timeout → next trial or
  /// end; try again → automatic hint (if due) or play; end_reward →
  /// summary.
  Future<void> proceed() => _serial(() async {
    switch (phase) {
      case ActivityPhase.intro:
        _move(ActivityPhase.instructions);
      case ActivityPhase.instructions:
        _openTrial();
        _move(ActivityPhase.play);
      case ActivityPhase.hint:
        _currentHint = null;
        _move(ActivityPhase.play);
      case ActivityPhase.feedbackPositive || ActivityPhase.timeout:
        await _nextTrialOrEnd();
      case ActivityPhase.feedbackTryAgain:
        final trial = _trial!;
        if (!_modelPending && _ladder.autoDueAfter(trial.wrongAttempts)) {
          await _showHint(HintTrigger.autoAfterErrors);
        } else {
          _move(ActivityPhase.play);
        }
      case ActivityPhase.endReward:
        _move(ActivityPhase.summary);
      case ActivityPhase.loading ||
          ActivityPhase.play ||
          ActivityPhase.summary ||
          ActivityPhase.paused ||
          ActivityPhase.exitedEarly:
        return;
    }
  });

  /// Reports one attempt of the current trial (see [EngineContext]).
  Future<void> reportAttempt(TrialAttempt attempt) => _serial(() async {
    if (!_answering) return;
    final trial = _trial!;
    final now = _clock.now();
    trial.attempt(correct: attempt.correct, at: now);
    if (attempt.correct) {
      await _closeTrial(
        trial.close(
          itemId: attempt.itemId,
          outcome: TrialOutcome.correct,
          at: now,
          chosenOptionId: attempt.chosenOptionId,
        ),
      );
      _move(ActivityPhase.feedbackPositive);
      return;
    }
    final max = activity.maxAttemptsBeforeModel;
    _modelPending = max != null && trial.wrongAttempts >= max;
    _lastWrong = attempt;
    _currentHint = null;
    _move(ActivityPhase.feedbackTryAgain);
  });

  TrialAttempt? _lastWrong;

  /// Closes the current trial as `modelled`.
  Future<void> reportModelled(String itemId) => _serial(() async {
    if (!_answering && phase != ActivityPhase.feedbackTryAgain) return;
    final wrong = _lastWrong;
    await _closeTrial(
      _trial!.close(
        itemId: itemId,
        outcome: TrialOutcome.modelled,
        at: _clock.now(),
        chosenOptionId: wrong?.chosenOptionId,
        errorType: wrong?.errorType,
      ),
    );
    await _nextTrialOrEnd();
  });

  /// Closes the current trial as `timed_out`.
  Future<void> reportTimeout(String itemId) => _serial(() async {
    if (!_answering) return;
    await _closeTrial(
      _trial!.close(
        itemId: itemId,
        outcome: TrialOutcome.timedOut,
        at: _clock.now(),
      ),
    );
    _move(ActivityPhase.timeout);
  });

  /// Next hint step on request (hint button), or null.
  Future<HintStep?> requestHint({HintTrigger trigger = HintTrigger.button}) =>
      _serial(() async {
        if (!_answering) return null;
        return _showHint(trigger);
      });

  /// Records that an adult helped in the current trial (`adult_assist`).
  Future<void> recordAdultAssist() => _serial(() async {
    if (!_answering && phase != ActivityPhase.feedbackTryAgain) return;
    _trial!.adultAssist();
    await _emitter.emit(ResultEventType.adultAssist, {
      'trialIndex': _trialIndex,
    });
    notifyListeners();
  });

  /// Pauses from any non-terminal phase.
  Future<void> pause() => _serial(() async {
    if (phase.isTerminal || phase == ActivityPhase.paused) return;
    _pausedAt = _clock.now();
    _move(ActivityPhase.paused);
  });

  /// Returns to the phase before the pause.
  Future<void> resume() => _serial(() async {
    if (phase != ActivityPhase.paused) return;
    final at = _pausedAt;
    if (at != null) _pausedTotal += _clock.now().difference(at);
    _pausedAt = null;
    _move(_machine.beforePause!);
  });

  /// The child or adult leaves: results so far are kept and
  /// `activity_ended` is written with `completed: false` (no penalty).
  /// After the activity was completed this only moves on to the summary.
  Future<void> exitEarly() => _serial(() async {
    if (phase.isTerminal) return;
    if (_ended) {
      if (phase == ActivityPhase.paused) _move(_machine.beforePause!);
      if (phase == ActivityPhase.endReward) _move(ActivityPhase.summary);
      return;
    }
    if (phase == ActivityPhase.loading) {
      _move(ActivityPhase.exitedEarly);
      return;
    }
    await _end(completed: false);
    _move(ActivityPhase.exitedEarly);
  });

  bool get _answering =>
      phase == ActivityPhase.play || phase == ActivityPhase.hint;

  Future<HintStep?> _showHint(HintTrigger trigger) async {
    final step = _ladder.next(trigger);
    if (step == null) return null;
    _trial!.hint(step.level);
    await _emitter.emit(ResultEventType.hintShown, {
      'trialIndex': _trialIndex,
      'hintLevel': step.level,
      'trigger': trigger.wire,
    });
    _currentHint = step;
    if (phase == ActivityPhase.hint) {
      notifyListeners();
    } else {
      _move(ActivityPhase.hint);
    }
    return step;
  }

  void _openTrial() {
    _trial = TrialScorer(trialIndex: _trialIndex, startedAt: _clock.now());
    _ladder.reset();
    _modelPending = false;
    _lastWrong = null;
    _currentHint = null;
  }

  Future<void> _closeTrial(TrialResultPayload result) async {
    await _emitter.emit(ResultEventType.trialResult, result.toJson());
    _trials.add(result);
    _totals = _totals.add(result);
    _trial = null;
    _modelPending = false;
    _currentHint = null;
    for (final o in _observers) {
      o.onTrialScored(result, _totals);
    }
  }

  Future<void> _nextTrialOrEnd() async {
    if (_trialIndex + 1 < activity.questionCount) {
      _trialIndex++;
      _openTrial();
      _move(ActivityPhase.play);
      return;
    }
    await _end(completed: true);
    _move(ActivityPhase.endReward);
  }

  Future<void> _end({required bool completed}) async {
    _ended = true;
    final settings = activity.difficulty;
    if (completed && settings.mode != DifficultyMode.fixed) {
      final rec = _policy.recommend(settings, trials);
      if (rec != null) {
        await _emitter.emit(ResultEventType.difficultyRecommendation, {
          'current': settings.values,
          'recommended': rec.recommended,
          'reasonCode': rec.reasonCode,
          'applied': settings.canApply(rec),
          'locked': settings.locked,
        });
      }
    }
    final now = _clock.now();
    final paused = _pausedAt == null
        ? _pausedTotal
        : _pausedTotal + now.difference(_pausedAt!);
    final duration = now.difference(_startedAt ?? now) - paused;
    await _emitter.emit(ResultEventType.activityEnded, {
      'completed': completed,
      'trialsDone': _totals.trials,
      'trialsTotal': activity.questionCount,
      'totals': _totals.toJson(),
      'durationMs': duration.isNegative ? 0 : duration.inMilliseconds,
    });
    for (final o in _observers) {
      o.onActivityEnded(_totals, completed: completed);
    }
  }

  void _move(ActivityPhase to) {
    _machine.moveTo(to);
    notifyListeners();
  }

  Future<T> _serial<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}

class _RunnerEngineContext implements EngineContext {
  _RunnerEngineContext(this._runner, this.metrics, this.direction);

  final ActivityRunner _runner;

  @override
  final PlayAreaMetrics metrics;

  @override
  final DirectionHelper direction;

  @override
  ValueListenable<ActivityPhase> get phase => _runner;

  @override
  int get trialIndex => _runner.trialIndex;

  @override
  int get trialCount => _runner.trialCount;

  @override
  bool get modelPending => _runner.modelPending;

  @override
  HintStep? get currentHint => _runner.currentHint;

  @override
  AccessibilitySettings get accessibility => _runner.activity.accessibility;

  @override
  EngineClock get clock => _runner._clock;

  @override
  Future<void> reportAttempt(TrialAttempt attempt) =>
      _runner.reportAttempt(attempt);

  @override
  Future<void> reportModelled(String itemId) => _runner.reportModelled(itemId);

  @override
  Future<void> reportTimeout(String itemId) => _runner.reportTimeout(itemId);

  @override
  Future<HintStep?> requestHint() => _runner.requestHint();

  @override
  Future<void> proceed() => _runner.proceed();
}
