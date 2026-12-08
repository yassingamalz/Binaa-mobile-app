import 'dart:async';
import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/benaa_logo.dart';
import '../common/entry_header.dart';
import '../common/gradient_button.dart';
import '../common/orientation_lock.dart';
import '../common/portrait_backdrop.dart';
import '../common/secondary_button.dart';
import '../welcome/welcome_background.dart';
import '../welcome/welcome_waves.dart';
import 'rotating_phone.dart';

/// The three looks of the rotate-phone screen shown to the user to choose
/// one (BK-109, examples of 2026-12-08). Only the chosen look stays.
enum RotatePhoneLook {
  /// A – welcome background and waves, the logo at its usual place, the
  /// phone in the middle, the small «Continue» link at the bottom.
  logo,

  /// B – welcome background and waves, one white card with the phone,
  /// the sentence and the «Continue» button.
  card,

  /// C – plain calm background without waves or logo: only the phone,
  /// the sentence and a small «Continue».
  plain,
}

/// Look used by the app while the user chooses (examples only).
RotatePhoneLook debugRotatePhoneLook = RotatePhoneLook.logo;

/// A-ROTATE – "turn your phone" (BK-109): shown on a phone held in
/// portrait between the picker A04 and Skill Building, which is landscape
/// only (D8, D53).
///
/// The screen leaves the orientation free, so the app turns with the
/// phone: as soon as it is in landscape, [onDone] opens the module. When
/// the phone's auto-rotation is locked the app cannot turn by itself; the
/// small «Continue» button (shown after [continueDelay]) opens the module,
/// which then turns the app to landscape. A screen that is already in
/// landscape (tablets, phones held sideways) calls [onDone] at once.
class RotatePhoneScreen extends StatefulWidget {
  const RotatePhoneScreen({
    super.key,
    required this.onDone,
    required this.onBack,
    this.look = RotatePhoneLook.logo,
    this.continueDelay = const Duration(seconds: 3),
  });

  /// Opens Skill Building (C01).
  final VoidCallback onDone;

  /// Back to the picker A04.
  final VoidCallback onBack;

  final RotatePhoneLook look;

  /// Time before «Continue» appears: a child who turns the phone at once
  /// never sees it.
  final Duration continueDelay;

  @override
  State<RotatePhoneScreen> createState() => _RotatePhoneScreenState();
}

