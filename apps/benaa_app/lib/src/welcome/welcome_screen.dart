import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../common/benaa_logo.dart';
import '../common/entry_header.dart';
import '../common/feedback.dart';
import '../common/gradient_button.dart';
import '../common/illustrations.dart';
import '../common/language_switch.dart';
import '../common/orientation_lock.dart';
import '../common/secondary_button.dart';
import '../common/shared_text_height.dart';
import 'welcome_background.dart';
import 'welcome_waves.dart';

/// Welcome screen A02 (BK-103, reference BK-103_01 in portrait).
///
/// Top to bottom as in the reference: logo, centre line, tagline, page
/// dots, the painted scene (boy and specialist at the table), the big
/// title, the subtitle, the purple "start now" pill and the outlined
/// "sign in" pill. The soft blush / lilac background, the purple, magenta
/// and orange wave in the top corner and the purple / orange wave band at
/// the bottom are painted in code and move gently (still in
/// low-stimulation mode and with the OS "reduce motion" setting).
///
/// Arabic: corner wave top left, language pill top right. English mirrors
/// the whole layout (D46); the scene is never flipped (the logo on the
/// specialist's coat).
///
/// Phones: portrait only while the welcome screen is shown (D53); tablets
/// are free and use two columns in landscape (texts on the start side,
/// scene on the other, like BK-032_01).
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, this.onGetStarted});

  /// Opens the picker A04 (BK-103). Null: the button says "coming soon".
  final VoidCallback? onGetStarted;

  static const int pageCount = 3;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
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
        MediaQuery.sizeOf(context).shortestSide < BenaaBreakpoints.medium) {
      // Phones: portrait on the welcome screen (D53). Tablets stay free.
      _portraitLock = OrientationLock.request(OrientationLock.portrait);
    }
    final moving =
        BenaaTokens.of(context).idleAnimations &&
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
    // Free again, unless the next screen (child mode) already asked for
    // its own orientation.
    if (lock != null) OrientationLock.release(lock);
    super.dispose();
  }

  void _getStarted() {
    final open = widget.onGetStarted;
    open == null ? showComingSoon(context) : open();
  }

  void _signIn() {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.signInComingSoon)));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final palette = BenaaWelcomePalette.of(tokens);
    return Scaffold(
      key: const Key('welcomeScreen'),
      backgroundColor: palette.backgroundCenter,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          if (size.isEmpty) return const SizedBox.shrink();
          final actions = _Actions(
            onGetStarted: _getStarted,
            onSignIn: _signIn,
          );
          return Stack(
            fit: StackFit.expand,
            children: [
              WelcomeBackground(
                waves: _waves,
                wavesKey: const Key('welcomeWaves'),
              ),
              if (size.width > size.height)
                _LandscapeLayout(size: size, actions: actions)
              else
                _PortraitLayout(size: size, actions: actions),
            ],
          );
        },
      ),
    );
  }
}

/// Callbacks of the two buttons.
class _Actions {
  const _Actions({required this.onGetStarted, required this.onSignIn});

  final VoidCallback onGetStarted;
  final VoidCallback onSignIn;
}

/// Sizes of the reference (BK-103_01, 864 × 1536 px), multiplied by the
/// one screen scale [s] (screen dp per reference px). Only the touch
/// targets have a minimum (48 dp). Used as is in landscape (tablets).
///
/// Portrait uses [_Metrics.portrait]: the user review of 2026-12-07 (rule
/// R6, "il dimensionamento deve allargare un attimo le nostre cose")
/// enlarges the reference sizes – logo × 1.28, centre line and tagline
/// × 1.18, title × 1.13, subtitle × 1.12, buttons taller and wider with
/// bigger labels – and the free height is shared out between the groups
/// ([_PortraitPlan]).
class _Metrics {
  const _Metrics(this.s) : _portrait = false, logo = null, gapBelowLogo = null;

  const _Metrics.portrait(this.s, {this.logo, this.gapBelowLogo})
    : _portrait = true;

  final double s;
  final bool _portrait;

  /// Portrait: logo height and the gap under it, shared with the picker
  /// ([EntryHeader]); null = from [s].
  final double? logo;
  final double? gapBelowLogo;

  /// Width of the reference.
  static const double referenceWidth = 864;

  /// Height of the text column without the scene (landscape).
  static const double columnHeight = 980;

