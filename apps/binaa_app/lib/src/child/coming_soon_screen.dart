import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../common/gradient_button.dart';
import '../common/illustrations.dart';
import '../common/secondary_button.dart';
import '../demo/demo_child_profile.dart';
import 'child_home_screen.dart';
import 'child_widgets.dart';

/// C-COMING – the one generic "coming soon" page of child mode (BK-101,
/// reference BK-101_01), shown inside the child shell (the rail stays
/// visible) for every destination or tile that is not developed yet.
///
/// Layout: a header pill (avatar, greeting, journey stage without a
/// percentage, D23) and a large rounded card: an update pill with a bell,
/// the title between two laurels, a short explanation, a "look forward"
/// pill with sparkles and two buttons: back to home (primary) and explore
/// the current activities (secondary, skills world). The card shows the
/// coming-soon scene delivered for BK-101.
///
/// D46: text on the start side, the scene on the end side (left in
/// Arabic, as in the reference); the scene image is never mirrored (its
/// sign carries Arabic text).
/// Tablets scale the reference sizes (content 1076 x 700 dp) like the
/// child home; phones (short side < 600) use a compact variant. Text that
/// does not fit (large system text) shrinks instead of overflowing.
class ComingSoonScreen extends ConsumerWidget {
  const ComingSoonScreen({
    super.key,
    required this.compact,
    required this.onBackHome,
    required this.onExplore,
    this.profile,
  });

  /// Phone layout (short side < 600).
  final bool compact;

  /// Opens the child home (C01).
  final VoidCallback onBackHome;

  /// Opens the skills world (C02).
  final VoidCallback onExplore;

