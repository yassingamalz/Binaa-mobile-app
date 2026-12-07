import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../common/feedback.dart';
import '../common/gradient_button.dart';
import '../common/illustrations.dart';
import '../common/painted_decor.dart';
import '../demo/demo_child_profile.dart';
import 'child_nav_rail.dart';
import 'child_shell.dart';
import 'child_widgets.dart';
import 'skill_world.dart';

/// Child home (reference BK-032_03): greeting with avatar, journey stage,
/// today's training with the cheering mascot, journey statistics (no
/// streak, D23) and the 9 skill worlds (5 + 4 tiles).
///
/// BK-095: the whole screen fits without scrolling on every device of the
/// matrix, and nothing overlaps text.
/// - Tablets: the reference composition. Sizes are the reference sizes x
///   [_Metrics.scale] (1.0 = 11" iPad in landscape, content 1076 x 700 dp);
///   extra height goes to the cards, the tiles and the gaps. Both tile rows
///   span the full content width, so their edges line up with the cards.
/// - Phones (landscape, short side < 600): two columns. The start column
///   holds the greeting, today's training and the journey statistics; the
///   end column the journey stage and the 9 worlds in a 3 x 3 grid.
///   BK-096: the training card shows a small cheering mascot on its end
///   side, inside the card, next to the text (mirrored like on tablets,
///   D46).
class ChildHomeScreen extends ConsumerWidget {
  const ChildHomeScreen({super.key, required this.compact, this.profile});

  /// Phone layout (short side < 600).
  final bool compact;

  /// Child shown; the current child (`currentChildProvider`) when null.
  final DemoChildProfile? profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DemoChildProfile shown = profile ?? ref.watch(currentChildProvider);
    return LayoutBuilder(
      key: const Key('childHomeScreen'),
      builder: (context, constraints) => compact
          ? _PhoneHome(profile: shown, size: constraints.biggest)
          : _TabletHome(profile: shown, size: constraints.biggest),
    );
  }
}

/// Sizes of the tablet layout derived from the reference.
class _Metrics {
  factory _Metrics(Size size) {
    final s = math
        .min(size.width / _refWidth, size.height / _refHeight)
        .clamp(0.6, 1.3);
    final extra = math.max(0.0, size.height - _refHeight * s);
    return _Metrics._(s, extra);
  }

  _Metrics._(this.scale, this.extra);

  static const double _refWidth = 1076;
  static const double _refHeight = 700;

  final double scale;

  /// Height beyond the reference proportions (tall tablets).
  final double extra;

  double get padSide => BenaaSpacing.lg * scale;
  double get padTop => BenaaSpacing.sm * scale + extra * 0.08;
  double get padBottom => 28 * scale + extra * 0.16;

  double get avatar => 92 * scale;
  double get chipWidth => 300 * scale;

  /// Gap between the header and the cards; the mascot's head rises into it.
  double get gapHeaderCards => 22 * scale + extra * 0.08;
  double get cardsHeight => 186 * scale + extra * 0.2;
  double get journeyWidth => 360 * scale;
  double get gapCards => BenaaSpacing.lg * scale;

  /// How far the mascot's head rises above the training card (stays below
  /// the journey stage chip, which is aligned to the top of the header).
  double get mascotOverflow => gapHeaderCards + 6 * scale;

  double get gapCardsSection => 18 * scale + extra * 0.08;
  double get gapSectionTiles => 12 * scale + extra * 0.05;
  double get tileGap => BenaaSpacing.md * scale;

  /// Font size: reference size x scale, never below [min].
  double font(double reference, [double min = BenaaTypeScale.childMinimum]) =>
      math.max(reference * scale, min);
}

class _TabletHome extends StatelessWidget {
  const _TabletHome({required this.profile, required this.size});

