import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

import 'motor_access.dart';

/// How an answer card looks (references C05_01, C05_01b).
enum AnswerCardState {
  /// White card, open for a tap.
  normal,

  /// The right answer: green ring, light green fill and a tick badge on
  /// the top end corner (the tick says it without colour too).
  correct,

  /// Chosen by the last wrong attempt: a calm ring and one soft wobble.
  /// Never red, never a cross (catalog §2.4).
  tryAgain,

  /// Faded by a hint (level 2); still tappable.
  dimmed,

  /// Removed by a hint (level 3): invisible, keeps its place.
  hidden,

  /// The answer the engine shows (level 4): a gently pulsing glow.
  modelled,
}

/// A big square answer card for choice and matching engines (BK-054).
/// Target at least 64 dp (CLAUDE.md §9 [Suggestion]).
class AnswerCard extends StatefulWidget {
  const AnswerCard({
    super.key,
    required this.size,
    required this.state,
    required this.semanticLabel,
    required this.onTap,
    required this.child,
  });

  final double size;
  final AnswerCardState state;

  /// Name read by screen readers (the item's name).
  final String semanticLabel;
  final VoidCallback? onTap;
  final Widget child;

  @override
  State<AnswerCard> createState() => _AnswerCardState();
}

class _AnswerCardState extends State<AnswerCard> with TickerProviderStateMixin {
  late final AnimationController _wobble = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _pressed = false;

  bool _synced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_synced) {
      _synced = true;
      _sync(null);
    }
  }

  @override
  void didUpdateWidget(AnswerCard old) {
    super.didUpdateWidget(old);
    _sync(old.state);
  }

  void _sync(AnswerCardState? previous) {
    final motion = BenaaTokens.of(context).idleAnimations;
    if (widget.state == AnswerCardState.tryAgain &&
        previous != AnswerCardState.tryAgain &&
        motion) {
      _wobble.forward(from: 0);
    }
    if (widget.state == AnswerCardState.modelled && motion) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else if (_pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _wobble.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final palette = BenaaPlayPalette.of(tokens);
    final s = widget.size;
    final state = widget.state;
    final radius = s * 0.17;
    final hc = palette.outline != null;

    final Color border;
    final double borderWidth;
    final Color fill;
    switch (state) {
      case AnswerCardState.correct:
        border = palette.correctBorder;
        borderWidth = math.max(3, s * (hc ? 0.04 : 0.028));
        fill = palette.correctFill;
      case AnswerCardState.tryAgain:
        border = palette.tryAgainBorder;
        borderWidth = math.max(2, s * 0.022);
        fill = palette.cardFill;
      case AnswerCardState.modelled:
        border = palette.hintGlow;
        borderWidth = math.max(3, s * 0.03);
        fill = palette.cardFill;
      default:
        border = palette.cardBorder;
        borderWidth = math.max(hc ? 2 : 1.5, s * (hc ? 0.016 : 0.012));
        fill = palette.cardFill;
    }

    Widget card = AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final glow = state == AnswerCardState.modelled && !hc
            ? [
                BoxShadow(
                  color: palette.hintGlow.withValues(
                    alpha: 0.35 + 0.35 * _pulse.value,
                  ),
                  blurRadius: s * (0.08 + 0.08 * _pulse.value),
                  spreadRadius: s * 0.01,
                ),
              ]
            : state == AnswerCardState.correct && !hc
            ? [
                BoxShadow(
                  color: palette.correctBorder.withValues(alpha: 0.45),
                  blurRadius: s * 0.08,
                ),
              ]
            : [
                if (palette.cardShadow.a > 0)
                  BoxShadow(
                    color: palette.cardShadow,
                    blurRadius: s * 0.09,
                    offset: Offset(0, s * 0.03),
                  ),
              ];
        return Container(
          width: s,
          height: s,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: border, width: borderWidth),
            boxShadow: glow,
          ),
          alignment: Alignment.center,
          child: child,
        );
      },
      child: Padding(padding: EdgeInsets.all(s * 0.13), child: widget.child),
    );

    if (state == AnswerCardState.correct) {
      final badge = s * 0.24;
      card = Stack(
        clipBehavior: Clip.none,
        children: [
          card,
          PositionedDirectional(
            top: -badge * 0.3,
            end: -badge * 0.3,
            child: Container(
              key: const Key('answerCorrectBadge'),
              width: badge,
              height: badge,
              decoration: BoxDecoration(
                color: palette.correctBadge,
                shape: BoxShape.circle,
                border: Border.all(
                  color: palette.cardFill,
                  width: math.max(2, badge * 0.09),
                ),
              ),
              child: Icon(
                Icons.check_rounded,
                color: palette.correctBadgeIcon,
                size: badge * 0.66,
              ),
            ),
          ),
        ],
      );
    }

    card = AnimatedBuilder(
      animation: _wobble,
      builder: (context, child) {
        final t = _wobble.value;
        final dx = math.sin(t * math.pi * 3) * (1 - t) * s * 0.04;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: card,
    );

    final opacity = switch (state) {
      AnswerCardState.dimmed => palette.dimmedOpacity,
      AnswerCardState.hidden => 0.0,
      _ => 1.0,
    };
    final enabled = widget.onTap != null && state != AnswerCardState.hidden;

    // Switch access (BK-094): the highlight reaches every open card.
    return ScanTarget(
      onActivate: enabled ? widget.onTap : null,
      borderRadius: BorderRadius.circular(radius),
      child: _semantics(enabled, state, opacity, card),
    );
  }

  Widget _semantics(
    bool enabled,
    AnswerCardState state,
    double opacity,
    Widget card,
  ) {
    return Semantics(
      button: enabled,
      enabled: enabled,
      selected: state == AnswerCardState.correct,
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: AnimatedOpacity(
        opacity: opacity,
        duration: BenaaMotion.medium,
        child: IgnorePointer(
          ignoring: !enabled,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapCancel: () => setState(() => _pressed = false),
            onTapUp: (_) => setState(() => _pressed = false),
            onTap: widget.onTap,
            child: AnimatedScale(
              scale: _pressed ? 0.95 : 1,
              duration: const Duration(milliseconds: 90),
              child: card,
            ),
          ),
        ),
      ),
    );
  }
}
