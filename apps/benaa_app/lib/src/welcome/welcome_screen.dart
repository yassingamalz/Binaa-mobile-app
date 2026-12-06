import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../child/child_shell.dart';
import '../common/benaa_logo.dart';
import '../common/gradient_button.dart';
import '../common/illustrations.dart';
import '../common/language_switch.dart';
import '../common/scene_waves.dart';

/// Welcome screen (reference BK-032_01). Free orientation (D8).
///
/// Landscape: the hero scene fills the end side (left in Arabic, as in the
/// reference) and fades into the background under the text column; the
/// app's waves are painted over the hero corners (D38). Portrait: hero on
/// top, text and buttons below. English mirrors the composition (hero on
/// the right, scene flipped so the child stays on the outer side).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const int _pageCount = 3;

  void _getStarted(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ChildShell()));
  }

  void _signIn(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.signInComingSoon)));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    return Scaffold(
      key: const Key('welcomeScreen'),
      backgroundColor: tokens.surface,
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: tokens.backgroundGradient),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            final padding = MediaQuery.paddingOf(context);
            final landscape = size.width > size.height;
            final usableHeight = size.height - padding.vertical;
            final scale = landscape
                ? math
                      .min(size.width * 1.08 / 1194, usableHeight / 672)
                      .clamp(0.45, 1.3)
                : math
                      .min(size.width / 560, usableHeight / 1060)
                      .clamp(0.6, 1.2);
            final content = _WelcomeContent(
              scale: scale,
              short: usableHeight < 500,
              onGetStarted: () => _getStarted(context),
              onSignIn: () => _signIn(context),
            );
            return landscape
                ? _LandscapeLayout(
                    size: size,
                    content: content,
                    short: usableHeight < 500,
                  )
                : _PortraitLayout(size: size, content: content);
          },
        ),
      ),
    );
  }
}

/// Hero scene that fades out towards [fadeTowards] (the text side).
class _Hero extends StatelessWidget {
  const _Hero({
    required this.width,
    required this.height,
    required this.alignment,
    required this.fadeTowards,
    required this.fadeStart,
  });

  final double width;
  final double height;
  final Alignment alignment;

  /// Edge that fades to transparent.
  final AxisDirection fadeTowards;

  /// Share of the size that stays fully opaque.
  final double fadeStart;

  @override
  Widget build(BuildContext context) {
    final (begin, end) = switch (fadeTowards) {
      AxisDirection.right => (Alignment.centerLeft, Alignment.centerRight),
      AxisDirection.left => (Alignment.centerRight, Alignment.centerLeft),
      AxisDirection.down => (Alignment.topCenter, Alignment.bottomCenter),
      AxisDirection.up => (Alignment.bottomCenter, Alignment.topCenter),
    };
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        begin: begin,
        end: end,
        colors: const [
          BenaaColors.white,
          BenaaColors.white,
          Colors.transparent,
        ],
        stops: [0, fadeStart, 1],
      ).createShader(bounds),
      child: BenaaIllustration(
        key: const Key('welcomeHero'),
        BenaaIllustrations.welcomeHero,
        width: width,
        height: height,
        fit: BoxFit.cover,
        alignment: alignment,
        // Child on the outer side in both languages.
        mirrorInLtr: true,
      ),
    );
  }
}

class _LandscapeLayout extends StatelessWidget {
  const _LandscapeLayout({
    required this.size,
    required this.content,
    required this.short,
  });

  final Size size;
  final Widget content;

  /// Phones in landscape: the language switch moves over the hero so it
  /// does not cover the logo.
  final bool short;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final heroWidth = size.width * 0.66;
    final textWidth = size.width * 0.42;
    return Stack(
      fit: StackFit.expand,
      children: [
        PositionedDirectional(
          end: 0,
          top: 0,
          bottom: 0,
          width: heroWidth,
          child: _Hero(
            width: heroWidth,
            height: size.height,
            // Keeps the child and the specialist in view (the image is
            // wider than the area); mirrored with the image in English.
            alignment: const Alignment(-0.5, 0.5),
            fadeTowards: rtl ? AxisDirection.right : AxisDirection.left,
            fadeStart: 0.84,
          ),
        ),
        SceneWaves(layout: SceneWaveLayout.welcome, mirror: !rtl),
        PositionedDirectional(
          start: 0,
          top: 0,
          bottom: 0,
          width: textWidth,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: BenaaSpacing.md,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(child: content),
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          start: short ? null : BenaaSpacing.sm,
          end: short ? BenaaSpacing.sm : null,
          top: 0,
          child: const SafeArea(
            child: Padding(
              padding: EdgeInsets.all(BenaaSpacing.sm),
              child: _LanguagePill(),
            ),
          ),
        ),
      ],
    );
  }
}

class _PortraitLayout extends StatelessWidget {
  const _PortraitLayout({required this.size, required this.content});

  final Size size;
  final Widget content;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final heroHeight = size.height * 0.42;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: heroHeight,
          child: _Hero(
            width: size.width,
            height: heroHeight,
            alignment: const Alignment(-0.3, 0.7),
            fadeTowards: AxisDirection.down,
            fadeStart: 0.8,
          ),
        ),
        SceneWaves(layout: SceneWaveLayout.welcomePortrait, mirror: !rtl),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final top = math.max(
                heroHeight * 0.8 - MediaQuery.paddingOf(context).top,
                56.0,
              );
              final bottom = size.height * 0.05;
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  BenaaSpacing.lg,
                  top,
                  BenaaSpacing.lg,
                  bottom,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(
                      0,
                      constraints.maxHeight - top - bottom,
                    ),
                  ),
                  child: Center(child: content),
                ),
              );
            },
          ),
        ),
        const PositionedDirectional(
          start: BenaaSpacing.sm,
          top: 0,
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(BenaaSpacing.sm),
              child: _LanguagePill(),
            ),
          ),
        ),
      ],
    );
  }
}

