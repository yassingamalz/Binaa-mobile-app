import 'dart:async';

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'play_scope.dart';

/// What the prompt player shows and says for one trial (docs/04 2.2
/// `instructions`, `prompts`). Text and audio come from the activity's
/// content for the child's locale, never from the engine.
@immutable
class PromptSpec {
  /// Creates a prompt. [id] changes when the prompt changes (e.g. the
  /// item ID); a new [id] autoplays again.
  const PromptSpec({
    required this.id,
    this.audioAsset,
    this.text,
    this.picture,
    this.autoplay = true,
  });

  /// Identity of the prompt (trial item or instruction key).
  final String id;

  /// Audio file of the instruction or item sound (NFR-A11Y-08).
  final String? audioAsset;

  /// Optional text for adults and early readers (`prompts.visual`); the
  /// child never has to read it.
  final String? text;

  /// Optional picture shown with the prompt (e.g. "find this one").
  final Widget? picture;

  /// Play the audio automatically (`prompts.auditory.autoplayInstruction`,
  /// FR-CM-06).
  final bool autoplay;
}

/// Lets the host or the hint ladder (level 1 "replay") replay the prompt.
class PromptPlayerController extends ChangeNotifier {
  int _requests = 0;

  /// Number of replay requests so far.
  int get replayRequests => _requests;

  /// Plays the prompt again.
  void replay() {
    _requests++;
    notifyListeners();
  }
}

/// Prompt player (docs/04 5.2): plays the prompt audio automatically,
/// shows the optional picture and text, and an always-visible
/// [ReplayButton] (FR-CM-06, NFR-A11Y-08).
///
/// Audio goes through [PlayScope]; with speech off nothing plays but the
/// replay control stays (the adult can turn sound on).
class PromptPlayer extends StatefulWidget {
  /// Creates the player.
  const PromptPlayer({
    super.key,
    required this.prompt,
    this.controller,
    this.axis = Axis.vertical,
  });

  /// Current prompt.
  final PromptSpec prompt;

  /// Optional controller for replays from outside (hint level 1).
  final PromptPlayerController? controller;

  /// Layout of picture, text and replay button.
  final Axis axis;

  @override
  State<PromptPlayer> createState() => _PromptPlayerState();
}

class _PromptPlayerState extends State<PromptPlayer> {
  String? _autoplayedId;

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_play);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeAutoplay();
  }

  @override
  void didUpdateWidget(PromptPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_play);
      widget.controller?.addListener(_play);
    }
    _maybeAutoplay();
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_play);
    super.dispose();
  }

  void _maybeAutoplay() {
    final p = widget.prompt;
    if (_autoplayedId == p.id) return;
    _autoplayedId = p.id;
    if (p.autoplay) _play();
  }

  void _play() {
    final asset = widget.prompt.audioAsset;
    if (asset == null || !mounted) return;
    final sound = PlayScope.soundOf(context);
    if (!sound.speech) return;
    // Audio errors are never shown to the child.
    unawaited(
      PlayScope.audioOf(context)
          .playPrompt(asset, volume: sound.volume)
          .catchError((Object _) {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    final p = widget.prompt;
    final children = <Widget>[
      if (p.picture != null)
        Container(
          key: const ValueKey('prompt_picture'),
          width: BenaaSizes.replayButton,
          height: BenaaSizes.replayButton,
          padding: const EdgeInsets.all(BenaaSpacing.sm),
          decoration: BoxDecoration(
            color: t.surfaceCard,
            borderRadius: BorderRadius.circular(BenaaRadius.md),
            border: Border.all(color: t.outlineStrong, width: t.outlineWidth),
          ),
          child: FittedBox(child: p.picture),
        ),
      if (p.text != null)
        Flexible(
          child: Text(
            p.text!,
            key: const ValueKey('prompt_text'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: t.ink),
          ),
        ),
      ReplayButton(onPressed: _play),
    ];
    return Flex(
      direction: widget.axis,
      mainAxisSize: MainAxisSize.min,
      spacing: BenaaSpacing.sm,
      children: children,
    );
  }
}

/// Large, always-visible audio replay control (72 dp circle, `primary`,
/// speaker icon; docs/10 section 7, NFR-A11Y-08).
class ReplayButton extends StatelessWidget {
  /// Creates the button.
  const ReplayButton({super.key, required this.onPressed, this.highlight});

  /// Replays the prompt.
  final VoidCallback onPressed;

  /// Emphasis while hint level 1 ("listen again") is shown.
  final bool? highlight;

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    final label = AppLocalizations.of(context).playReplayLabel;
    final on = highlight ?? false;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: AnimatedContainer(
          key: const ValueKey('play_replay_button'),
          duration: PlayMotion.change(context),
          width: BenaaSizes.replayButton,
          height: BenaaSizes.replayButton,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: t.primary,
            border: on
                ? Border.all(color: t.focus, width: t.focusWidth + 1)
                : t.mode == BenaaThemeMode.highContrast
                ? Border.all(color: t.outlineStrong, width: t.outlineWidth)
                : null,
            boxShadow: t.buttonShadow,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: Icon(
                Icons.volume_up_rounded,
                size: BenaaSizes.replayButton / 2,
                color: t.onPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
