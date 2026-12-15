import 'dart:async';

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'hint_ui.dart';
import 'play_scope.dart';
import 'prompt_audio.dart';

/// Kind of feedback after an attempt.
enum PlayFeedbackKind {
  /// Correct answer: short reinforcement (`feedback_positive`).
  positive,

  /// Wrong answer: neutral "let's try again", same trial stays open
  /// (`feedback_try_again`; FR-CM-08, NFR-SAFE-02).
  tryAgain,
}

/// Reinforcement choice of an activity (docs/04 2.2 `reinforcement`).
/// The modes can only reduce it: low stimulation and reduced motion turn
/// off movement, low stimulation softens the sound (NFR-A11Y-06, -07).
@immutable
class PlayReinforcement {
  /// Creates a choice; star, animation and sound on by default.
  const PlayReinforcement({
    this.star = true,
    this.animation = true,
    this.sound = true,
  });

  /// Show a star with positive feedback (never taken away).
  final bool star;

  /// Animate the star (standard mode only).
  final bool animation;

  /// Play the feedback cue (if effects sound is on).
  final bool sound;
}

/// Feedback and reinforcement after an attempt (docs/04 5.2): plays the
/// cue once, shows a calm card with child words and a large continue
/// button. There is no punishment: no red, no cross, no buzzer, nothing
/// is taken away (FR-CM-08, NFR-SAFE-02).
///
/// [onContinue] is called by the button, or after [autoContinueAfter]
/// if set (the engine then calls `EngineContext.proceed`).
class PlayFeedback extends StatefulWidget {
  /// Creates the feedback.
  const PlayFeedback({
    super.key,
    required this.kind,
    required this.onContinue,
    this.reinforcement = const PlayReinforcement(),
    this.autoContinueAfter,
  });

  /// Positive or try again.
  final PlayFeedbackKind kind;

  /// Leaves the feedback.
  final VoidCallback onContinue;

  /// Reinforcement setting of the activity.
  final PlayReinforcement reinforcement;

  /// Optional automatic continue; null: wait for the button.
  final Duration? autoContinueAfter;

  @override
  State<PlayFeedback> createState() => _PlayFeedbackState();
}

class _PlayFeedbackState extends State<PlayFeedback> {
  bool _cuePlayed = false;
  bool _done = false;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cuePlayed) return;
    _cuePlayed = true;
    final sound = PlayScope.soundOf(context);
    if (widget.reinforcement.sound && sound.effects) {
      final cue = widget.kind == PlayFeedbackKind.positive
          ? FeedbackCue.positive
          : FeedbackCue.tryAgain;
      unawaited(
        PlayScope.audioOf(context)
            .playCue(cue, volume: sound.volume, soft: PlayMotion.soft(context))
            .catchError((Object _) {}),
      );
    }
    final after = widget.autoContinueAfter;
    if (after != null) _timer = Timer(after, _continue);
  }

  void _continue() {
    if (_done || !mounted) return;
    _done = true;
    _timer?.cancel();
    widget.onContinue();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final positive = widget.kind == PlayFeedbackKind.positive;
    final Widget leading;
    if (positive && widget.reinforcement.star) {
      leading = _Star(animate: widget.reinforcement.animation);
    } else {
      leading = PlayCueIcon(
        icon: positive ? Icons.thumb_up_rounded : Icons.refresh_rounded,
        color: t.onPrimary,
        fill: t.primary,
      );
    }
    return Semantics(
      liveRegion: true,
      child: PlayCueCard(
        key: ValueKey(
          positive ? 'play_feedback_positive' : 'play_feedback_try_again',
        ),
        leading: leading,
        text: positive ? l10n.playFeedbackCorrect : l10n.playFeedbackTryAgain,
        trailing: ContinueButton(
          label: positive ? l10n.playContinueLabel : l10n.playTryAgainButton,
          icon: positive ? Icons.arrow_forward_rounded : Icons.replay_rounded,
          mirror: positive,
          onPressed: _continue,
        ),
      ),
    );
  }
}

class _Star extends StatelessWidget {
  const _Star({required this.animate});

  final bool animate;

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    final star = Icon(
      Icons.star_rounded,
      key: const ValueKey('play_feedback_star'),
      size: BenaaSizes.childTouchTarget,
      color: t.star,
    );
    if (!animate || !PlayMotion.celebration(context)) return star;
    // One short pop, no loop (docs/10 section 8).
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: BenaaMotion.long,
      curve: Curves.elasticOut,
      builder: (context, v, child) => Transform.scale(scale: v, child: child),
      child: star,
    );
  }
}

/// Large pill button that leaves feedback (≥ 64 dp high for the child).
/// The arrow follows the reading direction when [mirror] is set.
class ContinueButton extends StatelessWidget {
  /// Creates the button.
  const ContinueButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.mirror = true,
  });

  /// Label (ARB).
  final String label;

  /// Icon after the label.
  final IconData icon;

  /// Mirror the icon in right-to-left locales.
  final bool mirror;

  /// Action.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    final hc = t.mode == BenaaThemeMode.highContrast;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        key: const ValueKey('play_continue_button'),
        color: t.primary,
        shape: StadiumBorder(
          side: hc
              ? BorderSide(color: t.outlineStrong, width: t.outlineWidth)
              : BorderSide.none,
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: BenaaSizes.childTouchTarget,
              minWidth: BenaaSizes.childTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: BenaaSpacing.lg,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: BenaaSpacing.sm,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: t.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Icon(
                    icon,
                    size: BenaaSizes.iconChild,
                    color: t.onPrimary,
                    textDirection: mirror ? null : TextDirection.ltr,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
