/// The activity runner (docs/12-architecture.md §8.3): owns the lifecycle
/// of docs/04-game-engine-catalog.md §2.4, counts attempts, response
/// times and hints, runs the hint ladder (§2.7) and turns everything into
/// result events (§2.5). Engines only draw a trial and judge a response.
///
/// No punishment (§2.4, NFR-SAFE-02): a wrong answer never ends a trial,
/// removes stars or counts down; the same trial stays open, and after the
/// configured number of attempts the answer is shown and the child taps
/// it. No mastery or pass/fail is computed here (§2.1).
library;

import 'dart:math';

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:material_ui/material_ui.dart' show ChangeNotifier;

import 'activity_config.dart';
import 'engine.dart';
import 'results.dart';

/// Where the activity is in its lifecycle (§2.4). `paused` is a separate
/// flag ([ActivityRunner.paused]) so the phase survives a pause.
enum RunnerPhase {
  /// Built, not started (instruction about to play).
  ready,

  /// A trial is open for a response.
  play,

  /// The last response was right: positive feedback, then the next trial.
  feedbackCorrect,

  /// The last response was wrong: a neutral "try again" cue; the same
  /// trial reopens.
  feedbackTryAgain,

  /// Hint level 4: the answer is shown and the child taps it.
  modelling,

  /// All trials done: end reward.
  ended,

  /// The child or an adult left before the end (partial results kept).
  exitedEarly,
}

/// How a hint was asked for (`hint_shown.trigger`).
enum HintTrigger {
  button('button'),
  afterErrors('auto_after_errors');

  const HintTrigger(this.wire);
  final String wire;
}

class ActivityRunner extends ChangeNotifier {
  ActivityRunner({
    required this.config,
    required this.preset,
    required List<Trial> trials,
    required this.sink,
    required this.session,
    this.clock = const SystemPlayClock(),
    this.idRandom,
  }) : trials = List.unmodifiable(trials) {
    if (trials.isEmpty) throw ArgumentError.value(trials, 'trials', 'empty');
    sessionId = randomUuid(idRandom);
  }

  final ActivityConfig config;
  final EnginePreset<Trial> preset;
  final List<Trial> trials;
  final ResultSink sink;
  final PlaySessionInfo session;
  final PlayClock clock;

  /// Source of event IDs; secure random when null (fixed in tests).
  final Random? idRandom;

  /// Play session ID shared by all events of this run.
  late final String sessionId;

  RunnerPhase _phase = RunnerPhase.ready;
  bool _paused = false;
  int _index = 0;
  int _attempts = 0;
  int _wrongAttempts = 0;
  int _hintsUsed = 0;
  int _hintLevel = 0;
  bool _autoHintPending = false;
  String? _wrongOptionId;
  String? _lastError;
  String? _lastErrorDetail;
  DateTime? _startedAt;
  DateTime? _trialStart;
  DateTime? _pausedAt;
  Duration _pausedInTrial = Duration.zero;
  int? _firstResponseMs;
  int _correctTrials = 0;
  int _modelledTrials = 0;
  int _assistedTrials = 0;
  int _doneTrials = 0;

  RunnerPhase get phase => _phase;
  bool get paused => _paused;

  /// Index of the current trial.
  int get trialIndex => _index;
  Trial get trial => trials[_index];
  int get trialCount => trials.length;

  /// Trials answered so far (progress dots).
  int get doneTrials => _doneTrials;

  /// Highest hint level of the current trial (0 = none).
  int get hintLevel => _hintLevel;

  /// Option of the last wrong attempt in this trial.
  String? get wrongOptionId => _wrongOptionId;

  /// A higher hint level is available now (shows the hint button).
  bool get canHint =>
      config.hints.button &&
      _phase == RunnerPhase.play &&
      !_paused &&
      _nextHintLevel != null;

  bool get isOver =>
      _phase == RunnerPhase.ended || _phase == RunnerPhase.exitedEarly;

  int? get _nextHintLevel {
    for (final level in config.hints.levels) {
      if (level > _hintLevel) return level;
    }
    return null;
  }

  /// Starts the activity: `activity_started`, then the first trial.
  void start() {
    if (_phase != RunnerPhase.ready) return;
    _startedAt = clock.now();
    _emit(ResultEventType.activityStarted, {
      'difficulty': config.difficulty,
      'questionCount': trials.length,
    });
    _openTrial();
    notifyListeners();
  }

  /// The child chose [optionId] in the current trial.
  void choose(String optionId) {
    if (_paused ||
        (_phase != RunnerPhase.play && _phase != RunnerPhase.modelling)) {
      return;
    }
    final response = preset.evaluate(trial, optionId);
    _attempts++;
    _firstResponseMs ??= _elapsedInTrialMs();
    if (response.correct) {
      final modelled = _phase == RunnerPhase.modelling;
      if (modelled) {
        _modelledTrials++;
      } else {
        _correctTrials++;
      }
      if (_hintsUsed > 0) _assistedTrials++;
      _doneTrials++;
      _emitTrial(
        modelled ? TrialOutcome.modelled : TrialOutcome.correct,
        optionId,
      );
      _wrongOptionId = null;
      _phase = RunnerPhase.feedbackCorrect;
    } else {
      _wrongAttempts++;
      _wrongOptionId = optionId;
      if (response.errorType != null) {
        _lastError = response.errorType;
        _lastErrorDetail = response.errorDetail;
      }
      if (_phase != RunnerPhase.modelling) {
        final model = config.attemptsBeforeModel;
        if (model != null && _wrongAttempts >= model) {
          _showHint(4, HintTrigger.afterErrors);
        } else {
          final auto = config.hints.afterWrongAttempts;
          _autoHintPending =
              auto != null &&
              _wrongAttempts % auto == 0 &&
              _nextHintLevel != null;
          _phase = RunnerPhase.feedbackTryAgain;
        }
      }
    }
    notifyListeners();
  }

