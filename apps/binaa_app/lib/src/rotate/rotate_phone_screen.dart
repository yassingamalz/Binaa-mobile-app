import 'dart:async';
import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../choice/child_gender.dart';
import '../common/binaa_logo.dart';
import '../common/entry_header.dart';
import '../common/orientation_lock.dart';
import '../common/portrait_backdrop.dart';
import '../common/secondary_button.dart';
import '../common/shared_text_height.dart';
import '../common/voice_prompts.dart';
import '../welcome/welcome_background.dart';
import '../welcome/welcome_waves.dart';
import 'rotating_phone.dart';

/// A-ROTATE – "turn your phone" (BK-109, look A chosen by the user on
/// 2026-12-08, D63): shown on a screen in portrait between the picker A04
/// and Skill Building, which is landscape only (D8, D53).
///
/// Welcome background and waves, the logo at the place it has on the
/// welcome and the picker (D62), a phone that turns, one short sentence
/// and a small «Continue».
///
/// The screen leaves the orientation free, so the app turns with the
/// phone: as soon as it is in landscape, [onDone] opens the module. When
/// the phone's auto-rotation is locked the app cannot turn by itself; the
/// small «Continue» (shown after [continueDelay]) opens the module, which
/// then turns the app to landscape. A screen that is already in landscape
/// calls [onDone] at once.
///
/// Voice (D64): the sentence [voicePrompt] is spoken once when the screen
/// opens (not in low-stimulation mode); a tap on the phone plays it again.
/// When «بنت / Girl» was chosen (BK-110, D70 "Text and voice") the
/// sentence and the voice speak to a girl: Arabic «أديري…» and «يا بطلة»
/// ([voicePromptGirl]); English is the same words.
class RotatePhoneScreen extends ConsumerStatefulWidget {
  const RotatePhoneScreen({
    super.key,
    required this.onDone,
    required this.onBack,
    this.continueDelay = const Duration(seconds: 3),
  });

  /// Name of the spoken sentence (`assets/audio/<language>/`).
  static const String voicePrompt = 'rotate_phone';

  /// The same sentence for a girl (BK-110).
  static const String voicePromptGirl = 'rotate_phone_girl';

  /// The sentence for [gender] (boy or not chosen yet: [voicePrompt]).
  static String voicePromptFor(ChildGender? gender) =>
      gender == ChildGender.girl ? voicePromptGirl : voicePrompt;

  /// Wait before the sentence is spoken: the page has faded in.
  static const Duration voiceDelay = Duration(milliseconds: 300);

  /// Opens Skill Building (C01).
  final VoidCallback onDone;

  /// Back to the picker A04.
  final VoidCallback onBack;

  /// Time before «Continue» appears: a child who turns the phone at once
  /// never sees it.
  final Duration continueDelay;

  @override
  ConsumerState<RotatePhoneScreen> createState() => _RotatePhoneScreenState();
}