  // Reference measurements (px of BK-103_01, 864 × 1536): logo visible
  // 45–292, centre line glyphs 300–349 (468 wide), tagline 360–394, dots
  // 427–446 (19 px), scene 367–992, title glyphs 993–1045 (482 wide),
  // subtitle 1081–1169 (499 wide), "start now" 140–723 × 1213–1313,
  // "sign in" 137–725 × 1339–1421. Font sizes and the gaps between the
  // text boxes were fitted so the glyphs land on these measurements.
  double _grow(double portraitFactor) => _portrait ? portraitFactor : 1;

  double get topGap => 24 * s;
  double get logoTop => 35 * s;
  double get logoHeight => logo ?? math.max(267 * s * _grow(1.28), 96);

  /// Between the logo and the centre line. Portrait: a clear gap so the
  /// wordmark never touches the text (phone test 2026-12-08).
  double get afterLogo => _portrait
      ? gapBelowLogo ?? math.max(22 * s, BenaaSpacing.sm + BenaaSpacing.xs)
      : 13 * s;
  double get centerLineSize => 34 * s * _grow(1.18);
  double get afterCenterLine => 14 * s;
  // Tagline: 30 px in the reference scale (its glyphs measure 34 px);
  // 25 px was hard to read on phones (BK-105).
  double get taglineSize => 30 * s * _grow(1.18);
  double get beforeDots => _portrait ? 30 * s : 44 * s;
  double get dotSize => 19 * s * _grow(1.1);
  double get dotGap => 8 * s;
  double get afterScene => 3 * s;
  double get titleSize => 62.8 * s * _grow(1.13);
  double get afterTitle => 14 * s;
  double get subtitleSize => 45 * s * _grow(1.12);
  double get beforeButtons => 36 * s;
  double get buttonWidth => _portrait ? 743 * s : 585 * s;

  /// Both pills have the same height and label (rule R7).
  double get buttonHeight => _portrait
      ? math.max(132 * s, BenaaSizes.buttonHeight)
      : math.max(100 * s, BenaaSizes.minTouchTarget);
  double get buttonLabelSize => _portrait ? 44 * s : 36 * s;
  double get betweenButtons =>
      _portrait ? math.max(30 * s, BenaaSpacing.sm) : math.max(21 * s, 8);

  /// Scene top above the tagline top in the reference (px).
  double get sceneLead => 7 * s;
}

/// Part of the logo box below the visible logo (transparent margin and
/// the thin tail of the letters).
const double _logoBottomMargin = 0.08;

/// Tablets get the larger language button.
bool _largeButton(Size size) => size.shortestSide >= BenaaBreakpoints.medium;

/// Largest empty band between two groups, as a share of the screen height
/// (rule R6).
const double _maxBand = 0.06;

/// How much taller than its own aspect the scene may get (it then covers
/// its box and loses a little at the sides; the characters stay whole).
const double _sceneGrowth = 0.15;

/// Vertical plan of the portrait layout: the sizes of the groups at the
/// current text scale and the gaps between them. The free height first
/// makes the scene taller (up to [_sceneGrowth]), then goes to the gaps,
/// each at most [_maxBand] of the screen height; what is left goes above
/// the logo and below the buttons.
class _PortraitPlan {
  _PortraitPlan({
    required this.m,
    required this.sceneTop,
    required this.sceneHeight,
    required this.gaps,
    required this.fits,
  });

  factory _PortraitPlan.of(
    BuildContext context, {
    required _Metrics m,
    required double contentWidth,
    required double available,
    required double screenHeight,
    required TextScaler textScaler,
  }) {
    final textWidth = contentWidth - 2 * BenaaSpacing.md;
    double measure(String text, TextStyle? style, double width) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textAlign: TextAlign.center,
        textDirection: Directionality.of(context),
        textScaler: textScaler,
      )..layout(maxWidth: width);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final l10n = AppLocalizations.of(context);
    final logo = m.logoHeight * (1 - _logoBottomMargin);
    // Text heights in the tallest language: the same places in Arabic and
    // English.
    final centerLine = _centerLineHeight(context, m, textWidth, textScaler);
    final tagline = _taglineHeight(context, m, textWidth, textScaler);
    final title = _titleHeight(context, m, textWidth, textScaler);
    final subtitle = _subtitleHeight(context, m, textWidth, textScaler);
    final buttonLabel = measure(
      l10n.welcomeGetStarted,
      _buttonStyle(context, m),
      double.infinity,
    );
    final button = math.max(m.buttonHeight, buttonLabel + 2 * BenaaSpacing.xs);
    final buttons = 2 * button + m.betweenButtons;
    final textBlock = tagline + m.beforeDots + m.dotSize;
    final baseScene = contentWidth / _sceneAspect;

