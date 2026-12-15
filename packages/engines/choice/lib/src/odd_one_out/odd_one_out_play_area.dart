import 'dart:async';
import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../choice_content.dart';
import 'odd_one_out_params.dart';
import 'odd_one_out_preset.dart';
import 'odd_one_out_trials.dart';

/// Key of item [index] of the current trial (tests and goldens).
ValueKey<String> oddOneOutItemKey(int index) =>
    ValueKey('odd_one_out_item_$index');

/// Key of reason [index] in the `askWhy` step.
ValueKey<String> oddOneOutReasonKey(int index) =>
    ValueKey('odd_one_out_reason_$index');

/// Play area of [OddOneOutPreset]. Lays out with [PlayGrid] (it measures
/// its own space, so it works inside the shared play chrome).
class OddOneOutPlayArea extends StatefulWidget {
  /// Creates the play area.
  const OddOneOutPlayArea({
    super.key,
    required this.engine,
    required this.activity,
    required this.params,
    required this.trials,
    required this.picture,
  });

  /// Runner access.
  final EngineContext engine;

  /// Activity played.
  final ResolvedActivity activity;

  /// Parsed `engineParams`.
  final OddOneOutParams params;

  /// Host hook for the trials.
  final OddOneOutTrialsResolver trials;

  /// Host hook for pictures.
  final ChoicePictureBuilder picture;

  @override
  State<OddOneOutPlayArea> createState() => _OddOneOutPlayAreaState();
}

class _OddOneOutPlayAreaState extends State<OddOneOutPlayArea> {
  late final HintTracker _hints = HintTracker.forEngine(
    widget.engine,
    widget.activity.hints,
  );
  late final List<OddOneOutTrial> _trials = _resolveTrials();

  /// Trial index whose odd item was found and now asks why (askWhy step).
  int? _whyTrial;

  List<OddOneOutTrial> _resolveTrials() {
    final trials = widget.trials(widget.activity, widget.params);
    if (trials.isEmpty) {
      throw const ChoiceContentException('no trials for the activity');
    }
    for (final t in trials) {
      if (t.items.length != widget.params.itemsPerTrial ||
          t.basis != widget.params.basis ||
          t.asksWhy != widget.params.askWhy) {
        throw const ChoiceContentException(
          'a trial does not match engineParams',
        );
      }
    }
    return trials;
  }

  @override
  void dispose() {
    _hints.dispose();
    super.dispose();
  }

  bool get _answering {
    final p = widget.engine.phase.value;
    return p == ActivityPhase.play || p == ActivityPhase.hint;
  }

  void _report(TrialAttempt attempt) =>
      unawaited(widget.engine.reportAttempt(attempt));

  void _tapItem(OddOneOutTrial trial, int index) {
    final e = widget.engine;
    if (!_answering) return;
    final item = trial.items[index];
    if (e.modelPending) {
      // The answer is shown; the child's tap on it closes the trial.
      if (index == trial.oddIndex) {
        unawaited(e.reportModelled(trial.itemId));
      }
      return;
    }
    if (index != trial.oddIndex) {
      _report(
        TrialAttempt(
          itemId: trial.itemId,
          correct: false,
          chosenOptionId: item.itemId,
          errorType: OddOneOutPreset.errorChoseMember,
        ),
      );
    } else if (trial.asksWhy) {
      setState(() => _whyTrial = e.trialIndex);
    } else {
      _report(
        TrialAttempt(
          itemId: trial.itemId,
          correct: true,
          chosenOptionId: item.itemId,
        ),
      );
    }
  }

  void _tapReason(OddOneOutTrial trial, int index) {
    final e = widget.engine;
    if (!_answering) return;
    final right = index == trial.reasonIndex;
    if (e.modelPending) {
      if (right) unawaited(e.reportModelled(trial.itemId));
      return;
    }
    _report(
      TrialAttempt(
        itemId: trial.itemId,
        correct: right,
        chosenOptionId: trial.reasons[index].itemId,
        errorType: right ? null : OddOneOutPreset.errorWrongReason,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.engine.phase, _hints]),
    builder: (context, _) {
      final e = widget.engine;
      final trial = _trials[e.trialIndex % _trials.length];
      final asking = trial.asksWhy && _whyTrial == e.trialIndex;
      return asking ? _whyStep(context, trial) : _findStep(context, trial);
    },
  );

  ChildTargetState _stateOf({required bool right, required bool removed}) {
    final e = widget.engine;
    final effects = _hints.effects;
    return switch (right) {
      _ when removed => ChildTargetState.removed,
      true when e.phase.value == ActivityPhase.feedbackPositive =>
        ChildTargetState.correct,
      true when effects.model || e.modelPending => ChildTargetState.modelled,
      true when effects.focus => ChildTargetState.focused,
      _ => ChildTargetState.idle,
    };
  }

  /// Level 3 "fewer choices" [Suggestion]: remove items that belong, but
  /// keep at least two of them (an odd one needs a group); about half of
  /// them go. Returns the removed indexes and, when none can go, the one
  /// item that is dimmed instead.
  (Set<int>, int?) _reduced(OddOneOutTrial trial) {
    if (!_hints.effects.reduce) return (const {}, null);
    final n = trial.items.length;
    final members = [for (var k = 1; k < n; k++) (trial.oddIndex + k) % n];
    final count = math.min(n - 3, n ~/ 2);
    if (count <= 0) return (const {}, members.first);
    return (members.take(count).toSet(), null);
  }

  Widget _target({
    required Key key,
    required ChoiceItem item,
    required ChildTargetState state,
    required double size,
    VoidCallback? onTap,
    bool dimmed = false,
  }) {
    final target = ChildTarget(
      key: key,
      state: state,
      onTap: onTap,
      semanticLabel: item.label,
      child: SizedBox.square(
        dimension: size * 0.7,
        child: widget.picture(context, item, size * 0.7),
      ),
    );
    return dimmed ? Opacity(opacity: 0.4, child: target) : target;
  }

  Widget _findStep(BuildContext context, OddOneOutTrial trial) {
    final (removed, dimmed) = _reduced(trial);
    return PlayGrid(
      key: ValueKey('odd_one_out_find_${widget.engine.trialIndex}'),
      itemCount: trial.items.length,
      itemBuilder: (context, i, size) => _target(
        key: oddOneOutItemKey(i),
        item: trial.items[i],
        size: size,
        dimmed: i == dimmed,
        state: _stateOf(
          right: i == trial.oddIndex,
          removed: removed.contains(i),
        ),
        onTap: () => _tapItem(trial, i),
      ),
    );
  }

  Widget _whyStep(BuildContext context, OddOneOutTrial trial) => Row(
    key: ValueKey('odd_one_out_why_${widget.engine.trialIndex}'),
    spacing: BenaaSizes.childTargetGap,
    children: [
      // The odd item the child found, at the start edge, not tappable.
      Expanded(
        child: PlayGrid(
          itemCount: 1,
          itemBuilder: (context, _, size) => _target(
            key: const ValueKey('odd_one_out_found'),
            item: trial.odd,
            size: size,
            state: ChildTargetState.selected,
          ),
        ),
      ),
      Expanded(
        flex: 2,
        child: PlayGrid(
          itemCount: trial.reasons.length,
          itemBuilder: (context, i, size) => _target(
            key: oddOneOutReasonKey(i),
            item: trial.reasons[i],
            size: size,
            state: _stateOf(right: i == trial.reasonIndex, removed: false),
            onTap: () => _tapReason(trial, i),
          ),
        ),
      ),
    ],
  );
}