  final DemoChildProfile profile;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final m = _Metrics(size);
    return Padding(
      padding: EdgeInsets.fromLTRB(m.padSide, m.padTop, m.padSide, m.padBottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TabletHeader(profile: profile, m: m),
          SizedBox(height: m.gapHeaderCards),
          SizedBox(
            height: m.cardsHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: m.journeyWidth,
                  child: _JourneyCard(
                    profile: profile,
                    scale: m.scale,
                    font: m.font,
                  ),
                ),
                SizedBox(width: m.gapCards),
                Expanded(
                  child: _TrainingCard(
                    profile: profile,
                    scale: m.scale,
                    font: m.font,
                    mascotOverflow: m.mascotOverflow,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: m.gapCardsSection),
          _SectionHeader(scale: m.scale, font: m.font),
          SizedBox(height: m.gapSectionTiles),
          Expanded(
            child: _TileRows(gap: m.tileGap, scale: m.scale, font: m.font),
          ),
        ],
      ),
    );
  }
}

class _TabletHeader extends StatelessWidget {
  const _TabletHeader({required this.profile, required this.m});

  final DemoChildProfile profile;
  final _Metrics m;

  @override
  Widget build(BuildContext context) {
    return Row(
      // Reference: the stage chip sits level with the top of the greeting.
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _Greeting(
            profile: profile,
            avatar: m.avatar,
            titleSize: m.font(38, 20),
            subtitleSize: m.font(20),
            gap: 20 * m.scale,
          ),
        ),
        SizedBox(width: BenaaSpacing.md * m.scale),
        Padding(
          padding: EdgeInsets.only(top: 8 * m.scale),
          child: SizedBox(
            width: m.chipWidth,
            child: JourneyStageChip(profile: profile, scale: m.scale),
          ),
        ),
      ],
    );
  }
}

/// Avatar, greeting and subtitle.
class _Greeting extends StatelessWidget {
  const _Greeting({
    required this.profile,
    required this.avatar,
    required this.titleSize,
    required this.subtitleSize,
    required this.gap,
  });