    // Base gaps: logo | centre line | scene block | title | subtitle |
    // buttons | bottom.
    final gaps = [m.afterLogo, 6 * m.s, 0.0, m.afterTitle, 28 * m.s, 0.0];
    double blockHeight(double sceneHeight) {
      final top = _SceneBlock.sceneTopFor(m, textBlock, sceneHeight);
      return top + sceneHeight * (1 - _SceneBlock.bottomOverlap);
    }

    double used(double sceneHeight) =>
        logo +
        centerLine +
        blockHeight(sceneHeight) +
        title +
        subtitle +
        buttons +
        gaps.fold(0.0, (a, b) => a + b);

    // Two dp of safety for rounding in the text layout.
    var free = available - used(baseScene) - 2;
    if (free < 0) {
      return _PortraitPlan(
        m: m,
        sceneTop: _SceneBlock.sceneTopFor(m, textBlock, baseScene),
        sceneHeight: baseScene,
        gaps: gaps,
        fits: false,
      );
    }
    // 1. A taller scene.
    final grow = math.min(free, baseScene * _sceneGrowth);
    final sceneHeight = baseScene + grow;
    free = available - used(sceneHeight) - 2;
    // 2. The gaps between the groups, each at most _maxBand of the height
    //    (weights: scene and title get less, the buttons and the space
    //    under them more, so they move down).
    const weights = [0.6, 1.0, 0.6, 0.5, 1.2, 1.0];
    final cap = screenHeight * _maxBand;
    for (var round = 0; round < 4 && free > 0.5; round++) {
      final open = [
        for (var i = 0; i < gaps.length; i++)
          if (gaps[i] < cap - 0.01) i,
      ];
      if (open.isEmpty) break;
      final total = open.fold(0.0, (a, i) => a + weights[i]);
      var given = 0.0;
      for (final i in open) {
        final add = math.min(free * weights[i] / total, cap - gaps[i]);
        gaps[i] += add;
        given += add;
      }
      free -= given;
    }
    // 3. Still left (tall screens): to the gaps under the logo by the same
    //    weights, so the logo stays where it is on the picker.
    if (free > 0.5) {
      final total = weights.skip(1).fold(0.0, (a, w) => a + w);
      for (var i = 1; i < gaps.length; i++) {
        gaps[i] += free * weights[i] / total;
      }
    }
    return _PortraitPlan(
      m: m,
      sceneTop: _SceneBlock.sceneTopFor(m, textBlock, sceneHeight),
      sceneHeight: sceneHeight,
      gaps: gaps,
      fits: true,
    );
  }

  final _Metrics m;
  final double sceneTop;
  final double sceneHeight;

  /// logo | centre line | scene block | title | subtitle | buttons | end.
  final List<double> gaps;

  /// False: the groups need more than the screen height (large text); the
  /// page scrolls.
  final bool fits;
}

/// Width / height of the welcome scene.
double get _sceneAspect => BenaaIllustrations.welcomePortraitScene.aspectRatio;

/// Portrait (phones, and tablets held upright): the reference order and
/// proportions (R5) at the fixed sizes of D61 C ([FixedSizes]): the same
/// on every phone, larger on tablets, a little smaller only on a screen
/// too short for them (small phones), enlarged and spread
/// over the whole height (R6, [_PortraitPlan]): the logo just under the
/// status bar, the scene and the buttons lower and bigger, the bottom wave
/// band below the buttons. Scrolls only when the text is very large.
class _PortraitLayout extends StatelessWidget {
  const _PortraitLayout({required this.size, required this.actions});

