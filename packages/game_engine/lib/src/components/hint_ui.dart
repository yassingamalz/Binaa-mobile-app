import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../contract.dart';
import '../hints.dart';
import '../lifecycle.dart';
import '../runner.dart';
import 'play_scope.dart';

/// What the hint steps shown so far in the current trial ask the play area
/// to do (docs/04 2.7). Effects add up: after "fewer choices" the removed
/// distractors stay away for the rest of the trial.
@immutable
class HintEffects {
  /// Creates effects.
  const HintEffects({
    this.replay = false,
    this.focus = false,
    this.reduce = false,
    this.model = false,
  });

  /// No hint shown in this trial.
  static const HintEffects none = HintEffects();

  /// Level 1: the prompt audio was replayed.
  final bool replay;

  /// Level 2: highlight the correct area or option.
  final bool focus;

  /// Level 3: remove some distractors.
  final bool reduce;

  /// Level 4: show the answer, then let the child do it.
  final bool model;

  /// Effects of a set of shown levels.
  factory HintEffects.ofLevels(Iterable<int> levels) {
    final s = levels.toSet();
    return HintEffects(
      replay: s.contains(HintLevel.replay),
      focus: s.contains(HintLevel.focus),
      reduce: s.contains(HintLevel.reduce),
      model: s.contains(HintLevel.model),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HintEffects &&
      other.replay == replay &&
      other.focus == focus &&
      other.reduce == reduce &&
      other.model == model;

  @override
  int get hashCode => Object.hash(replay, focus, reduce, model);
}

/// Follows the hint steps of the current trial so the hint button knows
/// whether a step is left and the play area keeps the effects of earlier
/// steps (the runner only exposes the step shown now).
///
/// Listen to [listenable] (the runner, or `EngineContext.phase`); steps
/// shown while nobody listens are not seen.
class HintTracker extends ChangeNotifier {
  /// Creates a tracker reading the current hint and trial from callbacks.
  HintTracker({
    required this.config,
    required Listenable listenable,
    required HintStep? Function() currentHint,
    required int Function() trialIndex,
  }) : _source = listenable,
       _readHint = currentHint,
       _readTrial = trialIndex {
    _trial = trialIndex();
    _source.addListener(_update);
    _update();
  }

  /// Tracker for a runner (host chrome).
  factory HintTracker.forRunner(ActivityRunner runner) => HintTracker(
    config: runner.activity.hints,
    listenable: runner,
    currentHint: () => runner.currentHint,
    trialIndex: () => runner.trialIndex,
  );

  /// Tracker for an engine's play area.
  factory HintTracker.forEngine(EngineContext context, HintConfig config) =>
      HintTracker(
        config: config,
        listenable: context.phase,
        currentHint: () => context.currentHint,
        trialIndex: () => context.trialIndex,
      );

  /// Hint configuration of the activity.
  final HintConfig config;

  final Listenable _source;
  final HintStep? Function() _readHint;
  final int Function() _readTrial;
  final List<HintStep> _steps = [];
  late int _trial;
  HintStep? _last;

  /// Steps shown in the current trial, in order.
  List<HintStep> get steps => List.unmodifiable(_steps);

  /// True if hints are on and a step is left in this trial.
  bool get hasNext => config.enabled && _steps.length < config.levels.length;

  /// Combined effects of this trial's steps.
  HintEffects get effects => HintEffects.ofLevels(_steps.map((s) => s.level));

  void _update() {
    var changed = false;
    final trial = _readTrial();
    if (trial != _trial) {
      _trial = trial;
      _steps.clear();
      _last = null;
      changed = true;
    }
    final step = _readHint();
    if (step != null && !identical(step, _last)) {
      _steps.add(step);
      changed = true;
    }
    _last = step;
    if (changed) notifyListeners();
  }

  @override
  void dispose() {
    _source.removeListener(_update);
    super.dispose();
  }
}

/// Icon of a hint ladder level.
IconData hintLevelIcon(int level) => switch (level) {
  HintLevel.replay => Icons.volume_up_rounded,
  HintLevel.focus => Icons.visibility_rounded,
  HintLevel.reduce => Icons.filter_alt_rounded,
  _ => Icons.pan_tool_alt_rounded,
};

/// Child words for a hint ladder level (ARB).
String hintLevelText(AppLocalizations l10n, int level) => switch (level) {
  HintLevel.replay => l10n.playHintListen,
  HintLevel.focus => l10n.playHintLook,
  HintLevel.reduce => l10n.playHintFewer,
  _ => l10n.playHintWatch,
};

/// Hint button of the play chrome (FR-CM-07; docs/04 2.4 "hint button
/// always visible if hints are enabled"). When the ladder is used up it
/// stays in place, quieter, so the layout does not jump.
class HintButton extends StatelessWidget {
  /// Creates the button.
  const HintButton({super.key, required this.onPressed, this.available = true});

  /// Asks for the next hint step.
  final VoidCallback onPressed;

  /// A step is left.
  final bool available;

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    final label = AppLocalizations.of(context).playHintLabel;
    const size = BenaaSizes.childTouchTarget;
    return Semantics(
      button: true,
      enabled: available,
      label: label,
      excludeSemantics: true,
      child: AnimatedOpacity(
        duration: PlayMotion.change(context),
        opacity: available ? 1 : 0.5,
        child: Material(
          key: const ValueKey('play_hint_button'),
          color: available ? t.tertiary : t.surfaceCard,
          shape: CircleBorder(
            side: BorderSide(
              color: available && t.mode != BenaaThemeMode.highContrast
                  ? t.tertiary
                  : t.outlineStrong,
              width: t.outlineWidth,
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: available ? onPressed : null,
            child: SizedBox.square(
              dimension: size,
              child: Icon(
                Icons.lightbulb_rounded,
                size: BenaaSizes.iconChild,
                color: available ? t.onTertiary : t.inkMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows the current hint step: its icon and child words (read aloud by
/// the host's audio, never needed for play).
class HintCue extends StatelessWidget {
  /// Creates the cue for [step].
  const HintCue({super.key, required this.step});

  /// Step shown now.
  final HintStep step;

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    return PlayCueCard(
      key: ValueKey('play_hint_cue_${step.level}'),
      leading: PlayCueIcon(
        icon: hintLevelIcon(step.level),
        color: t.onTertiary,
        fill: t.tertiary,
      ),
      text: hintLevelText(l10n, step.level),
    );
  }
}

/// Round icon at the start of a [PlayCueCard].
class PlayCueIcon extends StatelessWidget {
  /// Creates the icon.
  const PlayCueIcon({
    super.key,
    required this.icon,
    required this.color,
    required this.fill,
  });

  /// Icon.
  final IconData icon;

  /// Icon colour.
  final Color color;

  /// Circle colour.
  final Color fill;

  @override
  Widget build(BuildContext context) => Container(
    width: BenaaSizes.minTouchTarget,
    height: BenaaSizes.minTouchTarget,
    decoration: BoxDecoration(shape: BoxShape.circle, color: fill),
    child: Icon(icon, size: BenaaSizes.iconChild, color: color),
  );
}

/// Card used for hint and feedback cues: [leading] visual, one line of
/// child words, optional [trailing] action. Follows the mode tokens.
class PlayCueCard extends StatelessWidget {
  /// Creates the card.
  const PlayCueCard({
    super.key,
    required this.leading,
    required this.text,
    this.trailing,
  });

  /// Icon or picture at the start edge.
  final Widget leading;

  /// Child words (from ARB).
  final String text;

  /// Optional action at the end edge.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: BenaaSpacing.md,
        vertical: BenaaSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(BenaaRadius.xl),
        border: Border.all(color: t.outlineStrong, width: t.outlineWidth),
        boxShadow: t.cardShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: BenaaSpacing.md,
        children: [
          leading,
          Flexible(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.visible,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: t.ink, fontWeight: FontWeight.w700),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// True in the phases where the child can ask for a hint.
bool hintAllowedIn(ActivityPhase phase) =>
    phase == ActivityPhase.play || phase == ActivityPhase.hint;
