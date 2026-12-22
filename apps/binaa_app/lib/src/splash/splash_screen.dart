import 'dart:async';
import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/binaa_logo.dart';
import '../common/illustrations.dart';
import '../common/orientation_lock.dart';
import '../welcome/welcome_background.dart' show CalmBackground;
import 'splash_layout.dart';
import 'splash_waves.dart';

/// Splash screen A01 (BK-102, reference BK-102_01).
///
/// The painted scene (logo, boy, clouds, hills) is shown as it is; the
/// cream, yellow, lilac and purple bands at the bottom are painted in code
/// and move slowly like waves, and the loading bar on the cream band fills
/// from the start side (right in Arabic, left in English, D46). When the
/// bar is full, [onFinished] opens the welcome screen A02 (no session
/// logic yet, docs/07).
///
/// Phones: portrait only while the splash is shown (D53); tablets are
/// free. The system bars are hidden for the whole app (BK-106).
/// Low-stimulation mode shows a plain background with the logo, one small
/// character and the bar, without scene and waves (U06). The OS "reduce
/// motion" setting keeps the waves still and the bar fills quickly.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onFinished});

  /// Called once, when the bar is full.
  final VoidCallback onFinished;

  /// Time the bar takes to fill [Suggestion].
  static const Duration fillDuration = Duration(milliseconds: 2600);

  /// Fill time with the OS "reduce motion" setting.
  static const Duration reducedFillDuration = BinaaMotion.long;

  /// Pause with the full bar before the welcome screen.
  static const Duration holdDuration = Duration(milliseconds: 300);

  /// Longest wait for the splash pictures before the bar starts anyway.
  static const Duration maxImageWait = Duration(seconds: 2);

  /// One slow wave cycle (0.25 loops per second, well below
  /// [BinaaMotion.maxLoopsPerSecond]).
  static const Duration wavePeriod = Duration(seconds: 4);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  AnimationController? _progress;
  late final AnimationController _waves = AnimationController(
    vsync: this,
    duration: SplashScreen.wavePeriod,
  );
  Duration _fill = SplashScreen.fillDuration;
  Object? _portraitLock;
  bool _finished = false;

  /// True once the logo and the scene are decoded (or [maxImageWait] has
  /// passed): only then are they shown and the bar starts, so the splash
  /// never opens on an empty sky (BK-105).
  bool _ready = false;
  Timer? _imageWait;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = MediaQuery.sizeOf(context);
    if (_portraitLock == null && size.shortestSide < BinaaBreakpoints.medium) {
      // Phones: portrait during the splash (D53). Tablets stay free.
      _portraitLock = OrientationLock.request(OrientationLock.portrait);
    }
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final moving = BinaaTokens.of(context).idleAnimations && !reduceMotion;
    if (_progress == null) {
      _fill = reduceMotion
          ? SplashScreen.reducedFillDuration
          : SplashScreen.fillDuration;
      _progress = AnimationController(
        vsync: this,
        duration: _fill + SplashScreen.holdDuration,
        // The timing above already follows "reduce motion"; do not
        // let the framework shorten it again.
        animationBehavior: AnimationBehavior.preserve,
      )..addStatusListener(_onStatus);
      _prepareImages();
    }
    if (moving && !_waves.isAnimating) {
      _waves.repeat();
    } else if (!moving && _waves.isAnimating) {
      _waves
        ..stop()
        ..value = 0;
    }
  }

  /// Decodes the splash pictures before the bar starts, and the pictures
  /// of the next screens (welcome, picker) in the background, so they do
  /// not appear one after the other.
  void _prepareImages() {
    _imageWait = Timer(SplashScreen.maxImageWait, _start);
    void ignore(Object _, StackTrace? _) {}
    Future.wait([
      precacheImage(
        AssetImage(
          (BinaaTokens.of(context).calm
                  ? BinaaIllustrations.boyListen
                  : BinaaIllustrations.splashScene)
              .assetPath,
        ),
        context,
        onError: ignore,
      ),
      precacheImage(const AssetImage(binaaLogoAsset), context, onError: ignore),
    ]).whenComplete(_start);
    for (final spec in const [
      BinaaIllustrations.welcomePortraitScene,
      BinaaIllustrations.pickerCardSkills,
      BinaaIllustrations.pickerCardParent,
      BinaaIllustrations.pickerCardSpecialist,
    ]) {
      precacheImage(AssetImage(spec.assetPath), context, onError: ignore);
    }
  }

  void _start() {
    _imageWait?.cancel();
    if (_ready || !mounted) return;
    setState(() => _ready = true);
    _progress?.forward();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_finished) {
      _finished = true;
      widget.onFinished();
    }
  }

  /// Bar value 0..1 (full before the hold).
  double get _barValue {
    final controller = _progress;
    if (controller == null) return 0;
    final total = _fill + SplashScreen.holdDuration;
    return (controller.value * total.inMicroseconds / _fill.inMicroseconds)
        .clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _imageWait?.cancel();
    _progress?.dispose();
    _waves.dispose();
    final lock = _portraitLock;
    if (lock != null) {
      // Back to the free setting, unless the next screen (welcome) already
      // asked for its own (D53).
      OrientationLock.release(lock);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final palette = BinaaSplashPalette.of(tokens);
    final calm = tokens.calm;
    return Scaffold(
      key: const Key('splashScreen'),
      backgroundColor: palette.skyMiddle,
      body: Semantics(
        container: true,
        label: l10n.splashSemanticLabel,
        child: ExcludeSemantics(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.biggest;
              if (size.isEmpty) return const SizedBox.shrink();
              final layout = SplashLayout(size);
              final scene = layout.sceneRect;
              final bar = layout.barRect;
              return Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  Positioned.fill(
                    child: calm
                        ? const CalmBackground()
                        : _Sky(palette: palette),
                  ),
                  Positioned.fill(
                    child: Visibility.maintain(
                      key: const Key('splashContent'),
                      visible: _ready,
                      child: Stack(
                        clipBehavior: Clip.hardEdge,
                        children: [
                          if (calm)
                            // One small still character, no painted scene.
                            Positioned.fromRect(
                              rect: Rect.fromCenter(
                                center: layout.boyRect.center,
                                width: layout.boyRect.height * _calmPicture,
                                height: layout.boyRect.height * _calmPicture,
                              ),
                              child: const BinaaIllustration(
                                BinaaIllustrations.boyListen,
                                key: Key('splashCalmPicture'),
                                showPlaceholder: false,
                              ),
                            ),
                          if (layout.wide && !calm) ...[
                            Positioned.fromRect(
                              rect: scene.shift(Offset(-scene.width, 0)),
                              child: _SceneMirror(left: true, tokens: tokens),
                            ),
                            Positioned.fromRect(
                              rect: scene.shift(Offset(scene.width, 0)),
                              child: _SceneMirror(left: false, tokens: tokens),
                            ),
                          ],
                          if (!calm)
                            Positioned.fromRect(
                              rect: scene,
                              child: const _Scene(),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (!calm)
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _waves,
                        builder: (context, _) => CustomPaint(
                          key: const Key('splashWaves'),
                          painter: SplashWavesPainter(
                            palette: palette,
                            phase: _waves.value * 2 * math.pi,
                          ),
                        ),
                      ),
                    ),
                  // The real logo (BK-102 update 2026-12-07): the picture has
                  // no logo; the provisional logo file is drawn at the size
                  // and place of the logo in the reference. The file has a
                  // transparent margin (44 px of 1191), so it is a bit larger
                  // than the visible-logo rect.
                  Positioned.fromRect(
                    rect: layout.logoRect,
                    child: OverflowBox(
                      maxWidth: double.infinity,
                      maxHeight: double.infinity,
                      child: Visibility.maintain(
                        visible: _ready,
                        child: BinaaLogo(
                          height: layout.logoRect.height * _logoFileHeight,
                        ),
                      ),
                    ),
                  ),
                  // Markers of the logo and the boy inside the scene (layout
                  // checks: both must stay fully on the screen).
                  Positioned.fromRect(
                    rect: layout.logoRect,
                    child: const IgnorePointer(
                      child: SizedBox.expand(key: Key('splashLogo')),
                    ),
                  ),
                  Positioned.fromRect(
                    rect: layout.boyRect,
                    child: const IgnorePointer(
                      child: SizedBox.expand(key: Key('splashBoy')),
                    ),
                  ),
                  Positioned.fromRect(
                    rect: bar,
                    child: AnimatedBuilder(
                      animation: _progress!,
                      builder: (context, _) => SplashProgressBar(
                        value: _barValue,
                        palette: palette,
                        outlineWidth: tokens.outlineWidth,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Sky and hills beside the scene on wide screens (tablets, landscape),
/// from the splash tokens. Hidden behind the scene on phones.
class _Sky extends StatelessWidget {
  const _Sky({required this.palette});

  final BinaaSplashPalette palette;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            palette.skyTop,
            palette.skyMiddle,
            palette.skyLow,
            palette.hillLight,
            palette.hill,
            palette.hill,
          ],
          stops: const [0, 0.3, 0.58, 0.655, 0.8, 1],
        ),
      ),
    );
  }
}

/// Size of the calm-mode character, as a share of the scene's boy.
const double _calmPicture = 0.7;

/// Height of the logo file relative to its visible logo (1191 / 1103 px).
const double _logoFileHeight = 1191 / 1103;

/// The painted scene (without logo since 2026-12-07), never mirrored.
class _Scene extends StatelessWidget {
  const _Scene();

  @override
  Widget build(BuildContext context) {
    return const BinaaIllustration(
      BinaaIllustrations.splashScene,
      key: Key('splashScene'),
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      showPlaceholder: false,
    );
  }
}

/// Wide screens: a mirror copy of the scene beside it ([start] = on the
/// left), so the clouds, plants and hills continue without a seam. Only the
/// strip next to the scene is visible; it fades into the token sky, so the
/// mirrored logo and boy never show.
class _SceneMirror extends StatelessWidget {
  const _SceneMirror({required this.left, required this.tokens});

  final bool left;
  final BinaaTokens tokens;

  /// Share of the scene width visible in the mirror copy: the outer strip
  /// only, clear of the boy (x ≥ 170 of 941) and the logo.
  static const double _visible = 0.17;

  @override
  Widget build(BuildContext context) {
    // Alpha mask: only the opacity of the colour matters.
    final mask = tokens.ink;
    final clear = mask.withValues(alpha: 0);
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        colors: left ? [clear, clear, mask] : [mask, clear, clear],
        stops: left ? const [0, 1 - _visible, 1] : const [0, _visible, 1],
      ).createShader(bounds),
      child: Transform.flip(
        flipX: true,
        child: const BinaaIllustration(
          BinaaIllustrations.splashScene,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          showPlaceholder: false,
        ),
      ),
    );
  }
}

/// Loading bar of the reference: white rounded frame with a soft shadow,
/// light lilac track and a purple gradient fill that grows from the start
/// side. High contrast adds a clear outline.
class SplashProgressBar extends StatelessWidget {
  const SplashProgressBar({
    super.key,
    required this.value,
    required this.palette,
    this.outlineWidth = 2,
  });

  /// Fill 0..1.
  final double value;
  final BinaaSplashPalette palette;

  /// Width of the high-contrast outline.
  final double outlineWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final inset = height * 0.13;
        final outline = palette.barOutline;
        final radius = BorderRadius.circular(height / 2);
        final innerRadius = BorderRadius.circular(height / 2 - inset);
        return DecoratedBox(
          key: const Key('splashProgressBar'),
          decoration: BoxDecoration(
            color: palette.barFrame,
            borderRadius: radius,
            border: outline == null
                ? null
                : Border.all(color: outline, width: outlineWidth),
            boxShadow: palette.hasBarShadow
                ? [
                    BoxShadow(
                      color: palette.barShadow,
                      blurRadius: height * 0.3,
                      offset: Offset(0, height * 0.08),
                    ),
                  ]
                : null,
          ),
          child: Padding(
            padding: EdgeInsets.all(inset),
            child: ClipRRect(
              borderRadius: innerRadius,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.barTrack,
                  border: outline == null
                      ? null
                      : Border.all(color: outline, width: outlineWidth / 2),
                  borderRadius: innerRadius,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    key: const Key('splashProgressFill'),
                    widthFactor: value.clamp(0.0, 1.0),
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: innerRadius,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            palette.barFillHighlight,
                            palette.barFill,
                            palette.barFillShade,
                          ],
                          stops: const [0, 0.45, 1],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