class _RotatePhoneScreenState extends ConsumerState<RotatePhoneScreen>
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
  late final ScreenVoice _voice;
  Timer? _continueTimer;
  Timer? _voiceTimer;
  bool _showContinue = false;
  bool _voiceScheduled = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _voice = ScreenVoice(
      ref.read(voicePromptsProvider),
      ref.read(voiceFloorProvider),
    );
    _continueTimer = Timer(widget.continueDelay, () {
      if (mounted) setState(() => _showContinue = true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tokens = BinaaTokens.of(context);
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
      return;
    }
    // Spoken once, not in low-stimulation mode (a tap still plays it).
    if (!_voiceScheduled && tokens.idleAnimations) {
      _voiceScheduled = true;
      final locale = Localizations.localeOf(context);
      _voiceTimer = Timer(RotatePhoneScreen.voiceDelay, () {
        if (mounted && !_done) {
          _voice.play(_prompt, locale);
        }
      });
    }
  }

  String get _prompt =>
      RotatePhoneScreen.voicePromptFor(ref.read(childGenderProvider));

  void _speak() {
    _voice.play(_prompt, Localizations.localeOf(context));
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _voiceTimer?.cancel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _continueTimer?.cancel();
    _voiceTimer?.cancel();
    _voice.stop();
    _waves.dispose();
    _phone.dispose();
    OrientationLock.release(_freeOrientation);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack();
      },
      child: Scaffold(
        key: const Key('rotatePhoneScreen'),
        backgroundColor: BinaaWelcomePalette.of(tokens).backgroundCenter,
        body: Stack(
          fit: StackFit.expand,
          children: [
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
                  girl: ref.watch(childGenderProvider) == ChildGender.girl,
                  phone: _phone,
                  showContinue: _showContinue,
                  onContinue: _finish,
                  onBack: widget.onBack,
                  onPhoneTap: _speak,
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
    required this.girl,
    required this.phone,
    required this.showContinue,
    required this.onContinue,
    required this.onBack,
    required this.onPhoneTap,
  });

  final Size size;

  /// Speak to a girl (BK-110): feminine Arabic sentence.
  final bool girl;
  final Animation<double> phone;
  final bool showContinue;
  final VoidCallback onContinue;
  final VoidCallback onBack;
  final VoidCallback onPhoneTap;

  /// Height of «Continue».
  static const double _continueHeight = BinaaSizes.minTouchTarget + 4;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final tokens = BinaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final s = EntryHeader.scale(size, padding);
    final side = math.max(BinaaSpacing.lg, size.width * 0.08);
    final wavesBottom =
        math.max(
          padding.bottom,
          WelcomeWaves.bandHeight(size, side, size.width - side),
        ) +
        BinaaSpacing.md;
    final buttonTop = padding.top + math.max(27 * s, BinaaSpacing.sm);
    final buttonHeight = math.max(76 * s, BinaaSizes.minTouchTarget);
    final logoTop = EntryHeader.logoTop(size, padding);
    final logoHeight = EntryHeader.logoHeight(size, padding);
    final contentTop =
        logoTop + logoHeight + EntryHeader.gapBelowLogo(size, padding);
    final textWidth = size.width - 2 * side;

    final style = Theme.of(context).textTheme.headlineMedium?.copyWith(
      fontSize: math.max(64 * s, 22),
      fontWeight: BinaaFonts.black,
      color: BinaaPickerPalette.of(tokens).title,
      height: 1.3,
    );
    final textScaler = MediaQuery.textScalerOf(context);
    // As tall as the longest language, so the phone and «Continue» keep
    // their places in Arabic and English (as BK-108).
    final messageHeight = tallestInAppLanguages(
      (l10n, direction) => measureTextHeight(
        girl ? l10n.rotatePhoneMessageGirl : l10n.rotatePhoneMessage,
        style: style,
        width: textWidth,
        direction: direction,
        textScaler: textScaler,
      ),
    );
    final continueStyle = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: BinaaFonts.extraBold);

    return Stack(
      children: [
        Positioned(
          top: logoTop,
          left: 0,
          right: 0,
          child: Center(child: BinaaLogo(height: logoHeight)),
        ),
        PositionedDirectional(
          start: math.max(36 * s, BinaaSpacing.sm + 4),
          top: buttonTop,
          child: PortraitBackButton(
            key: const Key('rotatePhoneBackButton'),
            width: math.max(108 * s, 56),
            height: buttonHeight,
            onPressed: onBack,
          ),
        ),
        Positioned(
          top: contentTop,
          left: side,
          right: side,
          bottom: wavesBottom,
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final phoneSize = math.min(
                      math.min(box.maxWidth, box.maxHeight),
                      math.min(size.width * 0.62, size.height * 0.34),
                    );
                    return Center(
                      child: Semantics(
                        button: true,
                        label: l10n.rotatePhoneSemanticLabel,
                        hint: l10n.rotatePhoneReplayHint,
                        child: GestureDetector(
                          key: const Key('rotatingPhoneTap'),
                          behavior: HitTestBehavior.opaque,
                          onTap: onPhoneTap,
                          child: RotatingPhone(
                            key: const Key('rotatingPhone'),
                            animation: phone,
                            size: phoneSize,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SharedTextBox(
                height: messageHeight,
                child: Text(
                  girl ? l10n.rotatePhoneMessageGirl : l10n.rotatePhoneMessage,
                  key: const Key('rotatePhoneMessage'),
                  textAlign: TextAlign.center,
                  style: style,
                ),
              ),
              const SizedBox(height: BinaaSpacing.lg),
              SizedBox(
                height: _continueHeight,
                child: AnimatedOpacity(
                  opacity: showContinue ? 1 : 0,
                  duration: BinaaMotion.long,
                  child: IgnorePointer(
                    ignoring: !showContinue,
                    child: ExcludeSemantics(
                      excluding: !showContinue,
                      child: SecondaryButton(
                        key: const Key('rotatePhoneContinue'),
                        label: l10n.rotatePhoneContinue,
                        onPressed: onContinue,
                        height: _continueHeight,
                        textStyle: continueStyle,
                        horizontalPadding: BinaaSpacing.xl,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
