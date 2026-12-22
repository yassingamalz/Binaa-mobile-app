import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

import 'welcome_waves.dart';

/// The plain background of calm mode, the same as in the games.
class CalmBackground extends StatelessWidget {
  const CalmBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = BinaaPlayPalette.of(BinaaTokens.of(context));
    return DecoratedBox(
      key: const Key('calmBackground'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.backgroundTop, palette.backgroundBottom],
        ),
      ),
    );
  }
}

/// Background of the welcome screen, also used by the picker (user choice
/// A, 2026-12-08): the gradient of [BinaaWelcomePalette] and the welcome
/// waves, moving with [waves] (0..1 = one wave cycle). Calm mode: the
/// plain background of the game screens, without waves (U06).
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
    final tokens = BinaaTokens.of(context);
    if (tokens.calm) return const CalmBackground();
    final palette = BinaaWelcomePalette.of(tokens);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(gradient: palette.background(rtl: rtl)),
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

/// The background gradient of the welcome screen, shared with the picker
/// and the adult pages.
extension WelcomeGradient on BinaaWelcomePalette {
  /// Lilac on the corner-wave side, blush in the middle.
  LinearGradient background({required bool rtl}) => LinearGradient(
    begin: rtl ? Alignment.centerLeft : Alignment.centerRight,
    end: rtl ? Alignment.centerRight : Alignment.centerLeft,
    colors: [
      backgroundEdge,
      backgroundCenter,
      backgroundCenter,
      backgroundEdgeOpposite,
    ],
    stops: const [0, 0.35, 0.7, 1],
  );
}
