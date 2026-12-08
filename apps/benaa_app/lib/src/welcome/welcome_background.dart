import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

import 'welcome_waves.dart';

/// Background of the welcome screen, also used by the picker (user choice
/// A, 2026-12-08): the gradient of [BenaaWelcomePalette] and the welcome
/// waves, moving with [waves] (0..1 = one wave cycle).
class WelcomeBackground extends StatelessWidget {
  const WelcomeBackground({
    super.key,
    required this.waves,
    required this.wavesKey,
  });

  final Animation<double> waves;

  /// Key of the wave painter (tests).
  final Key wavesKey;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final palette = BenaaWelcomePalette.of(tokens);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            // Lilac on the corner-wave side, blush in the middle.
            gradient: LinearGradient(
              begin: rtl ? Alignment.centerLeft : Alignment.centerRight,
              end: rtl ? Alignment.centerRight : Alignment.centerLeft,
              colors: [
                palette.backgroundEdge,
                palette.backgroundCenter,
                palette.backgroundCenter,
                palette.backgroundEdgeOpposite,
              ],
              stops: const [0, 0.35, 0.7, 1],
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: waves,
              builder: (context, _) => CustomPaint(
                key: wavesKey,
                painter: WelcomeWavesPainter(
                  palette: palette,
                  phase: waves.value * 2 * math.pi,
                  mirror: !rtl,
                  outlineWidth: tokens.outlineWidth,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