  final Size size;
  final _Actions actions;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final width = size.width - padding.horizontal;
    // Text, buttons and logo: the same on every phone, larger on tablets
    // (D61 C).
    var s = FixedSizes.scale(_Metrics.referenceWidth, size);
    late _Metrics m;
    late double contentWidth;
    late double top;
    late double buttonWidth;
    late double bottom;
    late _PortraitPlan plan;
    final systemScaler = MediaQuery.textScalerOf(context);
    var textScaler = systemScaler;
    final baseScale = s;
    // A larger system font first (D58); if the groups do not fit the
    // screen with it, the text goes back to its reference size so the page
    // keeps its layout instead of scrolling.
    for (final scaler in [systemScaler, TextScaler.noScaling]) {
      textScaler = scaler;
      s = baseScale;
      // The groups must fit the height: on a short screen (small phones,
      // tablets) the scale shrinks in small steps until they do (D61 C).
      for (var step = 0; step < 8; step++) {
        // The logo keeps the size and place it has on the picker
        // ([EntryHeader]), whatever the text scale.
        m = _Metrics.portrait(
          s,
          logo: EntryHeader.logoHeight(size, padding),
          gapBelowLogo: EntryHeader.gapBelowLogo(size, padding),
        );
        contentWidth = math.min(width, _Metrics.referenceWidth * s * 1.1);
        top = EntryHeader.logoTop(size, padding);
        buttonWidth = math.min(m.buttonWidth, contentWidth - 2 * 16);
        final buttonLeft = (size.width - buttonWidth) / 2;
        bottom = math.max(
          padding.bottom,
          WelcomeWaves.bandHeight(size, buttonLeft, buttonLeft + buttonWidth) +
              BenaaSpacing.xs,
        );
        plan = _PortraitPlan.of(
          context,
          m: m,
          contentWidth: contentWidth,
          available: size.height - top - bottom,
          screenHeight: size.height,
          textScaler: textScaler,
        );
        if (plan.fits) break;
        s *= 0.95;
      }
      if (plan.fits) break;
    }
    if (!plan.fits) {
      // Large text: the page scrolls; its top edge stays under the corner
      // wave so nothing scrolls into it.
      top = math.max(
        top,
        WelcomeWaves.cornerDepth(
              size,
              BenaaSpacing.md,
              size.width - BenaaSpacing.md,
            ) +
            BenaaSpacing.xs,
      );
    }
    final g = plan.gaps;
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _TopBar(
          width: width,
          logoHeight: m.logoHeight,
          largeButton: _largeButton(size),
        ),
        SizedBox(height: g[0]),
        _CenterLine(m: m, width: contentWidth),
        SizedBox(height: g[1]),
        _SceneBlock(
          m: m,
          width: contentWidth,
          sceneTop: plan.sceneTop,
          sceneHeight: plan.sceneHeight,
          fadeSides: contentWidth < size.width - 1,
        ),
        SizedBox(height: g[2]),
        _Texts(m: m, width: contentWidth, gap: g[3]),
        SizedBox(height: g[4]),
        _Buttons(m: m, width: buttonWidth, actions: actions),
        SizedBox(height: g[5]),
      ],
    );
    final page = Padding(
      padding: EdgeInsets.only(
        top: top,
        left: padding.left,
        right: padding.right,
        bottom: bottom,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
              minWidth: constraints.maxWidth,
            ),
            // The logo at the top, where it is on the picker; the plan
            // spreads what is left over under it.
            child: Align(alignment: Alignment.topCenter, child: column),
          ),
        ),
      ),
    );
    if (textScaler == systemScaler) return page;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: textScaler),
      child: page,
    );
  }
}

/// Landscape (tablets; phones only for a moment while they rotate): texts
/// and buttons on the start side, the scene on the other side.
class _LandscapeLayout extends StatelessWidget {
  const _LandscapeLayout({required this.size, required this.actions});

  final Size size;
  final _Actions actions;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final startInset = rtl ? padding.right : padding.left;
    final endInset = rtl ? padding.left : padding.right;
    final columnWidth = size.width * 0.46 - startInset;
    // The text column is on the right in Arabic, on the left in English.
    final columnLeft = rtl ? size.width - startInset - columnWidth : startInset;
    final band = WelcomeWaves.bandHeight(
      size,
      columnLeft,
      columnLeft + columnWidth,
    );
    final bottom = math.max(padding.bottom, band + BenaaSpacing.sm);
    final available = size.height - padding.top - bottom;
    final s = math.min(
      math.min(columnWidth / 700, available / _Metrics.columnHeight),
      0.9,
    );
    final m = _Metrics(s);
    final contentWidth = math.min(columnWidth, 720 * s);
    // The scene: in the other side, between the waves.
    final sceneSide = size.width - columnWidth - startInset - endInset;
    final sceneWidth = sceneSide - 2 * BenaaSpacing.md;
    final sceneBottom = math.max(
      padding.bottom,
      WelcomeWaves.bandHeight(
            size,
            rtl ? endInset : size.width - endInset - sceneSide,
            rtl ? endInset + sceneSide : size.width - endInset,
          ) *
          0.5,
    );
    final column = Padding(
      padding: EdgeInsets.only(top: padding.top, bottom: bottom),
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                children: [
                  SizedBox(height: m.topGap * 0.5),
                  _TopBar(
                    width: columnWidth,
                    logoHeight: m.logoHeight,
                    largeButton: _largeButton(size),
                  ),
                  const Spacer(),
                  SizedBox(height: m.afterLogo),
                  _CenterLine(m: m, width: contentWidth),
                  SizedBox(height: m.afterCenterLine),
                  _Tagline(m: m, width: contentWidth),
                  SizedBox(height: m.beforeDots),
                  _PageDots(m: m),
                  const Spacer(),
                  SizedBox(height: m.beforeButtons),
                  _Texts(m: m, width: contentWidth),
                  const Spacer(),
                  SizedBox(height: m.beforeButtons),
                  _Buttons(
                    m: m,
                    width: math.min(
                      m.buttonWidth,
                      contentWidth - 2 * BenaaSpacing.md,
                    ),
                    actions: actions,
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        PositionedDirectional(
          end: endInset + BenaaSpacing.md,
          top: padding.top,
          bottom: sceneBottom,
          width: sceneWidth,
          child: Center(child: _Scene(width: sceneWidth, fadeSides: true)),
        ),
        PositionedDirectional(
          start: startInset,
          top: 0,
          bottom: 0,
          width: columnWidth,
          child: column,
        ),
      ],
    );
  }
}

