import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../welcome/welcome_background.dart';
import '../welcome/welcome_waves.dart';
import 'illustrations.dart';
import 'orientation_lock.dart';

/// Background of the portrait entry pages after the welcome screen
/// (BK-103): the picker A04 and the portrait coming-soon page.
///
/// Paints the background gradient of [BinaaPickerPalette] (or the
/// painted [image], e.g. the clouds and leaves of the picker, BK-103
/// review 2026-12-07; not in high-contrast mode) and the picker waves (top corner and bottom band, the welcome wave family) moving
/// gently; still in low-stimulation mode and with the OS "reduce motion"
/// setting. Arabic: corner wave top left; English mirrors it (D46).
///
/// Phones (short side < 600) are held in portrait while the page is shown
/// (D53, [OrientationLock]); tablets stay free.
class PortraitBackdrop extends StatefulWidget {
  const PortraitBackdrop({
    super.key,
    required this.wavesKey,
    required this.child,
    this.image,
    this.welcomeLook = false,
  });

  /// True: the welcome background ([WelcomeBackground]) instead of [image]
  /// and the picker waves – the picker looks like the welcome screen, so
  /// only the content changes between them (user choice A, 2026-12-08).
  final bool welcomeLook;

  /// Painted background under the waves (standard and low-stimulation
  /// mode); null = the gradient of the palette.
  final IllustrationSpec? image;

  /// Key of the wave painter (tests).
  final Key wavesKey;

  /// The page content, laid over the background.
  final Widget child;

  @override
  State<PortraitBackdrop> createState() => _PortraitBackdropState();
}

class _PortraitBackdropState extends State<PortraitBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waves = AnimationController(
    vsync: this,
    duration: WelcomeWaves.period,
  );
  Object? _portraitLock;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_portraitLock == null &&
        MediaQuery.sizeOf(context).shortestSide < BinaaBreakpoints.medium) {
      _portraitLock = OrientationLock.request(OrientationLock.portrait);
    }
    final moving =
        BinaaTokens.of(context).idleAnimations &&
        !MediaQuery.disableAnimationsOf(context);
    if (moving && !_waves.isAnimating) {
      WelcomeWaves.repeatShared(_waves);
    } else if (!moving && _waves.isAnimating) {
      _waves
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _waves.dispose();
    final lock = _portraitLock;
    if (lock != null) OrientationLock.release(lock);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPickerPalette.of(tokens);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    if (tokens.calm) {
      return Stack(
        fit: StackFit.expand,
        children: [const CalmBackground(), widget.child],
      );
    }
    if (widget.welcomeLook) {
      return Stack(
        fit: StackFit.expand,
        children: [
          WelcomeBackground(waves: _waves, wavesKey: widget.wavesKey),
          widget.child,
        ],
      );
    }
    final image = widget.image;
    final showImage =
        image != null && tokens.mode != BinaaThemeMode.highContrast;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (showImage)
          _BackgroundImage(image)
        else
          DecoratedBox(
            decoration: BoxDecoration(
              // Lilac pink on the corner-wave side, blush in the middle,
              // lilac at the opposite edge.
              gradient: LinearGradient(
                begin: rtl ? Alignment.topLeft : Alignment.topRight,
                end: rtl ? Alignment.bottomRight : Alignment.bottomLeft,
                colors: [
                  palette.backgroundEdge,
                  palette.backgroundCenter,
                  palette.backgroundCenter,
                  palette.backgroundEdgeOpposite,
                ],
                stops: const [0, 0.3, 0.6, 1],
              ),
            ),
          ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _waves,
              builder: (context, _) => CustomPaint(
                key: widget.wavesKey,
                painter: WelcomeWavesPainter(
                  palette: palette.waves,
                  picker: palette,
                  phase: _waves.value * 2 * math.pi,
                  mirror: !rtl,
                  outlineWidth: tokens.outlineWidth,
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// The painted background, covering the screen. To keep the clouds at
/// the top corners and the leaves at the bottom corners on screens of
/// another shape, the picture may be squeezed up to [_maxSqueeze] across
/// (or down) before the rest is cropped evenly on both sides. Decorative.
class _BackgroundImage extends StatelessWidget {
  const _BackgroundImage(this.spec);

  final IllustrationSpec spec;

  /// Largest change of the picture's aspect ratio.
  static const double _maxSqueeze = 0.12;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final aspect = spec.aspectRatio;
        var width = size.width;
        var height = size.height;
        if (size.width / size.height < aspect) {
          // Narrower than the picture: squeeze across, then crop the sides.
          width = math.max(
            size.width,
            size.height * aspect * (1 - _maxSqueeze),
          );
        } else {
          // Wider: squeeze down, then crop top and bottom.
          height = math.max(
            size.height,
            size.width / aspect * (1 - _maxSqueeze),
          );
        }
        return ClipRect(
          child: OverflowBox(
            minWidth: width,
            maxWidth: width,
            minHeight: height,
            maxHeight: height,
            child: BinaaIllustration(
              spec,
              key: const Key('pickerBackgroundImage'),
              width: width,
              height: height,
              fit: BoxFit.fill,
              showPlaceholder: false,
            ),
          ),
        );
      },
    );
  }
}

/// Rounded white square button of the portrait entry pages (reference
/// BK-103_02, the back button): white fill, thin white rim, soft purple
/// shadow, at least 48 dp. Used for the back button of the picker and
/// the coming-soon page, and for the language button of the welcome
/// screen (same style, rule R7). [semanticLabel] is read instead of the
/// content.
class PortraitSquareButton extends StatelessWidget {
  const PortraitSquareButton({
    super.key,
    required this.onPressed,
    required this.semanticLabel,
    required this.child,
    this.width = 56,
    this.height = BinaaSizes.minTouchTarget,
    this.decorationKey,
  });

  final VoidCallback onPressed;
  final String semanticLabel;
  final Widget child;
  final double width;
  final double height;

  /// Key of the visible square (tests).
  final Key? decorationKey;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPickerPalette.of(tokens);
    final outline = palette.cardOutline;
    final w = math.max(width, BinaaSizes.minTouchTarget);
    final h = math.max(height, BinaaSizes.minTouchTarget);
    final radius = BorderRadius.circular(h * 0.32);
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Container(
        key: decorationKey,
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: palette.backButtonFill,
          borderRadius: radius,
          border: outline == null
              ? Border.all(color: palette.cardFrame, width: 1.5)
              : Border.all(color: outline, width: tokens.outlineWidth),
          boxShadow: [
            BoxShadow(
              color: palette.cardShadow,
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

/// Rounded white square with a back arrow (reference BK-103_02, top
/// corner on the start side). At least 48 dp; the arrow follows the text
/// direction (points right in Arabic). The label "back" is read by screen
/// readers.
class PortraitBackButton extends StatelessWidget {
  const PortraitBackButton({
    super.key,
    required this.onPressed,
    this.width = 56,
    this.height = BinaaSizes.minTouchTarget,
  });

  final VoidCallback onPressed;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = BinaaPickerPalette.of(BinaaTokens.of(context));
    final h = math.max(height, BinaaSizes.minTouchTarget);
    return PortraitSquareButton(
      onPressed: onPressed,
      semanticLabel: AppLocalizations.of(context).backAction,
      width: width,
      height: height,
      child: Icon(
        Icons.arrow_back_rounded,
        color: palette.backButtonIcon,
        size: h * 0.55,
      ),
    );
  }
}
