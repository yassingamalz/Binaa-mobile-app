import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../child/coming_soon_screen.dart';
import '../common/entry_header.dart';
import '../common/portrait_backdrop.dart';
import '../welcome/welcome_waves.dart';

/// Portrait "coming soon" page outside child mode (BK-103): opened by the
/// «ولي الأمر» and «الأخصائي» cards of the picker A04 until the parent
/// area (P01) and the specialist area (S01) exist.
///
/// The same card, scene, laurels and texts as the child page C-COMING
/// (BK-101, [ComingSoonPortraitCard]), without the rail and the child
/// header: only the back button in the top corner of the start side, on
/// the picker background and waves. "Back to home" and back return to the
/// picker. Phones: portrait only (D53).
class PortraitComingSoonScreen extends StatelessWidget {
  const PortraitComingSoonScreen({super.key, required this.onBack});

  /// Back to the picker A04.
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final palette = BenaaPickerPalette.of(BenaaTokens.of(context));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: Scaffold(
        key: const Key('portraitComingSoonScreen'),
        backgroundColor: palette.backgroundCenter,
        body: PortraitBackdrop(
          wavesKey: const Key('portraitComingSoonWaves'),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.biggest;
              if (size.isEmpty) return const SizedBox.shrink();
              return _Layout(size: size, onBack: onBack);
            },
          ),
        ),
      ),
    );
  }
}

class _Layout extends StatelessWidget {
  const _Layout({required this.size, required this.onBack});

  final Size size;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final compact = size.shortestSide < BenaaBreakpoints.medium;
    // Back button: the same on every phone, larger on tablets (D61 C).
    final s = FixedSizes.scale(WelcomeWaves.referenceWidth, size);
    final side = compact
        ? BenaaSpacing.md
        : math.max(BenaaSpacing.xl, size.width * 0.06);
    const set = WelcomeWaveSet.picker;
    final bottom = math.max(
      padding.bottom,
      WelcomeWaves.bandHeight(size, side, size.width - side, set: set) +
          BenaaSpacing.sm,
    );
    final buttonTop = padding.top + math.max(27 * s, BenaaSpacing.sm);
    final buttonHeight = math.max(76 * s, BenaaSizes.minTouchTarget);
    // The card starts below the back button and below the corner wave.
    final cardTop =
        math.max(
          buttonTop + buttonHeight,
          WelcomeWaves.cornerDepth(size, side, size.width - side, set: set),
        ) +
        BenaaSpacing.md;
    final cardWidth = size.width - 2 * side;
    return Stack(
      children: [
        PositionedDirectional(
          start: math.max(36 * s, BenaaSpacing.sm + 4),
          top: buttonTop,
          child: PortraitBackButton(
            key: const Key('portraitBackButton'),
            width: math.max(108 * s, 56),
            height: buttonHeight,
            onPressed: onBack,
          ),
        ),
        Positioned(
          left: (size.width - cardWidth) / 2,
          width: cardWidth,
          top: cardTop,
          bottom: bottom,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                // Tablets: not taller than needed for the content.
                maxHeight: compact ? double.infinity : cardWidth * 1.1,
              ),
              child: ComingSoonPortraitCard(
                compact: compact,
                onBackHome: onBack,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