class _RotatePhoneScreenState extends State<RotatePhoneScreen>
    with TickerProviderStateMixin {
  late final AnimationController _waves = AnimationController(
    vsync: this,
    duration: WelcomeWaves.period,
  );
  late final AnimationController _phone = AnimationController(
    vsync: this,
    duration: RotatingPhone.period,
  );
  final Object _freeOrientation = OrientationLock.request(const []);
  Timer? _continueTimer;
  bool _showContinue = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _continueTimer = Timer(widget.continueDelay, () {
      if (mounted) setState(() => _showContinue = true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tokens = BenaaTokens.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final wavesMoving = tokens.idleAnimations && !reduceMotion;
    if (wavesMoving && !_waves.isAnimating) {
      WelcomeWaves.repeatShared(_waves);
    } else if (!wavesMoving && _waves.isAnimating) {
      _waves
        ..stop()
        ..value = 0;
    }
    // The turning phone is the message of the screen: it keeps moving in
    // low-stimulation mode, only slower; "reduce motion" stops it.
    final duration = tokens.idleAnimations
        ? RotatingPhone.period
        : RotatingPhone.calmPeriod;
    if (_phone.duration != duration) _phone.duration = duration;
    if (reduceMotion) {
      _phone
        ..stop()
        ..value = RotatingPhone.stillValue;
    } else if (!_phone.isAnimating) {
      _phone.repeat();
    }
    if (MediaQuery.orientationOf(context) == Orientation.landscape) {
      _finish();
    }
  }

  void _finish() {
    if (_done) return;
    _done = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _continueTimer?.cancel();
    _waves.dispose();
    _phone.dispose();
    OrientationLock.release(_freeOrientation);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack();
      },
      child: Scaffold(
        key: const Key('rotatePhoneScreen'),
        backgroundColor: BenaaWelcomePalette.of(tokens).backgroundCenter,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (widget.look == RotatePhoneLook.plain)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [tokens.backgroundTop, tokens.backgroundBottom],
                  ),
                ),
              )
            else
              WelcomeBackground(
                waves: _waves,
                wavesKey: const Key('rotatePhoneWaves'),
              ),
            LayoutBuilder(
              builder: (context, constraints) {
                final size = constraints.biggest;
                // Landscape: the module opens at the next frame; nothing
                // to show until then.
                if (size.isEmpty || size.width > size.height) {
                  return const SizedBox.shrink();
                }
                return _Layout(
                  size: size,
                  look: widget.look,
                  phone: _phone,
                  showContinue: _showContinue,
                  onContinue: widget.onDone,
                  onBack: widget.onBack,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Layout extends StatelessWidget {
  const _Layout({
    required this.size,
    required this.look,
    required this.phone,
    required this.showContinue,
    required this.onContinue,
    required this.onBack,
  });

  final Size size;
  final RotatePhoneLook look;
  final Animation<double> phone;
  final bool showContinue;
  final VoidCallback onContinue;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final tokens = BenaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final s = EntryHeader.scale(size, padding);
    final side = math.max(BenaaSpacing.lg, size.width * 0.08);
    final wavesBottom = look == RotatePhoneLook.plain
        ? padding.bottom + BenaaSpacing.lg
        : math.max(
            padding.bottom,
            WelcomeWaves.bandHeight(size, side, size.width - side),
          ) +
          BenaaSpacing.md;
    final buttonTop = padding.top + math.max(27 * s, BenaaSpacing.sm);
    final buttonHeight = math.max(76 * s, BenaaSizes.minTouchTarget);
    final message = Text(
      l10n.rotatePhoneMessage,
      key: const Key('rotatePhoneMessage'),
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
        fontSize: math.max(64 * s, 22),
        fontWeight: BenaaFonts.black,
        color: BenaaPickerPalette.of(tokens).title,
        height: 1.3,
      ),
    );
    final continueButton = _ContinueButton(
      visible: showContinue,
      look: look,
      onPressed: onContinue,
      label: l10n.rotatePhoneContinue,
    );
    final back = PositionedDirectional(
      start: math.max(36 * s, BenaaSpacing.sm + 4),
      top: buttonTop,
      child: PortraitBackButton(
        key: const Key('rotatePhoneBackButton'),
        width: math.max(108 * s, 56),
        height: buttonHeight,
        onPressed: onBack,
      ),
    );
    final phoneSize = math.min(size.width * 0.62, size.height * 0.34);
    final animation = Semantics(
      image: true,
      label: l10n.rotatePhoneSemanticLabel,
      child: RotatingPhone(
        key: const Key('rotatingPhone'),
        animation: phone,
        size: phoneSize,
      ),
    );

    switch (look) {
      case RotatePhoneLook.logo:
        final logoTop = EntryHeader.logoTop(size, padding);
        final logoHeight = EntryHeader.logoHeight(size, padding);
        final contentTop =
            logoTop + logoHeight + EntryHeader.gapBelowLogo(size, padding);
        return Stack(
          children: [
            Positioned(
              top: logoTop,
              left: 0,
              right: 0,
              child: Center(child: BenaaLogo(height: logoHeight)),
            ),
            back,
            Positioned(
              top: contentTop,
              left: side,
              right: side,
              bottom: wavesBottom,
              child: Column(
                children: [
                  Expanded(child: Center(child: animation)),
                  message,
                  const SizedBox(height: BenaaSpacing.lg),
                  continueButton,
                ],
              ),
            ),
          ],
        );
      case RotatePhoneLook.card:
        final cardTop = buttonTop + buttonHeight + BenaaSpacing.lg;
        return Stack(
          children: [
            back,
            Positioned(
              top: cardTop,
              left: side * 0.6,
              right: side * 0.6,
              bottom: wavesBottom,
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tokens.surfaceCard,
                    borderRadius: BorderRadius.circular(BenaaRadius.xl),
                    boxShadow: tokens.cardShadow,
                    border: tokens.mode == BenaaThemeMode.highContrast
                        ? Border.all(
                            color: tokens.outline,
                            width: tokens.outlineWidth,
                          )
                        : null,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      BenaaSpacing.lg,
                      BenaaSpacing.xl,
                      BenaaSpacing.lg,
                      BenaaSpacing.lg,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        animation,
                        const SizedBox(height: BenaaSpacing.lg),
                        message,
                        const SizedBox(height: BenaaSpacing.lg),
                        continueButton,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      case RotatePhoneLook.plain:
        return Stack(
          children: [
            back,
            Positioned(
              top: buttonTop + buttonHeight,
              left: side,
              right: side,
              bottom: wavesBottom,
              child: Column(
                children: [
                  const Spacer(),
                  RotatingPhone(
                    key: const Key('rotatingPhone'),
                    animation: phone,
                    size: phoneSize * 1.15,
                  ),
                  const SizedBox(height: BenaaSpacing.xl),
                  message,
                  const Spacer(),
                  continueButton,
                ],
              ),
            ),
          ],
        );
    }
  }
}

/// «Continue»: small, so the turning phone stays the main message. Fades
/// in after the delay; keeps its place before, so nothing moves.
class _ContinueButton extends StatelessWidget {
  const _ContinueButton({
    required this.visible,
    required this.look,
    required this.onPressed,
    required this.label,
  });

  final bool visible;
  final RotatePhoneLook look;
  final VoidCallback onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final textStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
      fontWeight: BenaaFonts.bold,
    );
    final Widget button = switch (look) {
      RotatePhoneLook.card => GradientButton(
        label: label,
        onPressed: onPressed,
        height: BenaaSizes.minTouchTarget + 4,
        textStyle: textStyle?.copyWith(color: tokens.onPrimary),
        horizontalPadding: BenaaSpacing.xl,
      ),
      RotatePhoneLook.logo => SecondaryButton(
        label: label,
        onPressed: onPressed,
        height: BenaaSizes.minTouchTarget + 4,
        textStyle: textStyle,
        horizontalPadding: BenaaSpacing.xl,
      ),
      RotatePhoneLook.plain => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size(
            BenaaSizes.minTouchTarget * 2,
            BenaaSizes.minTouchTarget,
          ),
          foregroundColor: tokens.primary,
        ),
        child: Text(
          label,
          style: textStyle?.copyWith(
            color: tokens.primary,
            decoration: TextDecoration.underline,
            decorationColor: tokens.primary,
          ),
        ),
      ),
    };
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: BenaaMotion.long,
      child: IgnorePointer(
        ignoring: !visible,
        child: ExcludeSemantics(
          excluding: !visible,
          child: KeyedSubtree(
            key: const Key('rotatePhoneContinue'),
            child: button,
          ),
        ),
      ),
    );
  }
}