  final DemoChildProfile profile;
  final double avatar;
  final double titleSize;
  final double subtitleSize;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        ChildAvatar(size: avatar),
        SizedBox(width: gap),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      l10n.childGreeting(profile.gender),
                      style: textTheme.headlineMedium?.copyWith(
                        fontSize: titleSize,
                        fontWeight: BenaaFonts.bold,
                        color: tokens.ink,
                        height: 1.25,
                      ),
                    ),
                  ),
                  SizedBox(width: titleSize * 0.35),
                  Icon(
                    Icons.waving_hand_rounded,
                    color: tokens.star,
                    size: titleSize * 1.05,
                  ),
                ],
              ),
              Text(
                l10n.childGreetingSubtitle(profile.gender),
                style: textTheme.bodyLarge?.copyWith(
                  fontSize: subtitleSize,
                  color: tokens.ink,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TrainingCard extends StatelessWidget {
  const _TrainingCard({
    required this.profile,
    required this.scale,
    required this.font,
    this.mascotOverflow,
    this.smallMascot = false,
  });

  final DemoChildProfile profile;
  final double scale;
  final double Function(double reference, [double min]) font;

  /// Tablets: how far the mascot's head rises above the card; null = the
  /// big tablet mascot is not shown.
  final double? mascotOverflow;

  /// Phones (BK-096): a reduced mascot inside the card on the end side.
  final bool smallMascot;

  /// Narrowest text column next to the small mascot; below it the card
  /// shows the text only.
  static const double _minTextWidth = 140;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final standard = tokens.mode == BenaaThemeMode.standard;
    final s = scale;
    final radius = 30 * s;
    final withMascot = mascotOverflow != null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth;
        final cardHeight = constraints.maxHeight;
        final spec = BenaaIllustrations.boyCheer;
        final bounds = spec.contentBounds;
        // Phones: the boy is almost as tall as the card, his feet cut by
        // the card edge; his visible part keeps a small margin to the end edge and
        // the text column ends before it.
        final smallBoy = cardHeight * 0.92;
        final smallVisibleWidth = (bounds.right - bounds.left) * smallBoy;
        final smallReserved =
            BenaaSpacing.sm + smallVisibleWidth + BenaaSpacing.sm;
        final showSmall =
            !withMascot &&
            smallMascot &&
            cardHeight.isFinite &&
            cardWidth - smallReserved - BenaaSpacing.md >= _minTextWidth;
        // Text on the start half, mascot and hills on the end half.
        final textEnd = withMascot
            ? cardWidth * 0.5
            : (showSmall ? smallReserved : BenaaSpacing.md);
        final text = Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            withMascot ? 28 * s : BenaaSpacing.md,
            BenaaSpacing.md * s,
            textEnd,
            BenaaSpacing.md * s,
          ),
          child: _FitColumn(
            children: [
              Row(
                children: [
                  Icon(
                    Icons.edit_calendar_rounded,
                    color: tokens.secondaryDeep,
                    size: font(36, 22),
                  ),
                  SizedBox(width: BenaaSpacing.sm * s + 2),
                  Flexible(
                    // Shrinks instead of dropping words in narrow cards
                    // (phones with the small mascot, BK-096).
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        l10n.todayTrainingTitle,
                        maxLines: 1,
                        style: textTheme.titleLarge?.copyWith(
                          fontSize: font(31, 16),
                          fontWeight: BenaaFonts.bold,
                          color: tokens.ink,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: BenaaSpacing.xs * s),
              Text(
                l10n.todayTrainingBody(profile.todayActivityCount),
                style: textTheme.bodyLarge?.copyWith(
                  fontSize: font(20, 13),
                  color: tokens.ink,
                  height: 1.35,
                ),
              ),
              SizedBox(height: BenaaSpacing.md * s),
              GradientButton(
                key: const Key('startTrainingButton'),
                label: l10n.startNow,
                icon: Icons.play_arrow_rounded,
                height: math.max(52 * s, BenaaSizes.minTouchTarget),
                textStyle: textTheme.titleLarge?.copyWith(
                  fontSize: font(25, 15),
                ),
                onPressed: () => ChildShell.openComingSoon(
                  context,
                  highlight: ChildDestination.home,
                ),
              ),
            ],
          ),
        );
        if (!withMascot) {
          return SoftCard(
            key: const Key('todayTrainingCard'),
            radius: BenaaRadius.lg,
            padding: EdgeInsets.zero,
            clip: showSmall,
            child: showSmall
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      // The boy faces the text: drawn that way in RTL,
                      // flipped in English (D46). The transparent margin
                      // at the end side is the same in both directions.
                      PositionedDirectional(
                        end: BenaaSpacing.sm - bounds.left * smallBoy,
                        bottom:
                            -(1 - bounds.bottom) * smallBoy - cardHeight * 0.04,
                        child: BenaaIllustration(
                          key: const Key('deco_trainingMascot'),
                          spec,
                          width: smallBoy,
                          height: smallBoy,
                          mirrorInLtr: true,
                        ),
                      ),
                      text,
                    ],
                  )
                : text,
          );
        }
        final overflow = mascotOverflow!;
        // The head-to-hip part of the image (60 %) fills the card height
        // plus the overflow; the figure is centred at 72 % of the card.
        final boy = (cardHeight + overflow) / 0.6;
        final contentCentre = (bounds.left + bounds.right) / 2;
        return Stack(
          key: const Key('todayTrainingCard'),
          clipBehavior: Clip.none,
          children: [
            // Card with the painted sky (standard mode): gradient sky, soft
            // clouds and hills on the mascot side, fading to white behind
            // the text (reference BK-032_03).
            Positioned.fill(
              child: SoftCard(
                radius: radius,
                padding: EdgeInsets.zero,
                clip: true,
                child: standard
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          const PaintedSky(),
                          PositionedDirectional(
                            end: 0,
                            bottom: -cardHeight * 0.06,
                            child: BenaaIllustration(
                              key: const Key('deco_hills'),
                              BenaaIllustrations.decoHills,
                              width: cardWidth * 0.48,
                              showPlaceholder: false,
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: AlignmentDirectional.centerStart,
                                end: AlignmentDirectional.centerEnd,
                                colors: [
                                  tokens.surfaceCard.withValues(alpha: 0.94),
                                  tokens.surfaceCard.withValues(alpha: 0.8),
                                  tokens.surfaceCard.withValues(alpha: 0),
                                ],
                                stops: const [0, 0.42, 0.6],
                              ),
                            ),
                          ),
                        ],
                      )
                    : const SizedBox.expand(),
              ),
            ),
            // The mascot: cut by the card at the bottom, its head rises
            // above the top edge (reference BK-032_03). Drawn facing the
            // text in RTL; flipped in English.
            Positioned.fill(
              child: ClipPath(
                clipper: _OpenTopCardClipper(radius),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    PositionedDirectional(
                      start: cardWidth * 0.72 - contentCentre * boy,
                      top: -overflow,
                      child: BenaaIllustration(
                        key: const Key('deco_trainingMascot'),
                        spec,
                        width: boy,
                        height: boy,
                        mirrorInLtr: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned.fill(child: text),
          ],
        );
      },
    );
  }
}