/// Language switch on a white pill, readable above the hero and the waves.
class _LanguagePill extends StatelessWidget {
  const _LanguagePill();

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surfaceCard,
        borderRadius: const BorderRadius.all(Radius.circular(BenaaRadius.xl)),
        boxShadow: tokens.cardShadow,
      ),
      child: const LanguageSwitch(),
    );
  }
}

class _WelcomeContent extends StatelessWidget {
  const _WelcomeContent({
    required this.scale,
    required this.short,
    required this.onGetStarted,
    required this.onSignIn,
  });

  /// Reference scale (1.0 = 11" iPad in landscape).
  final double scale;

  /// Short screens (phones in landscape): smaller logo and gaps.
  final bool short;
  final VoidCallback onGetStarted;
  final VoidCallback onSignIn;

  double _font(double reference, [double min = BenaaTypeScale.childMinimum]) =>
      math.max(reference * scale, min);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final s = scale;
    final gap = short ? 6.0 : 12 * s;
    final primaryHeight = math.max(60 * s, BenaaSizes.minTouchTarget);
    final secondaryHeight = math.max(50 * s, BenaaSizes.minTouchTarget);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: math.max(370 * s, 280)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: BenaaLogo(height: short ? 64 : math.max(200 * s, 72))),
          SizedBox(height: gap),
          Text(
            l10n.welcomeCenterLine,
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(
              fontSize: _font(24, 14),
              fontWeight: BenaaFonts.bold,
              color: tokens.primaryDark,
              height: 1.3,
            ),
          ),
          Text(
            l10n.welcomeTagline,
            key: const Key('welcomeTagline'),
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(
              fontSize: _font(19, 13),
              color: tokens.inkMuted,
              height: 1.4,
            ),
          ),
          SizedBox(height: gap * 1.2),
          Center(
            child: _PageDots(
              current: 0,
              count: WelcomeScreen._pageCount,
              size: math.max(11 * s, 8),
            ),
          ),
          SizedBox(height: gap * 1.4),
          Text(
            l10n.welcomeTitle,
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium?.copyWith(
              fontSize: _font(34, 18),
              fontWeight: BenaaFonts.bold,
              color: tokens.ink,
              height: 1.3,
            ),
          ),
          SizedBox(height: gap * 0.4),
          Center(
            child: ConstrainedBox(
              // Breaks the subtitle in two lines as in the reference.
              constraints: BoxConstraints(
                maxWidth: Localizations.localeOf(context).languageCode == 'ar'
                    ? math.max(254 * s, 220)
                    : math.max(340 * s, 260),
              ),
              child: Text(
                l10n.welcomeSubtitle,
                key: const Key('welcomeSubtitle'),
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(
                  fontSize: _font(21, 13),
                  color: tokens.inkMuted,
                  height: 1.45,
                ),
              ),
            ),
          ),
          SizedBox(height: gap * 2.4),
          GradientButton(
            key: const Key('getStartedButton'),
            label: l10n.welcomeGetStarted,
            icon: Icons.chevron_right_rounded,
            height: primaryHeight,
            textStyle: textTheme.titleLarge?.copyWith(fontSize: _font(25, 15)),
            onPressed: onGetStarted,
          ),
          SizedBox(height: gap * 1.6),
          OutlinedButton(
            key: const Key('signInButton'),
            style: OutlinedButton.styleFrom(
              minimumSize: Size(BenaaSizes.minTouchTarget, secondaryHeight),
              backgroundColor: tokens.surfaceCard.withValues(alpha: 0.6),
              foregroundColor: tokens.ink,
              side: BorderSide(
                color: tokens.mode == BenaaThemeMode.highContrast
                    ? tokens.ink
                    : tokens.primary.withValues(alpha: 0.6),
                width: tokens.outlineWidth,
              ),
            ),
            onPressed: onSignIn,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    l10n.welcomeSignIn,
                    textAlign: TextAlign.center,
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: _font(21, 14),
                      fontWeight: BenaaFonts.bold,
                      color: tokens.ink,
                    ),
                  ),
                ),
                SizedBox(width: 12 * s),
                Icon(
                  Icons.person_outline_rounded,
                  color: tokens.ink,
                  size: _font(26, 20),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Page dots of the welcome pages (only page 1 exists for now). Round dots
/// as in the reference; the current one is purple.
class _PageDots extends StatelessWidget {
  const _PageDots({
    required this.current,
    required this.count,
    required this.size,
  });

  final int current;
  final int count;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    return Semantics(
      label: l10n.pageIndicatorLabel(current + 1, count),
      child: ExcludeSemantics(
        // Current page dot on the left in both languages, as in the
        // reference (D34).
        child: Row(
          textDirection: TextDirection.ltr,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < count; i++)
              Container(
                margin: EdgeInsets.symmetric(horizontal: size * 0.35),
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: i == current ? tokens.primary : tokens.progressTrack,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