/// Logo in the middle and the language button in the top corner opposite
/// the corner wave (start side: right in Arabic), level with the top of
/// the logo. When the button does not fit beside the logo (very large
/// text), it goes above it.
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.width,
    required this.logoHeight,
    required this.largeButton,
  });

  final double width;
  final double logoHeight;
  final bool largeButton;

  @override
  Widget build(BuildContext context) {
    final logoWidth = logoHeight * benaaLogoAspectRatio;
    const margin = BenaaSpacing.md;
    final free = (width - logoWidth) / 2 - margin - BenaaSpacing.xs;
    // The language name gets smaller to fit beside the logo (narrow
    // phones); it is never shortened.
    final size = LanguageToggleButton.sizeOf(
      context,
      large: largeButton,
      maxWidth: free,
    );
    final logo = BenaaLogo(height: logoHeight);
    final button = LanguageToggleButton(large: largeButton, maxWidth: free);
    final beside = free >= size.width;
    if (beside) {
      return SizedBox(
        width: width,
        // The logo image ends with a transparent strip: the next element
        // may start over it.
        height: math.max(logoHeight * (1 - _logoBottomMargin), size.height),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(top: 0, left: 0, right: 0, child: Center(child: logo)),
            PositionedDirectional(start: margin, top: 0, child: button),
          ],
        ),
      );
    }
    return _ExactWidth(
      width: width,
      child: Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: margin),
              // Above the logo: the whole width is free.
              child: LanguageToggleButton(large: largeButton),
            ),
          ),
          const SizedBox(height: BenaaSpacing.sm),
          logo,
        ],
      ),
    );
  }
}

TextStyle? _centerLineStyle(BuildContext context, _Metrics m) {
  final palette = BenaaWelcomePalette.of(BenaaTokens.of(context));
  return Theme.of(context).textTheme.titleLarge?.copyWith(
    fontSize: m.centerLineSize,
    fontWeight: BenaaFonts.extraBold,
    color: palette.heading,
    height: 1.3,
  );
}

class _CenterLine extends StatelessWidget {
  const _CenterLine({required this.m, required this.width});

  final _Metrics m;
  final double width;

  @override
  Widget build(BuildContext context) {
    final textWidth = width - 2 * BenaaSpacing.md;
    return _ExactWidth(
      width: textWidth,
      child: SharedTextBox(
        height: _centerLineHeight(
          context,
          m,
          textWidth,
          MediaQuery.textScalerOf(context),
        ),
        child: Text(
          AppLocalizations.of(context).welcomeCenterLine,
          key: const Key('welcomeCenterLine'),
          textAlign: TextAlign.center,
          style: _centerLineStyle(context, m),
        ),
      ),
    );
  }
}

TextStyle? _taglineStyle(BuildContext context, _Metrics m) {
  final palette = BenaaWelcomePalette.of(BenaaTokens.of(context));
  return Theme.of(context).textTheme.bodyLarge?.copyWith(
    fontSize: m.taglineSize,
    fontWeight: BenaaFonts.semiBold,
    color: palette.body,
    height: 1.3,
  );
}

/// The center slogan (D35, D44) where the reference shows its tagline.
class _Tagline extends StatelessWidget {
  const _Tagline({required this.m, required this.width});

  final _Metrics m;
  final double width;

