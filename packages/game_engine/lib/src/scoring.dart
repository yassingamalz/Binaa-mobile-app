import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:flutter/foundation.dart';

/// Totals of the trial fields for `activity_ended` (docs/04 2.5).
///
/// Counts only: no mastery, pass/fail or overall score is computed in the
/// engine (docs/04 2.1; FR-RA-04). Independent and assisted stay apart
/// (FR-RA-05).
@immutable
class ActivityTotals {
  /// Creates totals.
  const ActivityTotals({
    this.trials = 0,
    this.correct = 0,
    this.incorrect = 0,
    this.timedOut = 0,
    this.modelled = 0,
    this.attempts = 0,
    this.hintsUsed = 0,
    this.assisted = 0,
    this.independent = 0,
  });

  /// Sums [trials].
  factory ActivityTotals.of(Iterable<TrialResultPayload> trials) {
    var t = const ActivityTotals();
    for (final trial in trials) {
      t = t.add(trial);
    }
    return t;
  }

  /// Trials closed.
  final int trials;

  /// Outcome `correct`.
  final int correct;

  /// Outcome `incorrect`.
  final int incorrect;

  /// Outcome `timed_out`.
  final int timedOut;

  /// Outcome `modelled`.
  final int modelled;

  /// Attempts over all trials.
  final int attempts;

  /// Hints shown over all trials.
  final int hintsUsed;

  /// Trials with any hint or adult assist.
  final int assisted;

  /// Trials without help.
  final int independent;

  /// Totals with [trial] added.
  ActivityTotals add(TrialResultPayload trial) => ActivityTotals(
    trials: trials + 1,
    correct: correct + (trial.outcome == TrialOutcome.correct ? 1 : 0),
    incorrect: incorrect + (trial.outcome == TrialOutcome.incorrect ? 1 : 0),
    timedOut: timedOut + (trial.outcome == TrialOutcome.timedOut ? 1 : 0),
    modelled: modelled + (trial.outcome == TrialOutcome.modelled ? 1 : 0),
    attempts: attempts + trial.attempts,
    hintsUsed: hintsUsed + trial.hintsUsed,
    assisted: assisted + (trial.assisted ? 1 : 0),
    independent: independent + (trial.independent ? 1 : 0),
  );

  /// Payload form.
  Map<String, Object?> toJson() => {
    'correct': correct,
    'incorrect': incorrect,
    'timedOut': timedOut,
    'modelled': modelled,
    'attempts': attempts,
    'hintsUsed': hintsUsed,
    'assisted': assisted,
    'independent': independent,
  };
}

/// Scoring hook: told about every closed trial and the end of the
/// activity. Read-only observers (e.g. the progress bar of the host);
/// they cannot change results.
abstract interface class ScoringObserver {
  /// A trial was closed and its `trial_result` event written.
  void onTrialScored(TrialResultPayload trial, ActivityTotals totals);

  /// The activity ended (completed or early).
  void onActivityEnded(ActivityTotals totals, {required bool completed});
}

/// Collects the fields of one open trial (docs/04 2.5 `trial_result`).
class TrialScorer {
  /// Opens trial [trialIndex] at [startedAt].
  TrialScorer({required this.trialIndex, required this.startedAt});

  /// Index of the trial.
  final int trialIndex;

  /// Time the trial was first shown.
  final DateTime startedAt;

  int _attempts = 0;
  int _wrong = 0;
  int? _firstMs;
  int _hintsUsed = 0;
  int _highestHint = 0;
  bool _adultAssist = false;

  /// Attempts so far.
  int get attempts => _attempts;

  /// Wrong attempts so far.
  int get wrongAttempts => _wrong;

  /// Records one attempt at [at].
  void attempt({required bool correct, required DateTime at}) {
    _attempts++;
    if (!correct) _wrong++;
    _firstMs ??= _ms(at);
  }

  /// Records a hint of [level].
  void hint(int level) {
    _hintsUsed++;
    if (level > _highestHint) _highestHint = level;
  }

  /// Records an adult assist (makes the trial assisted).
  void adultAssist() => _adultAssist = true;

  /// Closes the trial. A modelled answer counts as assisted
  /// [Suggestion – clinical owner, docs/04 Q11].
  TrialResultPayload close({
    required String itemId,
    required TrialOutcome outcome,
    required DateTime at,
    String? chosenOptionId,
    String? errorType,
  }) {
    final assisted =
        _hintsUsed > 0 || _adultAssist || outcome == TrialOutcome.modelled;
    return TrialResultPayload(
      trialIndex: trialIndex,
      itemId: itemId,
      outcome: outcome,
      attempts: _attempts,
      responseTimeMs: ResponseTimes(first: _firstMs, last: _ms(at)),
      hintsUsed: _hintsUsed,
      highestHintLevel: _highestHint,
      assisted: assisted,
      independent: !assisted,
      chosenOptionId: chosenOptionId,
      errorType: errorType,
    );
  }

  int _ms(DateTime at) {
    final ms = at.difference(startedAt).inMilliseconds;
    return ms < 0 ? 0 : ms;
  }
}
