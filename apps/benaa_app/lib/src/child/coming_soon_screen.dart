import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../common/gradient_button.dart';
import '../common/illustrations.dart';
import '../common/secondary_button.dart';
import '../demo/demo_child_profile.dart';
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
    return LayoutBuilder(
      key: const Key('comingSoonScreen'),
      builder: (context, constraints) {
        final m = _Metrics(constraints.biggest, compact: compact);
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
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: _HeaderPill(profile: shown, m: m),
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

/// Sizes of the page: reference sizes x [scale] on tablets, fixed compact
/// sizes on phones.
class _Metrics {
  factory _Metrics(Size size, {required bool compact}) {
    if (compact) return _Metrics._(size, true, 0.62, 0);
    final s = math
        .min(size.width / _refWidth, size.height / _refHeight)
        .clamp(0.6, 1.3);
    final extra = math.max(0.0, size.height - _refHeight * s);
    return _Metrics._(size, false, s, extra);
  }

  _Metrics._(this.size, this.compact, this.scale, this.extra);

  static const double _refWidth = 1076;
  static const double _refHeight = 700;

  final Size size;
  final bool compact;
  final double scale;

  /// Height beyond the reference proportions (tall tablets).
  final double extra;

  double get padSide => compact ? BenaaSpacing.sm + 4 : BenaaSpacing.lg * scale;
  double get padTop =>
      compact ? BenaaSpacing.sm : BenaaSpacing.sm * scale + extra * 0.08;

  /// Tablets: room for the front wave of the shell (as on the child home).
  double get padBottom => compact ? BenaaSpacing.sm : 28 * scale + extra * 0.16;

  double get avatar => compact ? 56 : 92 * scale;
  double get headerWidth =>
      compact ? math.min(360, size.width * 0.62) : 430 * scale;
  double get gapHeaderCard =>
      compact ? BenaaSpacing.sm : 22 * scale + extra * 0.08;

  double get cardRadius => compact ? BenaaRadius.lg : 36 * scale;
  double get cardPadding => compact ? BenaaSpacing.sm + 4 : 28 * scale;
  double get gapTextPicture => compact ? BenaaSpacing.sm + 4 : 28 * scale;
  double get gapRowButtons => compact ? BenaaSpacing.sm + 2 : 24 * scale;
  double get buttonHeight =>
      math.max(compact ? BenaaSizes.minTouchTarget : 62 * scale, 48);
  double get buttonGap => compact ? BenaaSpacing.sm + 4 : 24 * scale;

  /// Font size: reference size x scale, never below [min].
  double font(double reference, [double min = BenaaTypeScale.childMinimum]) =>
      math.max(reference * scale, min);
}

/// Avatar with a white pill: greeting, journey stage and progress bar (no
/// percentage, D23), star at the end side.
class _HeaderPill extends StatelessWidget {
  const _HeaderPill({required this.profile, required this.m});

  final DemoChildProfile profile;
  final _Metrics m;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final s = m.scale;
    final avatar = m.avatar;
    return SizedBox(
      key: const Key('comingSoonHeader'),
      width: m.headerWidth,
      height: avatar,
      child: Stack(
        children: [
          PositionedDirectional(
            start: avatar * 0.4,
            end: 0,
            top: avatar * 0.08,
            bottom: avatar * 0.08,
            child: SoftCard(
              radius: avatar,
              padding: EdgeInsetsDirectional.fromSTEB(
                avatar * 0.72,
                4 * s,
                20 * s,
                4 * s,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) => FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: SizedBox(
                    width: constraints.maxWidth,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  l10n.childGreeting(profile.gender),
                                  maxLines: 1,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontSize: m.font(24, 14),
                                    fontWeight: BenaaFonts.bold,
                                    color: tokens.ink,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                              SizedBox(height: 4 * s),
                              JourneyStageProgress(
                                profile: profile,
                                barHeight: (12 * s).clamp(6, 12),
                                gap: 4 * s,
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: m.font(16, 12),
                                  color: tokens.ink,
                                  height: 1.15,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 10 * s),
                        Icon(
                          Icons.star_rounded,
                          color: tokens.star,
                          size: m.compact ? 30 : (48 * s).clamp(30, 60),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            child: ChildAvatar(size: avatar),
          ),
        ],
      ),
    );
  }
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
      fontSize: m.compact ? BenaaTypeScale.childMinimum : m.font(24, 16),
    );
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
                    horizontalPadding: m.compact
                        ? BenaaSpacing.sm
                        : BenaaSpacing.lg,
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
                      horizontalPadding: m.compact
                          ? BenaaSpacing.sm
                          : BenaaSpacing.lg,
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
              child: KeyedSubtree(
                key: const Key('comingSoonPicture'),
                child: BenaaIllustration(
                  key: const Key('deco_comingSoonScene'),
                  _comingSoonScene,
                ),
              ),
            ),
          ] else
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Tablets give the scene a little more room (reference).
                  Expanded(flex: m.compact ? 21 : 19, child: text),
                  SizedBox(width: m.gapTextPicture),
                  Expanded(
                    flex: m.compact ? 20 : 23,
                    child: _Scene(m: m),
                  ),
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
/// BK-101), 1448 x 1062, transparent.
const IllustrationSpec _comingSoonScene = IllustrationSpec(
  requestId: 'BK-101',
  directory: 'assets/illustrations/scenes',
  fileName: 'coming_soon_scene.png',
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
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final standard = tokens.mode == BenaaThemeMode.standard;
    final highContrast = tokens.mode == BenaaThemeMode.highContrast;
    final s = m.compact ? 0.6 : m.scale;
    final titleSize = m.compact ? 38.0 : m.font(84, 38);
    final pillFont = m.compact ? BenaaTypeScale.childMinimum : m.font(22, 16);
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
                fontWeight: BenaaFonts.bold,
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
        BenaaIllustration(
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
                  fontWeight: BenaaFonts.bold,
                  color: titleColor,
                  height: 1.3,
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 18 * s),
        BenaaIllustration(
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
          fontSize: m.compact ? 17 : m.font(32, 17),
          fontWeight: BenaaFonts.bold,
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
                fontWeight: BenaaFonts.bold,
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
/// image itself is never mirrored: its sign carries Arabic text.
class _Scene extends StatelessWidget {
  const _Scene({required this.m});

  final _Metrics m;

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const Key('comingSoonPicture'),
      child: BenaaIllustration(
        key: const Key('deco_comingSoonScene'),
        _comingSoonScene,
      ),
    );
  }
}