  @override
  Widget build(BuildContext context) {
    final textWidth = width - 2 * BenaaSpacing.md;
    return _ExactWidth(
      width: textWidth,
      child: SharedTextBox(
        height: _taglineHeight(
          context,
          m,
          textWidth,
          MediaQuery.textScalerOf(context),
        ),
        child: Text(
          AppLocalizations.of(context).welcomeTagline,
          key: const Key('welcomeTagline'),
          textAlign: TextAlign.center,
          style: _taglineStyle(context, m),
        ),
      ),
    );
  }
}

/// Tagline and page dots over the plain top strip of the scene, as in the
/// reference. If the text grows (system text size), the scene moves down
/// so the dots stay above the characters.
class _SceneBlock extends StatelessWidget {
  const _SceneBlock({
    required this.m,
    required this.width,
    required this.sceneTop,
    required this.sceneHeight,
    required this.fadeSides,
  });

  final _Metrics m;
  final double width;

  /// Top of the scene below the top of the tagline ([sceneTopFor]).
  final double sceneTop;
  final double sceneHeight;
  final bool fadeSides;

  /// The tagline and the dots end above this share of the scene height
  /// (the dots may touch the top of the window arch, as in the reference).
  static const double _clearTop = 0.14;

  /// Share of the scene height (its faded bottom edge) under the title.
  static const double bottomOverlap = 0.016;

  /// Top of a scene of [sceneHeight] under a tagline and dots of
  /// [textBlock] height.
  static double sceneTopFor(_Metrics m, double textBlock, double sceneHeight) =>
      math.max(m.sceneLead, textBlock - _clearTop * sceneHeight);

  @override
  Widget build(BuildContext context) {
    return _ExactWidth(
      width: width,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Padding(
            padding: EdgeInsets.only(top: sceneTop),
            // The faded bottom edge of the scene may lie under the title
            // (as in the reference): the block ends [bottomOverlap]
            // before the scene does.
            child: SizedBox(
              height: sceneHeight * (1 - bottomOverlap),
              child: OverflowBox(
                alignment: Alignment.topCenter,
                maxHeight: sceneHeight,
                child: _Scene(
                  width: width,
                  height: sceneHeight,
                  fadeSides: fadeSides,
                ),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Tagline(m: m, width: width),
              SizedBox(height: m.beforeDots),
              _PageDots(m: m),
            ],
          ),
        ],
      ),
    );
  }
}

/// The painted scene, faded into the background at the top and bottom
/// edges (and at the sides when it is narrower than the screen). Never
/// mirrored. Decorative. A [height] above the scene's own aspect makes it
/// cover the box (a little of the shelf and the cupboard is cut at the
/// sides; the characters stay whole).
class _Scene extends StatelessWidget {
  const _Scene({required this.width, required this.fadeSides, this.height});

  final double width;
  final double? height;
  final bool fadeSides;

  @override
  Widget build(BuildContext context) {
    // Alpha masks: only the opacity of the colours matters.
    final mask = BenaaTokens.of(context).ink;
    final clear = mask.withValues(alpha: 0);
    final natural = width / _sceneAspect;
    final h = height ?? natural;
    Widget scene = h > natural + 0.5
        ? BenaaIllustration(
            BenaaIllustrations.welcomePortraitScene,
            key: const Key('deco_welcomeScene'),
            width: width,
            height: h,
            fit: BoxFit.cover,
          )
        : BenaaIllustration(
            BenaaIllustrations.welcomePortraitScene,
            key: const Key('deco_welcomeScene'),
            width: width,
          );
    scene = ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [clear, mask, mask, clear],
        stops: const [0, 0.07, 0.95, 1],
      ).createShader(bounds),
      child: scene,
    );
    if (fadeSides) {
      // Tablets: the picture is narrower than the screen; its sides melt
      // into the background over a wide, eased band so no edge of the
      // picture shows (BK-105, review 2026-12-07).
      final half = mask.withValues(alpha: 0.5);
      final most = mask.withValues(alpha: 0.85);
      scene = ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => LinearGradient(
          colors: [clear, half, most, mask, mask, most, half, clear],
          stops: const [0, 0.1, 0.16, 0.22, 0.78, 0.84, 0.9, 1],
        ).createShader(bounds),
        child: scene,
      );
    }
    return scene;
  }
}

TextStyle? _titleStyle(BuildContext context, _Metrics m) {
  final palette = BenaaWelcomePalette.of(BenaaTokens.of(context));
  return Theme.of(context).textTheme.headlineMedium?.copyWith(
    fontSize: m.titleSize,
    fontWeight: BenaaFonts.extraBold,
    color: palette.heading,
    height: 1.25,
  );
}