/// Column centred vertically that shrinks (never overflows) when the text
/// is scaled up beyond the space of the card.
class _FitColumn extends StatelessWidget {
  const _FitColumn({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: constraints.maxWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

/// The card's rounded shape, open towards the top so the mascot's head can
/// rise above the card.
class _OpenTopCardClipper extends CustomClipper<Path> {
  _OpenTopCardClipper(this.radius);

  final double radius;

  @override
  Path getClip(Size size) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(0, -size.height, size.width, size.height),
        bottomLeft: Radius.circular(radius),
        bottomRight: Radius.circular(radius),
      ),
    );

  @override
  bool shouldReclip(_OpenTopCardClipper oldClipper) =>
      oldClipper.radius != radius;
}

class _JourneyCard extends StatelessWidget {
  const _JourneyCard({
    required this.profile,
    required this.scale,
    required this.font,
    this.compact = false,
  });

  final DemoChildProfile profile;
  final double scale;
  final double Function(double reference, [double min]) font;

  /// Phones: icon and number on one line, smaller paddings.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final s = scale;
    final gap = compact ? BenaaSpacing.sm : 10 * s;
    final pad = compact ? BenaaSpacing.sm : 12 * s;
    final stats = [
      _Stat(
        icon: Icons.check_box_rounded,
        color: tokens.success,
        value: profile.activitiesCompleted,
        label: l10n.statActivities(profile.activitiesCompleted),
        scale: s,
        font: font,
        compact: compact,
      ),
      _Stat(
        icon: Icons.star_rounded,
        color: tokens.star,
        value: profile.stars,
        label: l10n.statStars(profile.stars),
        scale: s,
        font: font,
        compact: compact,
      ),
      _Stat(
        icon: Icons.workspace_premium_rounded,
        color: tokens.tertiary,
        value: profile.badges,
        label: l10n.statBadges(profile.badges),
        scale: s,
        font: font,
        compact: compact,
      ),
    ];
    final statsRow = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < stats.length; i++) ...[
          if (i > 0) SizedBox(width: gap),
          Expanded(child: stats[i]),
        ],
      ],
    );
    return SoftCard(
      key: const Key('myJourneyCard'),
      radius: compact ? BenaaRadius.lg : 30 * s,
      color: tokens.surfaceCard.withValues(alpha: 0.7),
      padding: EdgeInsets.all(pad),
      child: Column(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.only(
              start: compact ? BenaaSpacing.xs : 12 * s,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.landscape_rounded,
                  color: tokens.primary,
                  size: font(36, 20),
                ),
                SizedBox(width: BenaaSpacing.sm * (compact ? 1 : s)),
                Flexible(
                  child: Text(
                    l10n.myJourneyTitle,
                    maxLines: 1,
                    style: textTheme.titleLarge?.copyWith(
                      fontSize: font(24, 15),
                      fontWeight: BenaaFonts.bold,
                      color: tokens.ink,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: compact ? BenaaSpacing.xs + 2 : 10 * s),
          if (compact)
            IntrinsicHeight(child: statsRow)
          else
            Expanded(child: statsRow),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    required this.scale,
    required this.font,
    required this.compact,
  });

  final IconData icon;
  final Color color;
  final int value;
  final String label;
  final double scale;
  final double Function(double reference, [double min]) font;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final number = Text(
      formatChildNumber(value),
      maxLines: 1,
      style: textTheme.headlineSmall?.copyWith(
        fontSize: font(30, 16),
        fontWeight: BenaaFonts.bold,
        color: tokens.ink,
        height: 1.2,
      ),
    );
    final labelText = Text(
      label,
      textAlign: TextAlign.center,
      maxLines: 2,
      style: textTheme.bodyMedium?.copyWith(
        fontSize: font(16),
        color: tokens.ink,
        height: 1.2,
      ),
    );
    final decoration = tokens.cardDecoration(
      radius: compact ? BenaaRadius.md : 20 * scale,
    );
    if (compact) {
      return MergeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: BenaaSpacing.xs + 2,
            horizontal: BenaaSpacing.xs,
          ),
          decoration: decoration,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: color, size: font(30, 20)),
                    const SizedBox(width: BenaaSpacing.xs),
                    number,
                  ],
                ),
              ),
              labelText,
            ],
          ),
        ),
      );
    }
    return MergeSemantics(
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: BenaaSpacing.sm * scale,
          horizontal: BenaaSpacing.xs * scale,
        ),
        decoration: decoration,
        child: LayoutBuilder(
          builder: (context, constraints) => Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                // Fixed width so long labels wrap to two centred lines.
                width: constraints.maxWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: color, size: font(42, 24)),
                    number,
                    labelText,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Skills world" title with its icon and subtitle.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.scale,
    required this.font,
    this.compact = false,
  });

  final double scale;
  final double Function(double reference, [double min]) font;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final iconSize = font(40, 22);
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: compact ? BenaaSpacing.xs : 12 * scale,
      ),
      child: Row(
        children: [
          Icon(
            Icons.sports_esports_rounded,
            color: tokens.primary,
            size: iconSize,
          ),
          SizedBox(width: compact ? BenaaSpacing.sm : 12 * scale),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.skillsWorldTitle,
                  maxLines: 1,
                  style: textTheme.titleLarge?.copyWith(
                    fontSize: font(26, 16),
                    fontWeight: BenaaFonts.bold,
                    color: tokens.ink,
                    height: 1.2,
                  ),
                ),
                Text(
                  l10n.homeSkillsSubtitle,
                  style: textTheme.bodyLarge?.copyWith(
                    fontSize: font(18),
                    color: tokens.ink,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tablets: the 9 worlds in two rows (5 + 4) that both span the full width;
/// D46: tiles start from the start side (RIGHT in Arabic).
class _TileRows extends StatelessWidget {
  const _TileRows({required this.gap, required this.scale, required this.font});

  final double gap;
  final double scale;
  final double Function(double reference, [double min]) font;

  @override
  Widget build(BuildContext context) {
    final worlds = SkillWorld.values;
    Widget row(Iterable<SkillWorld> items) => Expanded(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, world) in items.indexed) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(
              child: _HomeWorldTile(world: world, scale: scale, font: font),
            ),
          ],
        ],
      ),
    );
    return Column(
      children: [
        row(worlds.take(5)),
        SizedBox(height: gap),
        row(worlds.skip(5)),
      ],
    );
  }
}

