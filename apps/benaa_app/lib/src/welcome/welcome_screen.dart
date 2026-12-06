import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/benaa_logo.dart';
import '../common/feedback.dart';
import '../common/gradient_button.dart';
import '../common/illustrations.dart';
import '../common/language_switch.dart';
import '../common/scene_waves.dart';

/// Welcome screen (reference BK-032_01). Free orientation (D8).
///
/// Landscape: the hero scene fills the end side (left in Arabic, as in the
/// reference) and fades out towards the text column, which it never
/// enters; the app's waves are painted over the hero corners (D38).
/// Portrait: language bar on top, then the hero, then text and buttons.
/// English mirrors the composition (hero on the right, scene flipped so the
/// child stays on the outer side).
///
/// BK-095: the language switch sits in the top start corner, inside the
/// safe area, on the text side (away from the hero and the big corner
/// wave); space is reserved for it so it never covers the hero, the logo,
/// a wave or text.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, this.onGetStarted});

  /// Opens child mode (route C01). Null when the Skill Building module is
  /// switched off in this build: the button then says "coming soon".
  final VoidCallback? onGetStarted;

  static const int _pageCount = 3;

  void _getStarted(BuildContext context) {
    final open = onGetStarted;
    open == null ? showComingSoon(context) : open();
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
            final short = landscape && usableHeight < 500;
            final scale = landscape
                ? math
                      .min(size.width / 1194, usableHeight / 760)
                      .clamp(0.45, 1.3)
                : math
                      .min(size.width / 560, usableHeight / 1100)
                      .clamp(0.6, 1.2);
            final content = _WelcomeContent(
              scale: scale,
              short: short,
              onGetStarted: () => _getStarted(context),
              onSignIn: () => _signIn(context),
            );
            return landscape
                ? _LandscapeLayout(size: size, content: content, short: short)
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
    required this.alignment,
    required this.fadeTowards,
    required this.fadeStart,
  });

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
    // Alpha mask: only the opacity of the colours matters.
    final mask = BenaaTokens.of(context).ink;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        begin: begin,
        end: end,
        colors: [mask, mask, mask.withValues(alpha: 0)],
        stops: [0, fadeStart, 1],
      ).createShader(bounds),
      child: BenaaIllustration(
        key: const Key('deco_welcomeHero'),
        BenaaIllustrations.welcomeHero,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        alignment: alignment,
        // Child on the outer side in both languages.
        mirrorInLtr: true,
      ),
    );
  }
}

/// Margin around the language switch (inside the safe area).
const double _switchMargin = BenaaSpacing.md;

/// Tablets get the large language switch.
bool _largeSwitch(Size size) => size.shortestSide >= BenaaBreakpoints.medium;

/// Height reserved at the top of the safe area for the language switch.
double _switchBand(Size size) =>
    LanguageSwitch.heightFor(large: _largeSwitch(size)) + 2 * _switchMargin;

/// Language switch in the top start corner of the safe area.
class _LanguageCorner extends StatelessWidget {
  const _LanguageCorner({required this.size});

  final Size size;

  @override
  Widget build(BuildContext context) {
    return PositionedDirectional(
      start: 0,
      top: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: _switchMargin + BenaaSpacing.xs,
            top: _switchMargin,
          ),
          child: LanguageSwitch(large: _largeSwitch(size)),
        ),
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

  /// Phones in landscape: compact text column.
  final bool short;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // The text column and the hero share the width without overlapping;
    // the column keeps its share next to a notch.
    final padding = MediaQuery.paddingOf(context);
    final startInset = rtl ? padding.right : padding.left;
    final textWidth = size.width * (short ? 0.44 : 0.42) + startInset;
    final heroWidth = size.width - textWidth;
    // Clear of the orange waves in the bottom start corner.
    final bottomClear = size.height * (short ? 0.1 : 0.08);
    return Stack(
      fit: StackFit.expand,
      children: [
        PositionedDirectional(
          end: 0,
          top: 0,
          bottom: 0,
          width: heroWidth,
          child: _Hero(
            // Keeps the child and the specialist in view (the image is
            // wider than the area); mirrored with the image in English.
            alignment: const Alignment(-0.45, 0.5),
            fadeTowards: rtl ? AxisDirection.right : AxisDirection.left,
            fadeStart: 0.82,
          ),
        ),
        SceneWaves(layout: SceneWaveLayout.welcome, mirror: !rtl),
        PositionedDirectional(
          start: 0,
          top: 0,
          bottom: 0,
          width: textWidth,
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                top: _switchBand(size) - _switchMargin,
                bottom: bottomClear,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: short ? BenaaSpacing.md : BenaaSpacing.lg,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(child: content),
                  ),
                ),
              ),
            ),
          ),
        ),
        _LanguageCorner(size: size),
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
    final padding = MediaQuery.paddingOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomMultiChildLayout(
          delegate: _PortraitDelegate(
            // Language band, then the hero below it (never under the
            // switch).
            heroTop: padding.top + _switchBand(size),
            // Clear of the thin bottom waves.
            bottomClear: math.max(size.width * 0.12, padding.bottom),
            side: BenaaSpacing.lg,
          ),
          children: [
            LayoutId(
              id: _PortraitPart.hero,
              child: const _Hero(
                alignment: Alignment(-0.3, 0.7),
                fadeTowards: AxisDirection.down,
                fadeStart: 0.78,
              ),
            ),
            LayoutId(
              id: _PortraitPart.waves,
              child: SceneWaves(
                layout: SceneWaveLayout.welcomePortrait,
                mirror: !rtl,
              ),
            ),
            LayoutId(id: _PortraitPart.content, child: content),
          ],
        ),
        _LanguageCorner(size: size),
      ],
    );
  }
}