TextStyle? _subtitleStyle(BuildContext context, _Metrics m) {
  final palette = BenaaWelcomePalette.of(BenaaTokens.of(context));
  return Theme.of(context).textTheme.bodyLarge
      ?.copyWith(fontSize: m.subtitleSize, color: palette.body, height: 1.15);
}

/// Height of the centre line in the tallest app language.
double _centerLineHeight(
  BuildContext context,
  _Metrics m,
  double width,
  TextScaler scaler,
) => tallestInAppLanguages(
  (l10n, direction) => measureTextHeight(
    l10n.welcomeCenterLine,
    style: _centerLineStyle(context, m),
    width: width,
    direction: direction,
    textScaler: scaler,
  ),
);

/// Height of the tagline in the tallest app language.
double _taglineHeight(
  BuildContext context,
  _Metrics m,
  double width,
  TextScaler scaler,
) => tallestInAppLanguages(
  (l10n, direction) => measureTextHeight(
    l10n.welcomeTagline,
    style: _taglineStyle(context, m),
    width: width,
    direction: direction,
    textScaler: scaler,
  ),
);

/// Height of the title in the tallest app language.
double _titleHeight(
  BuildContext context,
  _Metrics m,
  double width,
  TextScaler scaler,
) => tallestInAppLanguages(
  (l10n, direction) => measureTextHeight(
    l10n.welcomeTitle,
    style: _titleStyle(context, m),
    width: width,
    direction: direction,
    textScaler: scaler,
  ),
);

/// Height of the subtitle in the tallest app language, each language in
/// its own box width ([_subtitleWidth]).
double _subtitleHeight(
  BuildContext context,
  _Metrics m,
  double width,
  TextScaler scaler,
) => tallestInAppLanguages(
  (l10n, direction) => measureTextHeight(
    l10n.welcomeSubtitle,
    style: _subtitleStyle(context, m),
    width: _subtitleWidth(
      context,
      m,
      width,
      textScaler: scaler,
      text: l10n.welcomeSubtitle,
      direction: direction,
    ),
    direction: direction,
    textScaler: scaler,
  ),
);

/// Width of the subtitle box: the narrowest width that keeps the text on
/// as few lines as the full [max] width allows, and on at least two lines
/// as in the reference. The lines are then of about the same length, so a
/// single word never stays alone on the last line (phone test 2026-12-08).
double _subtitleWidth(
  BuildContext context,
  _Metrics m,
  double max, {
  TextScaler? textScaler,
  String? text,
  TextDirection? direction,
}) {
  final subtitle = text ?? AppLocalizations.of(context).welcomeSubtitle;
  final style = _subtitleStyle(context, m);
  final scaler = textScaler ?? MediaQuery.textScalerOf(context);
  final textDirection = direction ?? Directionality.of(context);
  int lines(double width) {
    final painter = TextPainter(
      text: TextSpan(text: subtitle, style: style),
      textAlign: TextAlign.center,
      textDirection: textDirection,
      textScaler: scaler,
    )..layout(maxWidth: width);
    final count = painter.computeLineMetrics().length;
    painter.dispose();
    return count;
  }

  final target = math.max(lines(max), 2);
  var tooNarrow = 0.0;
  var wideEnough = max;
  while (wideEnough - tooNarrow > 1) {
    final mid = (tooNarrow + wideEnough) / 2;
    if (lines(mid) > target) {
      tooNarrow = mid;
    } else {
      wideEnough = mid;
    }
  }
  // A little slack so rounding never pushes a word to a new line.
  return math.min(max, wideEnough + 2);
}

/// Big title and the two-line subtitle, [gap] apart.
class _Texts extends StatelessWidget {
  const _Texts({required this.m, required this.width, this.gap});

  final _Metrics m;
  final double width;