  /// The feedback has been shown: reopen the trial after "try again", or
  /// go to the next trial (or the end) after a right answer.
  void continueAfterFeedback() {
    if (_paused) return;
    switch (_phase) {
      case RunnerPhase.feedbackTryAgain:
        _phase = RunnerPhase.play;
        if (_autoHintPending) {
          _autoHintPending = false;
          final next = _nextHintLevel;
          if (next != null) _showHint(next, HintTrigger.afterErrors);
        }
      case RunnerPhase.feedbackCorrect:
        if (_index + 1 < trials.length) {
          _index++;
          _openTrial();
        } else {
          _end(completed: true);
        }
      default:
        return;
    }
    notifyListeners();
  }

  /// The child asked for help: the next level of the hint ladder, or null
  /// when there is none. Level 1 means "replay the instruction" (the
  /// player plays it); level 4 shows the answer.
  int? requestHint() {
    if (!canHint) return null;
    final level = _nextHintLevel!;
    _showHint(level, HintTrigger.button);
    notifyListeners();
    return level;
  }

  void pause() {
    if (_paused || isOver) return;
    _paused = true;
    _pausedAt = clock.now();
    notifyListeners();
  }

  void resume() {
    if (!_paused) return;
    _paused = false;
    final at = _pausedAt;
    if (at != null) _pausedInTrial += clock.now().difference(at);
    _pausedAt = null;
    notifyListeners();
  }

  /// Leaves before the end: results so far are kept (`activity_ended`
  /// with `completed: false`); no penalty (§2.4).
  void exitEarly() {
    if (isOver) return;
    _paused = false;
    _end(completed: false);
    notifyListeners();
  }

  void _openTrial() {
    _phase = RunnerPhase.play;
    _attempts = 0;
    _wrongAttempts = 0;
    _hintsUsed = 0;
    _hintLevel = 0;
    _autoHintPending = false;
    _wrongOptionId = null;
    _lastError = null;
    _lastErrorDetail = null;
    _firstResponseMs = null;
    _pausedInTrial = Duration.zero;
    _trialStart = clock.now();
  }

  void _showHint(int level, HintTrigger trigger) {
    _hintLevel = level;
    _hintsUsed++;
    if (level >= 4) _phase = RunnerPhase.modelling;
    _emit(ResultEventType.hintShown, {
      'trialIndex': _index,
      'hintLevel': level,
      'trigger': trigger.wire,
    });
  }

  void _end({required bool completed}) {
    _phase = completed ? RunnerPhase.ended : RunnerPhase.exitedEarly;
    final started = _startedAt;
    _emit(ResultEventType.activityEnded, {
      'completed': completed,
      'trialsDone': _doneTrials,
      'trialsTotal': trials.length,
      'correct': _correctTrials,
      'modelled': _modelledTrials,
      'assisted': _assistedTrials,
      'durationMs': started == null
          ? 0
          : clock.now().difference(started).inMilliseconds,
    });
  }

  int _elapsedInTrialMs() {
    final start = _trialStart;
    if (start == null) return 0;
    final ms = (clock.now().difference(start) - _pausedInTrial).inMilliseconds;
    return ms < 0 ? 0 : ms;
  }

  void _emitTrial(TrialOutcome outcome, String chosen) {
    final assisted = _hintsUsed > 0;
    _emit(ResultEventType.trialResult, {
      'trialIndex': _index,
      'itemId': trial.itemId,
      'outcome': outcome.wire,
      'attempts': _attempts,
      'responseTimeMs': {
        'first': _firstResponseMs,
        'final': _elapsedInTrialMs(),
      },
      'hintsUsed': _hintsUsed,
      'highestHintLevel': _hintLevel,
      'assisted': assisted,
      'independent': !assisted,
      'chosenOptionId': chosen,
      'errorType': _lastError,
      'errorDetail': _lastErrorDetail,
    });
  }

  void _emit(ResultEventType type, Map<String, Object?> payload) {
    final now = clock.now();
    sink.add(
      ResultEvent(
        eventId: randomUuid(idRandom),
        eventType: type,
        childRef: session.childRef,
        sessionId: sessionId,
        assignmentId: session.assignmentId,
        activityId: config.activityId,
        activityVersion: config.version,
        engineId: config.engineId,
        skillIds: config.targetSkills,
        context: session.context,
        isFreePractice: session.assignmentId == null,
        deviceTime: now,
        deviceTzOffsetMin: now.timeZoneOffset.inMinutes,
        appVersion: session.appVersion,
        payload: payload,
      ),
    );
  }
}