/// Phones: the 9 worlds in a 3 x 3 grid.
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.gap, required this.font});

  final double gap;
  final double Function(double reference, [double min]) font;

  @override
  Widget build(BuildContext context) {
    final worlds = SkillWorld.values;
    return Column(
      children: [
        for (var r = 0; r < 3; r++) ...[
          if (r > 0) SizedBox(height: gap),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < 3; c++) ...[
                  if (c > 0) SizedBox(width: gap),
                  Expanded(
                    child: _HomeWorldTile(
                      world: worlds[r * 3 + c],
                      scale: 0.6,
                      font: font,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _HomeWorldTile extends StatelessWidget {
  const _HomeWorldTile({
    required this.world,
    required this.scale,
    required this.font,
  });

  final SkillWorld world;
  final double scale;
  final double Function(double reference, [double min]) font;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final colors = world.colors.adaptTo(tokens);
    final standard = tokens.mode == BenaaThemeMode.standard;
    final s = scale;
    final radius = BorderRadius.circular(math.max(26 * s, BenaaRadius.md));
    final titleStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
      fontSize: font(22, 13),
      fontWeight: BenaaFonts.bold,
      color: tokens.ink,
      height: 1.15,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: tokens.cardShadow,
      ),
      child: Material(
        color: colors.background,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: standard
              ? BorderSide(color: tokens.surfaceCard, width: 3 * s)
              : BorderSide(color: tokens.outline, width: tokens.outlineWidth),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('homeWorld_${world.name}'),
          onTap: () => ChildShell.openComingSoon(
            context,
            highlight: ChildDestination.home,
          ),
          child: Ink(
            decoration: standard
                ? BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        tokens.surfaceCard.withValues(alpha: 0.4),
                        tokens.surfaceCard.withValues(alpha: 0),
                      ],
                    ),
                  )
                : null,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: math.max(10 * s, BenaaSpacing.xs + 2),
                vertical: math.max(BenaaSpacing.sm * s, BenaaSpacing.xs),
              ),
              child: IconTitleGroup(
                icon: (size) => BenaaIllustration(
                  world.icon,
                  key: Key('homeWorldIcon_${world.name}'),
                  width: size,
                  height: size,
                ),
                title: world.title(l10n),
                style: titleStyle,
                gap: math.max(BenaaSpacing.xs * s, BenaaSpacing.xxs),
                maxIconShare: 0.66,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhoneHome extends StatelessWidget {
  const _PhoneHome({required this.profile, required this.size});

  final DemoChildProfile profile;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final startWidth = (size.width * 0.4).clamp(240.0, 300.0);
    const gap = BenaaSpacing.sm;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        BenaaSpacing.sm + 4,
        BenaaSpacing.sm,
        BenaaSpacing.md,
        BenaaSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: startWidth,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // With large system text the greeting and the journey card
                // shrink to their share instead of overflowing; at normal
                // text sizes the caps do not bind.
                final height = constraints.maxHeight;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ShrinkToFit(
                      maxHeight: height * 0.3,
                      width: startWidth,
                      child: _Greeting(
                        profile: profile,
                        avatar: 52,
                        titleSize:
                            BenaaTypeScale.titleMedium + BenaaSpacing.xxs,
                        subtitleSize: BenaaTypeScale.childMinimum,
                        gap: BenaaSpacing.sm,
                      ),
                    ),
                    const SizedBox(height: gap),
                    Expanded(
                      child: _TrainingCard(
                        profile: profile,
                        scale: 0.6,
                        font: _phoneFont,
                        smallMascot: true,
                      ),
                    ),
                    const SizedBox(height: gap),
                    _ShrinkToFit(
                      maxHeight: height * 0.4,
                      width: startWidth,
                      child: _JourneyCard(
                        profile: profile,
                        scale: 0.6,
                        font: _phoneFont,
                        compact: true,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(width: BenaaSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _SectionHeader(
                        scale: 0.6,
                        font: _phoneFont,
                        compact: true,
                      ),
                    ),
                    const SizedBox(width: BenaaSpacing.sm),
                    SizedBox(
                      width: 176,
                      child: JourneyStageChip(profile: profile, scale: 0.6),
                    ),
                  ],
                ),
                const SizedBox(height: gap),
                const Expanded(
                  child: _TileGrid(gap: gap, font: _phoneFont),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Lays [child] out at [width] and scales it down (never up) when it is
/// taller than [maxHeight].
class _ShrinkToFit extends StatelessWidget {
  const _ShrinkToFit({
    required this.maxHeight,
    required this.width,
    required this.child,
  });

  final double maxHeight;
  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(width: width, child: child),
      ),
    );
  }
}

/// Phone font sizes: 60 % of the reference, never below the child minimum.
double _phoneFont(
  double reference, [
  double min = BenaaTypeScale.childMinimum,
]) => math.max(reference * 0.6, min);