  /// Between title and subtitle; null = the reference gap.
  final double? gap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textWidth = width - 2 * BenaaSpacing.md;
    final scaler = MediaQuery.textScalerOf(context);
    return _ExactWidth(
      width: textWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SharedTextBox(
            height: _titleHeight(context, m, textWidth, scaler),
            child: Text(
              l10n.welcomeTitle,
              key: const Key('welcomeTitle'),
              textAlign: TextAlign.center,
              style: _titleStyle(context, m),
            ),
          ),
          SizedBox(height: gap ?? m.afterTitle),
          SharedTextBox(
            height: _subtitleHeight(context, m, textWidth, scaler),
            child: _ExactWidth(
              width: _subtitleWidth(context, m, textWidth),
              child: Text(
                l10n.welcomeSubtitle,
                key: const Key('welcomeSubtitle'),
                textAlign: TextAlign.center,
                style: _subtitleStyle(context, m),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

TextStyle? _buttonStyle(BuildContext context, _Metrics m) =>
    Theme.of(context).textTheme.titleLarge
        ?.copyWith(fontSize: m.buttonLabelSize, height: 1.2);

/// "Start now" and "sign in": the app's own pill buttons ([GradientButton]
/// and [SecondaryButton], rule R7) – same height, label size and weight,
/// text only, the label in the middle of the pill (user choice V3, phone
/// test 2026-12-08).
class _Buttons extends StatelessWidget {
  const _Buttons({required this.m, required this.width, required this.actions});

  final _Metrics m;

  /// Width of the pills.
  final double width;
  final _Actions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = _buttonStyle(context, m);
    return _ExactWidth(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GradientButton(
            key: const Key('getStartedButton'),
            label: l10n.welcomeGetStarted,
            // D69 (user 2026-12-09: "Icons like the ref"): the icons of the
            // reference BK-103_01, at the end side (D46).
            icon: Icons.chevron_right_rounded,
            centerLabel: true,
            height: m.buttonHeight,
            textStyle: style,
            horizontalPadding: BenaaSpacing.md,
            onPressed: actions.onGetStarted,
          ),
          SizedBox(height: m.betweenButtons),
          SecondaryButton(
            key: const Key('signInButton'),
            label: l10n.welcomeSignIn,
            icon: Icons.person_outline_rounded,
            mirrorIconInRtl: false,
            centerLabel: true,
            height: m.buttonHeight,
            textStyle: style,
            horizontalPadding: BenaaSpacing.md,
            onPressed: actions.onSignIn,
          ),
        ],
      ),
    );
  }
}

/// Page dots of the welcome pages (only page 1 exists for now). The
/// current page is on the start side (right in Arabic, D46).
class _PageDots extends StatelessWidget {
  const _PageDots({required this.m});

  final _Metrics m;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final palette = BenaaWelcomePalette.of(tokens);
    const current = 0;
    final outline = palette.waveOutline;
    return Semantics(
      label: l10n.pageIndicatorLabel(current + 1, WelcomeScreen.pageCount),
      child: ExcludeSemantics(
        child: Row(
          key: const Key('welcomePageDots'),
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < WelcomeScreen.pageCount; i++)
              Container(
                margin: EdgeInsets.symmetric(horizontal: m.dotGap / 2),
                width: m.dotSize,
                height: m.dotSize,
                decoration: BoxDecoration(
                  color: i == current ? palette.dotActive : palette.dotInactive,
                  shape: BoxShape.circle,
                  border: outline == null
                      ? null
                      : Border.all(color: outline, width: 1.5),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A box of exactly [width] (or less, if the parent is narrower) whose
/// intrinsic height is measured at that width. `SizedBox(width: ...)`
/// would measure its child at the width of the parent, which is wrong for
/// wrapping texts inside the `IntrinsicHeight` of the layouts.
class _ExactWidth extends SingleChildRenderObjectWidget {
  const _ExactWidth({required this.width, super.child});

  final double width;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderExactWidth(width);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderExactWidth renderObject,
  ) {
    renderObject.width = width;
  }
}

class _RenderExactWidth extends RenderProxyBox {
  _RenderExactWidth(this._width);

  double _width;
  set width(double value) {
    if (value == _width) return;
    _width = value;
    markNeedsLayout();
  }

  double _widthIn(double max) => math.max(0, math.min(_width, max));

  @override
  double computeMinIntrinsicWidth(double height) => _width;

  @override
  double computeMaxIntrinsicWidth(double height) => _width;

  @override
  double computeMinIntrinsicHeight(double width) =>
      child?.getMinIntrinsicHeight(_widthIn(width)) ?? 0;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      child?.getMaxIntrinsicHeight(_widthIn(width)) ?? 0;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final w = _widthIn(constraints.maxWidth);
    final childSize =
        child?.getDryLayout(constraints.copyWith(minWidth: w, maxWidth: w)) ??
        Size.zero;
    return constraints.constrain(Size(w, childSize.height));
  }

  @override
  void performLayout() {
    final w = _widthIn(constraints.maxWidth);
    final child = this.child;
    if (child == null) {
      size = constraints.constrain(Size(w, 0));
      return;
    }
    child.layout(
      constraints.copyWith(minWidth: w, maxWidth: w),
      parentUsesSize: true,
    );
    size = constraints.constrain(Size(w, child.size.height));
  }
}