enum _PortraitPart { hero, waves, content }

/// Portrait: the text block keeps its natural height; the hero takes the
/// space left above it (at most 36 % of the screen height), so nothing
/// scrolls or overlaps on any phone or tablet.
class _PortraitDelegate extends MultiChildLayoutDelegate {
  _PortraitDelegate({
    required this.heroTop,
    required this.bottomClear,
    required this.side,
  });

  final double heroTop;
  final double bottomClear;
  final double side;

  @override
  void performLayout(Size size) {
    layoutChild(_PortraitPart.waves, BoxConstraints.tight(size));
    positionChild(_PortraitPart.waves, Offset.zero);
    final content = layoutChild(
      _PortraitPart.content,
      BoxConstraints(maxWidth: math.max(0, size.width - 2 * side)),
    );
    final available = size.height - heroTop - bottomClear;
    final gap = size.height * 0.02;
    final hero = (available - content.height - 2 * gap).clamp(
      size.height * 0.16,
      size.height * 0.36,
    );
    layoutChild(
      _PortraitPart.hero,
      BoxConstraints.tight(Size(size.width, hero)),
    );
    positionChild(_PortraitPart.hero, Offset(0, heroTop));
    // Text block centred in the space below the hero.
    final rest = available - hero;
    positionChild(
      _PortraitPart.content,
      Offset(
        (size.width - content.width) / 2,
        heroTop + hero + math.max(0, (rest - content.height) / 2),
      ),
    );
  }

  @override
  bool shouldRelayout(_PortraitDelegate oldDelegate) =>
      oldDelegate.heroTop != heroTop ||
      oldDelegate.bottomClear != bottomClear ||
      oldDelegate.side != side;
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
    // One spacing unit: 12 dp at the reference scale, 6 dp on short phones.
    final gap = short ? BenaaSpacing.xs : 12 * s;
    final buttonHeight = math.max(60 * s, BenaaSizes.minTouchTarget);
    final getStarted = GradientButton(
      key: const Key('getStartedButton'),
      label: l10n.welcomeGetStarted,
      icon: Icons.chevron_right_rounded,
      height: buttonHeight,
      horizontalPadding: short ? BenaaSpacing.md : BenaaSpacing.lg,
      textStyle: textTheme.titleLarge?.copyWith(fontSize: _font(24, 15)),
      onPressed: onGetStarted,
    );
    final signIn = OutlinedButton(
      key: const Key('signInButton'),
      style: OutlinedButton.styleFrom(
        minimumSize: Size(BenaaSizes.minTouchTarget, buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: BenaaSpacing.md),
        backgroundColor: tokens.surfaceCard.withValues(alpha: 0.85),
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
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              l10n.welcomeSignIn,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: textTheme.titleMedium?.copyWith(
                fontSize: _font(21, 14),
                fontWeight: BenaaFonts.bold,
                color: tokens.ink,
              ),
            ),
          ),
          const SizedBox(width: BenaaSpacing.sm),
          Icon(
            Icons.person_outline_rounded,
            color: tokens.ink,
            size: _font(26, 20),
          ),
        ],
      ),
    );
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: short ? double.infinity : math.max(400 * s, 300),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: BenaaLogo(height: short ? 48 : math.max(200 * s, 72))),
          SizedBox(height: gap),
          Text(
            l10n.welcomeCenterLine,
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(
              fontSize: _font(26, 15),
              fontWeight: BenaaFonts.bold,
              color: tokens.primaryDark,
              height: 1.3,
            ),
          ),
          SizedBox(height: gap * 0.25),
          Text(
            l10n.welcomeTagline,
            key: const Key('welcomeTagline'),
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(
              fontSize: _font(19, 13),
              color: tokens.inkMuted,
              height: 1.3,
            ),
          ),
          SizedBox(height: gap),
          Center(
            child: _PageDots(
              current: 0,
              count: WelcomeScreen._pageCount,
              size: math.max(12 * s, 8),
            ),
          ),
          SizedBox(height: gap),
          Text(
            l10n.welcomeTitle,
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium?.copyWith(
              fontSize: _font(36, 18),
              fontWeight: BenaaFonts.bold,
              color: tokens.ink,
              height: 1.25,
            ),
          ),
          SizedBox(height: gap * 0.5),
          Center(
            child: ConstrainedBox(
              // Breaks the subtitle in two balanced lines as in the
              // reference.
              constraints: BoxConstraints(
                maxWidth: short
                    // Phones in landscape: one line.
                    ? double.infinity
                    // Two balanced lines: about 13 (Arabic) or 16.5
                    // (English) times the font size.
                    : _font(21, 13) *
                          (Localizations.localeOf(context).languageCode == 'ar'
                              ? 13
                              : 16.5),
              ),
              child: Text(
                l10n.welcomeSubtitle,
                key: const Key('welcomeSubtitle'),
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(
                  fontSize: _font(21, 13),
                  color: tokens.inkMuted,
                  height: 1.4,
                ),
              ),
            ),
          ),
          SizedBox(height: gap * 2),
          if (short)
            // Phones in landscape: both buttons on one row (primary first).
            Row(
              children: [
                Expanded(child: getStarted),
                const SizedBox(width: BenaaSpacing.sm),
                Expanded(child: signIn),
              ],
            )
          else ...[
            getStarted,
            SizedBox(height: gap * 1.2),
            signIn,
          ],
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
        // Current page dot on the start side: right in Arabic (D46).
        child: Row(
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
