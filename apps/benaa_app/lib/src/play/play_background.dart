import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../common/illustrations.dart';
import '../common/scene_waves.dart';

/// Background of the game screens (references C05_01, C06_01): soft
/// lavender, purple and orange waves in the corners, green hills and
/// leaves along the bottom. The waves follow the reference in Arabic and
/// are mirrored in English (D46). Low-stimulation and high-contrast mode
/// keep only the plain background (no waves, no hills).
class PlayBackground extends StatelessWidget {
  const PlayBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final palette = BenaaPlayPalette.of(tokens);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final decorated = tokens.decorativeWaves;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [palette.backgroundTop, palette.backgroundBottom],
            ),
          ),
        ),
        if (decorated)
          LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.biggest;
              final hillsHeight = size.height * 0.3;
              return Stack(
                fit: StackFit.expand,
                children: [
                  SceneWaves(layout: SceneWaveLayout.play, mirror: !rtl),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: -hillsHeight * 0.38,
                    height: hillsHeight * 1.4,
                    child: BenaaIllustration(
                      BenaaIllustrations.decoHills,
                      fit: BoxFit.cover,
                      alignment: Alignment.bottomCenter,
                      showPlaceholder: false,
                      flipX: !rtl,
                    ),
                  ),
                  PositionedDirectional(
                    start: -size.height * 0.05,
                    bottom: -size.height * 0.04,
                    width: size.height * 0.24,
                    height: size.height * 0.24,
                    child: BenaaIllustration(
                      BenaaIllustrations.decoPlantsCorner,
                      showPlaceholder: false,
                      flipX: rtl,
                    ),
                  ),
                ],
              );
            },
          ),
      ],
    );
  }
}
