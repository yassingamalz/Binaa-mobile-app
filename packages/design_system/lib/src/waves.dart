import 'package:material_ui/material_ui.dart';

import 'effects.dart';
import 'tokens.dart';

/// Decorative soft waves drawn from the gradient tokens (references
/// BK-032_01, _03, _05), so no background image is needed.
///
/// The waves follow the text direction: [AlignmentDirectional] start / end
/// corners swap in RTL. Purely decorative: excluded from semantics.
///
/// Follows [BinaaTokens]: in low-stimulation and high-contrast mode
/// (`decorativeWaves == false`) only the flat background is painted.
class BinaaWaveBackground extends StatelessWidget {
  const BinaaWaveBackground({super.key, this.child, this.strong = true});

  /// Content painted above the waves.
  final Widget? child;

  /// Strong waves (welcome) or lighter waves (child screens, less visual
  /// noise).
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    if (!tokens.decorativeWaves) {
      return DecoratedBox(
        decoration: BoxDecoration(gradient: tokens.backgroundGradient),
        child: child,
      );
    }
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: BinaaGradients.background),
      child: CustomPaint(
        painter: _WavePainter(mirror: rtl, strong: strong),
        child: child,
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({required this.mirror, required this.strong});

  /// When true (RTL), the "end" corner is on the left.
  final bool mirror;
  final bool strong;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    if (mirror) {
      // Draw for LTR, then mirror horizontally for RTL.
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final unit = size.shortestSide;
    final w = size.width;
    final h = size.height;

    // Faint lilac wave behind the content, top end corner.
    final lilac = Path()
      ..moveTo(w * 0.55, 0)
      ..quadraticBezierTo(w * 0.62, unit * 0.32, w, unit * 0.42)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(
      lilac,
      Paint()
        ..shader = BinaaGradients.waveLilac.createShader(lilac.getBounds()),
    );

    final reach = strong ? 1.0 : 0.6;

    // Top end corner: orange under purple.
    final topOrange = Path()
      ..moveTo(w - unit * 0.62 * reach, 0)
      ..quadraticBezierTo(
        w - unit * 0.30 * reach,
        unit * 0.22 * reach,
        w,
        unit * 0.16 * reach,
      )
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(
      topOrange,
      Paint()
        ..shader = BinaaGradients.waveOrange.createShader(
          topOrange.getBounds(),
        ),
    );
    final topPurple = Path()
      ..moveTo(w - unit * 0.48 * reach, 0)
      ..quadraticBezierTo(
        w - unit * 0.22 * reach,
        unit * 0.14 * reach,
        w,
        unit * 0.10 * reach,
      )
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(
      topPurple,
      Paint()
        ..shader = BinaaGradients.wavePurple.createShader(
          topPurple.getBounds(),
        ),
    );

    // Bottom end corner: purple wave.
    final bottomPurple = Path()
      ..moveTo(w - unit * 0.9 * reach, h)
      ..quadraticBezierTo(
        w - unit * 0.45 * reach,
        h - unit * 0.16 * reach,
        w,
        h - unit * 0.10 * reach,
      )
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      bottomPurple,
      Paint()
        ..shader = BinaaGradients.wavePurple.createShader(
          bottomPurple.getBounds(),
        ),
    );

    // Bottom start corner: orange wave.
    final bottomOrange = Path()
      ..moveTo(0, h - unit * 0.12 * reach)
      ..quadraticBezierTo(
        unit * 0.30 * reach,
        h - unit * 0.16 * reach,
        unit * 0.55 * reach,
        h,
      )
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      bottomOrange,
      Paint()
        ..shader = BinaaGradients.waveOrange.createShader(
          bottomOrange.getBounds(),
        ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) =>
      oldDelegate.mirror != mirror || oldDelegate.strong != strong;
}
