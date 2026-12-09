import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Progress of the activity as dots on a white pill (reference C05_01):
/// the done dots fill from the start edge (right in Arabic). Shows only
/// how far the child is, never a score.
class ProgressDots extends StatelessWidget {
  const ProgressDots({
    super.key,
    required this.total,
    required this.done,
    required this.dotSize,
    required this.semanticLabel,
  });

  final int total;
  final int done;
  final double dotSize;

  /// E.g. "Question 3 of 10".
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = BenaaPlayPalette.of(BenaaTokens.of(context));
    final gap = dotSize * 0.36;
    final outline = palette.outline;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: dotSize * 0.55,
          vertical: dotSize * 0.32,
        ),
        decoration: BoxDecoration(
          color: palette.dotsTrack,
          borderRadius: BorderRadius.circular(dotSize),
          border: outline == null ? null : Border.all(color: outline, width: 2),
          boxShadow: [
            if (palette.promptShadow.a > 0)
              BoxShadow(color: palette.promptShadow, blurRadius: dotSize * 0.6),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < total; i++) ...[
              if (i > 0) SizedBox(width: gap),
              AnimatedContainer(
                key: Key('progressDot_$i'),
                duration: BenaaMotion.medium,
                width: dotSize,
                height: dotSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < done ? palette.dotDone : palette.dotTodo,
                  border: outline == null
                      ? null
                      : Border.all(color: outline, width: 2),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The instruction pill with the always-visible replay button on its
/// start side (reference C05_01; FR-CM-06, NFR-A11Y-08), with soft rays
/// around it in standard mode.
class PromptBar extends StatelessWidget {
  const PromptBar({
    super.key,
    required this.text,
    required this.onReplay,
    required this.replayLabel,
    required this.height,
    required this.textStyle,
    this.maxWidth = double.infinity,
  });

  final String text;
  final VoidCallback onReplay;

  /// Screen-reader name of the replay button.
  final String replayLabel;
  final double height;
  final TextStyle textStyle;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final palette = BenaaPlayPalette.of(BenaaTokens.of(context));
    final button = height * 1.12;
    final outline = palette.outline;
    final pill = Container(
      key: const Key('promptText'),
      height: height,
      constraints: BoxConstraints(minWidth: height * 3),
      padding: EdgeInsetsDirectional.only(
        start: button * 0.62,
        end: height * 0.55,
      ),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.promptFill,
        borderRadius: BorderRadius.circular(height / 2),
        border: outline == null ? null : Border.all(color: outline, width: 2),
        boxShadow: [
          if (palette.promptShadow.a > 0)
            BoxShadow(
              color: palette.promptShadow,
              blurRadius: height * 0.3,
              offset: Offset(0, height * 0.06),
            ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          maxLines: 1,
          style: textStyle.copyWith(color: palette.promptText),
        ),
      ),
    );
    final speaker = Semantics(
      button: true,
      label: replayLabel,
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('promptReplay'),
        behavior: HitTestBehavior.opaque,
        onTap: onReplay,
        child: Container(
          width: button,
          height: button,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [palette.speakerTop, palette.speakerBottom],
            ),
            border: Border.all(
              color: outline ?? palette.promptFill,
              width: math.max(2, button * 0.06),
            ),
            boxShadow: [
              if (palette.promptShadow.a > 0)
                BoxShadow(
                  color: palette.promptShadow,
                  blurRadius: button * 0.2,
                ),
            ],
          ),
          child: Icon(
            Icons.volume_up_rounded,
            color: palette.speakerIcon,
            size: button * 0.54,
            // A speaker faces the reading direction.
            textDirection: Directionality.of(context),
          ),
        ),
      ),
    );
    final row = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Stack(
        alignment: AlignmentDirectional.centerStart,
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.only(start: button * 0.5),
            child: pill,
          ),
          speaker,
        ],
      ),
    );
    if (palette.rays.a == 0) return row;
    return CustomPaint(painter: _RaysPainter(palette.rays, height), child: row);
  }
}

/// Three short strokes beyond each end (the "sound" rays of C05_01).
class _RaysPainter extends CustomPainter {
  _RaysPainter(this.color, this.unit);
  final Color color;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = unit * 0.09
      ..strokeCap = StrokeCap.round;
    // A small sunburst beyond each end of the bar, centred inside the
    // end so the strokes fan outwards.
    for (final side in [-1.0, 1.0]) {
      final center = Offset(
        side < 0 ? unit * 0.45 : size.width - unit * 0.45,
        size.height / 2,
      );
      for (final angle in [-0.75, -0.35, 0.05]) {
        final a = side < 0 ? math.pi - angle : angle;
        final dir = Offset(math.cos(a), math.sin(a) - 0.55);
        final unitDir = dir / dir.distance;
        canvas.drawLine(
          center + unitDir * unit * 0.78,
          center + unitDir * unit * 1.02,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) =>
      old.color != color || old.unit != unit;
}

/// Kind of feedback banner.
enum FeedbackKind { praise, tryAgain }

/// Banner under the cards: «أحسنت!» in a green pill with stars (reference
/// C05_01b), or a calm white "try again" pill. No buzzer, no red, no
/// cross (catalog §2.4).
class FeedbackBanner extends StatelessWidget {
  const FeedbackBanner({
    super.key,
    required this.kind,
    required this.text,
    required this.height,
    required this.textStyle,
  });

  final FeedbackKind kind;
  final String text;
  final double height;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final palette = BenaaPlayPalette.of(tokens);
    final praise = kind == FeedbackKind.praise;
    final outline = palette.outline;
    final pill = Container(
      key: Key(praise ? 'feedbackPraise' : 'feedbackTryAgain'),
      height: height,
      constraints: BoxConstraints(minWidth: height * 3.2),
      padding: EdgeInsets.symmetric(horizontal: height * 0.7),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: praise
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [palette.praiseTop, palette.praiseBottom],
              )
            : null,
        color: praise ? null : palette.tryAgainFill,
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(
          color:
              outline ?? (praise ? palette.cardFill : palette.tryAgainBorder),
          width: math.max(2, height * 0.05),
        ),
        boxShadow: [
          if (palette.promptShadow.a > 0)
            BoxShadow(color: palette.promptShadow, blurRadius: height * 0.3),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          maxLines: 1,
          style: textStyle.copyWith(
            color: praise ? palette.praiseText : palette.tryAgainText,
          ),
        ),
      ),
    );
    final stars = praise && tokens.celebrationEffects;
    return Semantics(
      liveRegion: true,
      label: text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (stars) _Stars(size: height, color: palette.star),
          if (stars) SizedBox(width: height * 0.3),
          pill,
          if (stars) SizedBox(width: height * 0.3),
          if (stars) _Stars(size: height, color: palette.star, flip: true),
        ],
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.size, required this.color, this.flip = false});
  final double size;
  final Color color;
  final bool flip;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.1,
      height: size,
      child: Stack(
        children: [
          Positioned(
            left: flip ? 0 : size * 0.3,
            top: 0,
            child: Icon(Icons.star_rounded, color: color, size: size * 0.8),
          ),
          Positioned(
            left: flip ? size * 0.62 : 0,
            bottom: 0,
            child: Icon(Icons.star_rounded, color: color, size: size * 0.45),
          ),
        ],
      ),
    );
  }
}