  /// Child shown; the current child (`currentChildProvider`) when null.
  final DemoChildProfile? profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DemoChildProfile shown = profile ?? ref.watch(currentChildProvider);
    final f = BinaaFixedSizes.factor(MediaQuery.sizeOf(context));
    return LayoutBuilder(
      key: const Key('comingSoonScreen'),
      builder: (context, constraints) {
        final m = _Metrics(constraints.biggest, compact: compact, f: f);
        final home = HomeSizes(f, constraints.biggest, compact: compact);
        return Padding(
          padding: EdgeInsets.fromLTRB(
            m.padSide,
            m.padTop,
            m.padSide,
            m.padBottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The greeting of the child home (C01), same sizes (D61).
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: ChildGreeting(
                  key: const Key('comingSoonHeader'),
                  profile: shown,
                  m: home,
                  startPadding: 0,
                ),
              ),
              SizedBox(height: m.gapHeaderCard),
              Expanded(
                child: _ComingSoonCard(
                  m: m,
                  onBackHome: onBackHome,
                  onExplore: onExplore,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The coming-soon card alone, for the portrait coming-soon page outside
/// child mode (BK-103: parent and specialist cards of the picker A04).
///
/// The same card, scene, laurels and texts as [ComingSoonScreen], stacked
/// in one column for portrait (texts, scene, button) and without the
/// child header. Only "back to home" is shown ([onBackHome]); there is no
/// "explore" button outside child mode.
class ComingSoonPortraitCard extends StatelessWidget {
  const ComingSoonPortraitCard({
    super.key,
    required this.compact,
    required this.onBackHome,
  });

  /// Phone layout (short side < 600).
  final bool compact;

  /// Back to the page that opened this one (the picker A04).
  final VoidCallback onBackHome;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Upright: texts above the scene, sized like a landscape page of
        // the same width on tablets. Tablets held sideways keep the row
        // of the child page.
        final size = constraints.biggest;
        final vertical = size.height > size.width;
        final m = _Metrics(
          compact || !vertical ? size : Size(size.width, size.width * 0.65),
          compact: compact,
          f: BinaaFixedSizes.factor(MediaQuery.sizeOf(context)),
        );
        return _ComingSoonCard(
          m: m,
          onBackHome: onBackHome,
          vertical: vertical,
        );
      },
    );
  }
}

/// Sizes of the page: reference sizes x [scale] on tablets; on phones the
/// sizes of the reference on a 393-dp phone x [f] (D61, D69).
class _Metrics {
  factory _Metrics(Size size, {required bool compact, double f = 1}) {
    if (compact) return _Metrics._(size, true, 0.62, 0, f);
    final s = math
        .min(size.width / _refWidth, size.height / _refHeight)
        .clamp(0.6, 1.3);
    final extra = math.max(0.0, size.height - _refHeight * s);
    return _Metrics._(size, false, s, extra, f);
  }

  _Metrics._(this.size, this.compact, this.scale, this.extra, this.f);

  static const double _refWidth = 1076;
  static const double _refHeight = 700;

  final Size size;
  final bool compact;
  final double scale;

  /// D61 factor (1 on the 393-dp phone).
  final double f;

  /// Height beyond the reference proportions (tall tablets).
  final double extra;

  double get padSide => compact ? BinaaSpacing.sm * f : BinaaSpacing.lg * scale;
  double get padTop =>
      compact ? BinaaSpacing.sm : BinaaSpacing.sm * scale + extra * 0.08;

  /// Tablets: room for the front wave of the shell (as on the child home).
  double get padBottom => compact ? BinaaSpacing.sm : 28 * scale + extra * 0.16;

  double get gapHeaderCard =>
      compact ? BinaaSpacing.sm : 22 * scale + extra * 0.08;

  double get cardRadius => compact ? BinaaRadius.lg : 36 * scale;
  double get cardPadding => compact ? 10 * f : 28 * scale;
  double get gapTextPicture => compact ? BinaaSpacing.sm + 4 : 28 * scale;
  double get gapRowButtons => compact ? BinaaSpacing.sm + 2 : 24 * scale;
  double get buttonHeight => math.max(compact ? 56 * f : 62 * scale, 48);
  double get buttonGap => compact ? BinaaSpacing.sm + 4 : 24 * scale;

  /// Font size: reference size x scale, never below [min].
  double font(double reference, [double min = BinaaTypeScale.childMinimum]) =>
      math.max(reference * scale, min);
}

/// The large rounded card: title and explanation on the start side, the
/// waving boy on the end side, the two buttons below.
class _ComingSoonCard extends StatelessWidget {
  const _ComingSoonCard({
    required this.m,
    required this.onBackHome,
    this.onExplore,
    this.vertical = false,
  });

  final _Metrics m;
  final VoidCallback onBackHome;

  /// Opens the skills world; null hides the button (portrait page).
  final VoidCallback? onExplore;

  /// Texts above the scene (portrait page) instead of beside it.
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final buttonStyle = textTheme.titleMedium?.copyWith(
      fontSize: m.compact
          ? BinaaChildTypeScale.buttonSmall * m.f
          : m.font(24, 16),
    );
    // Icons as large as in the reference (D69).
    final buttonIcon = (buttonStyle?.fontSize ?? 16) * 1.6;
    final buttons = LayoutBuilder(
      builder: (context, constraints) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: m.buttonHeight + 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: constraints.maxWidth,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: GradientButton(
                    key: const Key('comingSoonBackHomeButton'),
                    label: l10n.comingSoonBackHome,
                    icon: Icons.home_rounded,
                    mirrorIconInRtl: false,
                    height: m.buttonHeight,
                    textStyle: buttonStyle,
                    iconSize: buttonIcon,
                    horizontalPadding: m.compact
                        ? BinaaSpacing.sm
                        : BinaaSpacing.lg,
                    onPressed: onBackHome,
                  ),
                ),
                if (onExplore case final explore?) ...[
                  SizedBox(width: m.buttonGap),
                  Expanded(
                    child: SecondaryButton(
                      key: const Key('comingSoonExploreButton'),
                      label: l10n.comingSoonExplore,
                      icon: Icons.sports_esports_rounded,
                      mirrorIconInRtl: false,
                      height: m.buttonHeight,
                      textStyle: buttonStyle,
                      iconSize: buttonIcon,
                      horizontalPadding: m.compact
                          ? BinaaSpacing.sm
                          : BinaaSpacing.lg,
                      onPressed: explore,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    final text = LayoutBuilder(
      builder: (context, constraints) => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: constraints.maxWidth,
            child: _TextColumn(m: m),
          ),
        ),
      ),
    );
    return SoftCard(
      key: const Key('comingSoonCard'),
      radius: m.cardRadius,
      padding: EdgeInsets.all(m.cardPadding),
      child: Column(
        mainAxisAlignment: vertical
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (vertical) ...[
            // Texts at their own height (shrunk if needed), the scene
            // below them; the free height goes above and below the group.
            Flexible(
              flex: 30,
              child: LayoutBuilder(
                builder: (context, constraints) => FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: constraints.maxWidth,
                    child: _TextColumn(m: m, lookForward: true),
                  ),
                ),
              ),
            ),
            SizedBox(height: m.gapTextPicture),
            Flexible(
              flex: 30,
              child: const _SceneWithSign(key: Key('comingSoonPicture')),
            ),
          ] else
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Tablets give the scene a little more room (reference).
                  Expanded(flex: 19, child: text),
                  SizedBox(width: m.gapTextPicture),
                  Expanded(flex: 23, child: _Scene(m: m)),
                ],
              ),
            ),
          SizedBox(height: m.gapRowButtons),
          buttons,
        ],
      ),
    );
  }
}

