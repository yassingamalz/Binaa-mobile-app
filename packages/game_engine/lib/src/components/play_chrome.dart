import 'dart:async';

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../hints.dart';
import '../lifecycle.dart';
import '../runner.dart';
import '../runner_view.dart';
import 'feedback.dart';
import 'hint_ui.dart';
import 'play_scope.dart';
import 'prompt_audio.dart';
import 'prompt_player.dart';

/// Prompt of the current trial, resolved by the host from the activity's
/// content for the child's locale.
typedef PromptResolver = PromptSpec Function(ActivityRunner runner);

/// Shared play chrome around an engine's play area (BK-054), for
/// [ActivityRunnerView.chromeBuilder]:
///
/// - a control column at the start edge with the prompt player and its
///   always-visible replay button (FR-CM-06, NFR-A11Y-08) and the hint
///   button (FR-CM-07);
/// - a status strip under the play area for the hint cue, the positive
///   feedback and the neutral "try again" (FR-CM-08). The strip keeps its
///   height in every phase, so nothing jumps (low stimulation).
///
/// Leaving feedback is done here ([ActivityRunner.proceed]); engines that
/// use this chrome only show the state of their targets. Hint level 1
/// replays the prompt automatically.
class PlayChrome extends StatefulWidget {
  /// Creates the chrome.
  const PlayChrome({
    super.key,
    required this.runner,
    required this.playArea,
    required this.prompt,
    this.reinforcement = const PlayReinforcement(),
    this.autoContinueAfter,
  });

  /// Runner shown.
  final ActivityRunner runner;

  /// The preset's play area.
  final Widget playArea;

  /// Prompt of the current trial.
  final PromptResolver prompt;

  /// Reinforcement setting of the activity.
  final PlayReinforcement reinforcement;

  /// Optional automatic continue after feedback.
  final Duration? autoContinueAfter;

  /// Height of the status strip (a child button plus padding).
  static const double stripHeight =
      BenaaSizes.childTouchTarget + BenaaSpacing.lg;

  @override
  State<PlayChrome> createState() => _PlayChromeState();
}

class _PlayChromeState extends State<PlayChrome> {
  late HintTracker _hints;
  final PromptPlayerController _prompt = PromptPlayerController();
  HintStep? _lastStep;

  @override
  void initState() {
    super.initState();
    _attach();
  }

  void _attach() {
    _hints = HintTracker.forRunner(widget.runner)..addListener(_onHint);
  }

  @override
  void didUpdateWidget(PlayChrome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.runner != widget.runner) {
      _hints
        ..removeListener(_onHint)
        ..dispose();
      _attach();
    }
  }

  void _onHint() {
    final step = widget.runner.currentHint;
    if (step != null && !identical(step, _lastStep)) {
      if (step.level == HintLevel.replay) _prompt.replay();
    }
    _lastStep = step;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _hints
      ..removeListener(_onHint)
      ..dispose();
    _prompt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.runner;
    final phase = r.phase;
    final hintsOn = r.activity.hints.enabled;
    final step = r.currentHint;
    return Padding(
      padding: const EdgeInsets.all(BenaaSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BenaaSpacing.lg,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: BenaaSpacing.md,
            children: [
              PromptPlayer(prompt: widget.prompt(r), controller: _prompt),
              if (hintsOn)
                HintButton(
                  available: _hints.hasNext && hintAllowedIn(phase),
                  onPressed: () => unawaited(r.requestHint()),
                ),
            ],
          ),
          Expanded(
            child: Column(
              spacing: BenaaSpacing.sm,
              children: [
                Expanded(child: widget.playArea),
                SizedBox(
                  height: PlayChrome.stripHeight,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: PlayMotion.change(context),
                      child: _status(context, phase, step),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _status(BuildContext context, ActivityPhase phase, HintStep? step) {
    final r = widget.runner;
    void proceed() => unawaited(r.proceed());
    switch (phase) {
      case ActivityPhase.hint when step != null:
        return HintCue(key: ValueKey('hint_$step'), step: step);
      case ActivityPhase.feedbackPositive:
        return PlayFeedback(
          key: ValueKey('positive_${r.trialIndex}'),
          kind: PlayFeedbackKind.positive,
          reinforcement: widget.reinforcement,
          autoContinueAfter: widget.autoContinueAfter,
          onContinue: proceed,
        );
      case ActivityPhase.feedbackTryAgain:
        return PlayFeedback(
          key: ValueKey('try_again_${r.trialIndex}_${r.trials.length}'),
          kind: PlayFeedbackKind.tryAgain,
          reinforcement: widget.reinforcement,
          autoContinueAfter: widget.autoContinueAfter,
          onContinue: proceed,
        );
      case ActivityPhase.timeout:
        return ContinueButton(
          label: AppLocalizations.of(context).playContinueLabel,
          icon: Icons.arrow_forward_rounded,
          onPressed: proceed,
        );
      default:
        return const SizedBox.shrink(key: ValueKey('status_empty'));
    }
  }
}

/// An [ActivityChromeBuilder] with [PlayChrome] inside a [PlayScope]
/// (audio and sound settings for the chrome and the play area).
ActivityChromeBuilder playChromeBuilder({
  required PromptResolver prompt,
  PromptAudio audio = const SilentPromptAudio(),
  PlaySoundSettings sound = const PlaySoundSettings(),
  PlayReinforcement reinforcement = const PlayReinforcement(),
  Duration? autoContinueAfter,
}) =>
    (context, runner, playArea) => PlayScope(
      audio: audio,
      sound: sound,
      child: PlayChrome(
        runner: runner,
        playArea: playArea,
        prompt: prompt,
        reinforcement: reinforcement,
        autoContinueAfter: autoContinueAfter,
      ),
    );