/// The coming-soon scene (boy with boxes, sign and flag, delivered for
/// BK-101), 1448 x 1062, transparent. The word on the sign was painted
/// out in the repository (coming_soon_scene_blank.png, until AR-020
/// arrives); the app writes it in the language shown ([_SignText]).
const IllustrationSpec _comingSoonScene = IllustrationSpec(
  requestId: 'BK-101',
  directory: 'assets/illustrations/scenes',
  fileName: 'coming_soon_scene_blank.png',
  aspectRatio: 1448 / 1062,
  contentBounds: Rect.fromLTRB(0.008, 0.055, 0.99, 0.946),
);

/// Laurel branches on each side of the title (BK-101), transparent.
const IllustrationSpec _laurelLeft = IllustrationSpec(
  requestId: 'BK-101',
  directory: 'assets/illustrations/decor',
  fileName: 'laurel_left.png',
  aspectRatio: 420 / 764,
);
const IllustrationSpec _laurelRight = IllustrationSpec(
  requestId: 'BK-101',
  directory: 'assets/illustrations/decor',
  fileName: 'laurel_right.png',
  aspectRatio: 420 / 759,
);

/// Update pill with a bell, the title between two laurels, the
/// explanation and the "look forward" pill with sparkles (reference
/// BK-101_01). Phones hide the "look forward" pill (more room for the
/// title and the explanation).
class _TextColumn extends StatelessWidget {
  const _TextColumn({required this.m, this.lookForward = false});

  final _Metrics m;

  /// Show the "look forward" pill on phones too (portrait page).
  final bool lookForward;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final standard = tokens.mode == BinaaThemeMode.standard;
    final highContrast = tokens.mode == BinaaThemeMode.highContrast;
    final s = m.compact ? 0.75 * m.f : m.scale;
    final titleSize = m.compact
        ? BinaaChildTypeScale.splashWord * m.f
        : m.font(84, 38);
    final pillFont = m.compact
        ? BinaaChildTypeScale.tileLabel * m.f
        : m.font(22, 16);
    final laurelHeight = titleSize * 1.45;
    final titleColor = standard ? tokens.primaryDark : tokens.ink;
    final pillBorder = highContrast
        ? Border.all(color: tokens.outline, width: tokens.outlineWidth)
        : null;

    final badge = Container(
      key: const Key('comingSoonUpdateBadge'),
      padding: EdgeInsetsDirectional.fromSTEB(22 * s, 8 * s, 18 * s, 8 * s),
      decoration: BoxDecoration(
        color: standard
            ? tokens.star.withValues(alpha: 0.14)
            : tokens.surfaceTint,
        borderRadius: BorderRadius.circular(40 * s),
        border:
            pillBorder ??
            Border.all(
              color: tokens.star.withValues(alpha: standard ? 0.55 : 0.8),
              width: 2,
            ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              l10n.comingSoonUpdateBadge,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontSize: pillFont,
                fontWeight: BinaaFonts.extraBold,
                color: titleColor,
                height: 1.3,
              ),
            ),
          ),
          SizedBox(width: 12 * s),
          ExcludeSemantics(
            child: Icon(
              Icons.notifications_active_rounded,
              color: highContrast ? tokens.ink : tokens.star,
              size: pillFont * 1.7,
            ),
          ),
        ],
      ),
    );

    // The laurels frame the title: left image on the left, right image on
    // the right, in both directions (not mirrored).
    final title = Row(
      textDirection: TextDirection.ltr,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        BinaaIllustration(
          key: const Key('deco_comingSoonLaurelLeft'),
          _laurelLeft,
          height: laurelHeight,
          showPlaceholder: false,
        ),
        SizedBox(width: 18 * s),
        Flexible(
          child: Semantics(
            header: true,
            // One line between the laurels; shrinks instead of wrapping.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                l10n.comingSoon,
                key: const Key('comingSoonTitle'),
                maxLines: 1,
                textAlign: TextAlign.center,
                style: textTheme.displaySmall?.copyWith(
                  fontSize: titleSize,
                  fontWeight: BinaaFonts.extraBold,
                  color: titleColor,
                  height: 1.3,
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 18 * s),
        BinaaIllustration(
          key: const Key('deco_comingSoonLaurelRight'),
          _laurelRight,
          height: laurelHeight,
          showPlaceholder: false,
        ),
      ],
    );

    final body = ConstrainedBox(
      // Two lines, as in the reference.
      constraints: BoxConstraints(maxWidth: m.compact ? 360 : 470 * m.scale),
      child: Text(
        l10n.comingSoonBody,
        key: const Key('comingSoonBody'),
        textAlign: TextAlign.center,
        style: textTheme.titleLarge?.copyWith(
          fontSize: m.compact ? BinaaChildTypeScale.body * m.f : m.font(32, 17),
          fontWeight: BinaaFonts.extraBold,
          color: titleColor,
          height: 1.4,
        ),
      ),
    );

    final sparkle = ExcludeSemantics(
      child: Icon(
        Icons.auto_awesome_rounded,
        color: highContrast ? tokens.ink : tokens.star,
        size: pillFont * 1.4,
      ),
    );
    final lookForward = Container(
      key: const Key('comingSoonLookForward'),
      padding: EdgeInsets.symmetric(horizontal: 24 * s, vertical: 14 * s),
      decoration: BoxDecoration(
        color: tokens.surfaceTint,
        borderRadius: BorderRadius.circular(40 * s),
        border: pillBorder,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          sparkle,
          SizedBox(width: 14 * s),
          Flexible(
            child: Text(
              l10n.comingSoonLookForward,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontSize: pillFont,
                fontWeight: BinaaFonts.extraBold,
                color: titleColor,
                height: 1.3,
              ),
            ),
          ),
          SizedBox(width: 14 * s),
          sparkle,
        ],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        badge,
        SizedBox(height: m.compact ? 4 : 10 * m.scale),
        title,
        SizedBox(height: m.compact ? 2 : 6 * m.scale),
        body,
        if (!m.compact || this.lookForward) ...[
          SizedBox(height: m.compact ? 14 : 26 * m.scale),
          lookForward,
        ],
      ],
    );
  }
}

/// The coming-soon scene on the end side of the card (left in Arabic). The
/// image itself is never mirrored (the flag carries the Binaa logo).
class _Scene extends StatelessWidget {
  const _Scene({required this.m});

  final _Metrics m;

  @override
  Widget build(BuildContext context) {
    return const Center(child: _SceneWithSign(key: Key('comingSoonPicture')));
  }
}

/// The scene with «قريبًا» / "Soon" written on its blank sign.
class _SceneWithSign extends StatelessWidget {
  const _SceneWithSign({super.key});

  /// The writing area of the sign, as fractions of the picture (measured
  /// on the 1448 x 1062 file), and its tilt.
  static const double _centerX = 857 / 1448;
  static const double _centerY = 458 / 1062;
  static const double _width = 300 / 1448;
  static const double _height = 128 / 1062;
  static const double _tilt = -9.6 * math.pi / 180;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: _comingSoonScene.aspectRatio,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          return Stack(
            children: [
              const Positioned.fill(
                child: BinaaIllustration(
                  key: Key('deco_comingSoonScene'),
                  _comingSoonScene,
                ),
              ),
              Positioned(
                left: (_centerX - _width / 2) * w,
                top: (_centerY - _height / 2) * h,
                width: _width * w,
                height: _height * h,
                child: Transform.rotate(
                  angle: _tilt,
                  child: const KeyedSubtree(
                    key: Key('onPicture_comingSoonSign'),
                    child: _SignText(),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The word on the sign, as large as the sign allows.
class _SignText extends StatelessWidget {
  const _SignText();

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final highContrast = tokens.mode == BinaaThemeMode.highContrast;
    return ExcludeSemantics(
      // The page title says the same; the sign is part of the picture.
      child: FittedBox(
        fit: BoxFit.contain,
        child: Text(
          AppLocalizations.of(context).comingSoonSign,
          key: const Key('comingSoonSign'),
          maxLines: 1,
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
            fontWeight: BinaaFonts.extraBold,
            color: highContrast ? tokens.ink : tokens.primaryDark,
            height: 1.25,
          ),
        ),
      ),
    );
  }
}
