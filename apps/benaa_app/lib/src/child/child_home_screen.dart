import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/feedback.dart';
import '../common/gradient_button.dart';
import '../common/illustrations.dart';
import '../common/painted_decor.dart';
import '../demo/demo_child_profile.dart';
import 'child_widgets.dart';
import 'skill_world.dart';

/// Child home (reference BK-032_03): greeting with avatar, journey stage,
/// today's training with the cheering mascot, journey statistics (no
/// streak, D23) and the 9 skill worlds (5 + 4 tiles).
///
/// Proportions are taken from the reference: on an 11" iPad in landscape
/// the content area (without the rail) is 1076 dp wide, the width of the
/// reference, so sizes are the reference sizes x [_Metrics.scale]. Extra
/// height goes to the cards and tiles. Phones use the same composition at
/// a smaller scale with minimum sizes and scroll when needed.
class ChildHomeScreen extends StatelessWidget {
  const ChildHomeScreen({
    super.key,
    required this.compact,
    this.profile = demoChildProfile,
  });

  /// Phone layout (short side < 600).
  final bool compact;
  final DemoChildProfile profile;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      key: const Key('childHomeScreen'),
      builder: (context, constraints) {
        final m = _Metrics(constraints.biggest, compact: compact);
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            m.padStart,
            m.padTop,
            m.padEnd,
            m.padBottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(profile: profile, m: m),
              SizedBox(height: m.gapHeaderCards),
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: m.cardsHeight),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: m.journeyWidth,
                        child: _JourneyCard(profile: profile, m: m),
                      ),
                      SizedBox(width: m.gapCards),
                      Expanded(
                        child: _TrainingCard(profile: profile, m: m),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: m.gapCardsSection),
              _SkillsSection(m: m),
            ],
          ),
        );
      },
    );
  }
}

/// Sizes of the child home derived from the reference (1076 x 672 dp).
class _Metrics {
  factory _Metrics(Size size, {required bool compact}) {
    final s = math
        .min(size.width / _refWidth, size.height / _refHeight)
        .clamp(0.5, 1.3);
    final extra = math.max(0.0, size.height - _refHeight * s);
    return _Metrics._(size, s, extra, compact);
  }

  _Metrics._(this.size, this.scale, this.extra, this.compact);

  static const double _refWidth = 1076;
  static const double _refHeight = 672;

  final Size size;
  final double scale;

  /// Height beyond the reference proportions (tall tablets).
  final double extra;
  final bool compact;

  double get padStart => 30 * scale;
  double get padEnd => 34 * scale;
  double get padTop => 8 * scale + extra * 0.06;
  double get padBottom => 8 * scale + extra * 0.06;

  double get avatar => math.max(112 * scale, 56);
  double get chipWidth => math.max(300 * scale, 180);

  double get gapHeaderCards => 18 * scale + extra * 0.08;
  double get cardsHeight => 190 * scale + extra * 0.26;
  double get journeyWidth => math.max(360 * scale, 210);
  double get gapCards => 24 * scale;

  /// Width of the training card (the rest of the cards row).
  double get trainingCardWidth =>
      size.width - padStart - padEnd - journeyWidth - gapCards;

  /// How far the mascot's head rises above the training card.
  double get mascotOverflow => 34 * scale;

  /// Size of the cheering mascot: its head-to-hip part (60 % of the image)
  /// fills the card height plus [mascotOverflow].
  double get trainingMascot => (cardsHeight + mascotOverflow) / 0.6;

  double get gapCardsSection => 16 * scale + extra * 0.08;
  double get gapSectionTiles => 12 * scale + extra * 0.04;
  double get tileHeight => math.max(118 * scale + extra * 0.18, 84);
  double get tileGap => 16 * scale + extra * 0.02;

  /// Inset of the tile rows inside the content (reference: tiles start a
  /// little inside the cards' edges).
  double get tileInset => 28 * scale;

  /// Font size: reference size x scale, never below [min].
  double font(double reference, [double min = BenaaTypeScale.childMinimum]) =>
      math.max(reference * scale, min);
}

class _Header extends StatelessWidget {
  const _Header({required this.profile, required this.m});

  final DemoChildProfile profile;
  final _Metrics m;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ChildAvatar(size: m.avatar),
        SizedBox(width: 22 * m.scale),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      l10n.childGreeting(profile.gender),
                      style: textTheme.headlineMedium?.copyWith(
                        fontSize: m.font(38, 20),
                        fontWeight: BenaaFonts.bold,
                        color: tokens.ink,
                        height: 1.25,
                      ),
                    ),
                  ),
                  SizedBox(width: 14 * m.scale),
                  Icon(
                    Icons.waving_hand_rounded,
                    color: tokens.star,
                    size: m.font(40, 22),
                  ),
                ],
              ),
              Text(
                l10n.childGreetingSubtitle(profile.gender),
                style: textTheme.bodyLarge?.copyWith(
                  fontSize: m.font(20),
                  color: tokens.ink,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: 16 * m.scale),
        // Reference: the stage pill sits higher than the greeting.
        Padding(
          padding: EdgeInsets.only(bottom: m.avatar * 0.28),
          child: SizedBox(
            width: m.chipWidth,
            child: JourneyStageChip(profile: profile, scale: m.scale),
          ),
        ),
      ],
    );
  }
}

class _TrainingCard extends StatelessWidget {
  const _TrainingCard({required this.profile, required this.m});

  final DemoChildProfile profile;
  final _Metrics m;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final standard = tokens.mode == BenaaThemeMode.standard;
    final s = m.scale;
    final radius = 30 * s;
    final boy = m.trainingMascot;
    final cardWidth = m.trainingCardWidth;
    return Stack(
      key: const Key('todayTrainingCard'),
      clipBehavior: Clip.none,
      children: [
        // Card with the painted sky (standard mode): gradient sky, soft
        // clouds and hills on the mascot side, fading to white behind the
        // text (reference BK-032_03).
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
                        end: -m.cardsHeight * 0.5,
                        bottom: -m.cardsHeight * 0.2,
                        child: BenaaIllustration(
                          BenaaIllustrations.decoHills,
                          width: cardWidth * 1.25,
                          showPlaceholder: false,
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: AlignmentDirectional.centerStart,
                            end: AlignmentDirectional.centerEnd,
                            colors: [
                              tokens.surfaceCard.withValues(alpha: 0.92),
                              tokens.surfaceCard.withValues(alpha: 0.7),
                              tokens.surfaceCard.withValues(alpha: 0),
                            ],
                            stops: const [0, 0.36, 0.62],
                          ),
                        ),
                      ),
                    ],
                  )
                : const SizedBox.expand(),
          ),
        ),
        // The mascot: cut by the card at the bottom, its head rises above
        // the top edge (reference BK-032_03). Drawn facing the text in RTL;
        // flipped in English.
        Positioned.fill(
          child: ClipPath(
            clipper: _OpenTopCardClipper(radius),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                PositionedDirectional(
                  end: 60 * s - 0.283 * boy,
                  top: -m.mascotOverflow,
                  child: BenaaIllustration(
                    key: const Key('trainingMascot'),
                    BenaaIllustrations.boyCheer,
                    width: boy,
                    height: boy,
                    mirrorInLtr: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            26 * s,
            18 * s,
            cardWidth * 0.54,
            18 * s,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.edit_calendar_rounded,
                    color: tokens.secondaryDeep,
                    size: m.font(38, 22),
                  ),
                  SizedBox(width: 12 * s),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        l10n.todayTrainingTitle,
                        maxLines: 1,
                        style: textTheme.titleLarge?.copyWith(
                          fontSize: m.font(31, 16),
                          fontWeight: BenaaFonts.bold,
                          color: tokens.ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6 * s),
              Text(
                l10n.todayTrainingBody(profile.todayActivityCount),
                style: textTheme.bodyLarge?.copyWith(
                  fontSize: m.font(20),
                  color: tokens.ink,
                  height: 1.4,
                ),
              ),
              SizedBox(height: 16 * s),
              GradientButton(
                key: const Key('startTrainingButton'),
                label: l10n.startNow,
                icon: Icons.play_arrow_rounded,
                height: math.max(52 * s, BenaaSizes.minTouchTarget),
                textStyle: textTheme.titleLarge?.copyWith(
                  fontSize: m.font(25, 15),
                ),
                onPressed: () => showComingSoon(context),
              ),
            ],
          ),
        ),
      ],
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
  const _JourneyCard({required this.profile, required this.m});

  final DemoChildProfile profile;
  final _Metrics m;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final s = m.scale;
    final gap = 10 * s;
    return SoftCard(
      key: const Key('myJourneyCard'),
      radius: 30 * s,
      color: tokens.surfaceCard.withValues(alpha: 0.7),
      padding: EdgeInsets.fromLTRB(12 * s, 14 * s, 12 * s, 12 * s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.only(start: 12 * s),
            child: Row(
              children: [
                Icon(
                  Icons.landscape_rounded,
                  color: tokens.primary,
                  size: m.font(36, 22),
                ),
                SizedBox(width: 10 * s),
                Flexible(
                  child: Text(
                    l10n.myJourneyTitle,
                    style: textTheme.titleLarge?.copyWith(
                      fontSize: m.font(24, 15),
                      fontWeight: BenaaFonts.bold,
                      color: tokens.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 8 * s),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Stat(
                    icon: Icons.check_box_rounded,
                    color: tokens.success,
                    value: profile.activitiesCompleted,
                    label: l10n.statActivities(profile.activitiesCompleted),
                    m: m,
                  ),
                ),
                SizedBox(width: gap),
                Expanded(
                  child: _Stat(
                    icon: Icons.star_rounded,
                    color: tokens.star,
                    value: profile.stars,
                    label: l10n.statStars(profile.stars),
                    m: m,
                  ),
                ),
                SizedBox(width: gap),
                Expanded(
                  child: _Stat(
                    icon: Icons.workspace_premium_rounded,
                    color: tokens.tertiary,
                    value: profile.badges,
                    label: l10n.statBadges(profile.badges),
                    m: m,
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

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    required this.m,
  });

  final IconData icon;
  final Color color;
  final int value;
  final String label;
  final _Metrics m;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: 6 * m.scale,
          horizontal: 4 * m.scale,
        ),
        decoration: tokens
            .cardDecoration(radius: 20 * m.scale)
            .copyWith(
              boxShadow: tokens.mode == BenaaThemeMode.standard
                  ? BenaaShadows.soft
                  : null,
            ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            // Fixed width (no LayoutBuilder: the cards row measures its
            // intrinsic height) so long labels wrap to two lines.
            width: (m.journeyWidth - 44 * m.scale) / 3 - 8 * m.scale,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: m.font(44, 24)),
                Text(
                  formatChildNumber(value),
                  style: textTheme.headlineSmall?.copyWith(
                    fontSize: m.font(30, 16),
                    fontWeight: BenaaFonts.bold,
                    color: tokens.ink,
                    height: 1.2,
                  ),
                ),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: m.font(16),
                    color: tokens.ink,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SkillsSection extends StatelessWidget {
  const _SkillsSection({required this.m});

  final _Metrics m;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final worlds = SkillWorld.values;
    final s = m.scale;

    Widget tile(SkillWorld world, double width) => SizedBox(
      width: width,
      height: m.tileHeight,
      child: _HomeWorldTile(world: world, m: m),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(start: 12 * s),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.sports_esports_rounded,
                    color: tokens.primary,
                    size: m.font(40, 22),
                  ),
                  SizedBox(width: 10 * s),
                  Flexible(
                    child: Text(
                      l10n.skillsWorldTitle,
                      style: textTheme.titleLarge?.copyWith(
                        fontSize: m.font(26, 16),
                        fontWeight: BenaaFonts.bold,
                        color: tokens.ink,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                l10n.homeSkillsSubtitle,
                style: textTheme.bodyLarge?.copyWith(
                  fontSize: m.font(18),
                  color: tokens.ink,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: m.gapSectionTiles),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: m.tileInset),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final rowWidth = constraints.maxWidth;
              final gap = m.tileGap;
              final w1 = (rowWidth - 4 * gap) / 5;
              final w2 = math.min(w1 * 1.14, (rowWidth - 3 * gap) / 4);
              // D46: tiles start from the start side (RIGHT in Arabic).
              return Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 5; i++) ...[
                        if (i > 0) SizedBox(width: gap),
                        tile(worlds[i], w1),
                      ],
                    ],
                  ),
                  SizedBox(height: gap),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 5; i < worlds.length; i++) ...[
                        if (i > 5) SizedBox(width: gap),
                        tile(worlds[i], w2),
                      ],
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _HomeWorldTile extends StatelessWidget {
  const _HomeWorldTile({required this.world, required this.m});

  final SkillWorld world;
  final _Metrics m;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final colors = world.colors.adaptTo(tokens);
    final standard = tokens.mode == BenaaThemeMode.standard;
    final s = m.scale;
    final radius = BorderRadius.circular(26 * s);
    final textStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
      fontSize: m.font(22, 13),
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
          onTap: () => showComingSoon(context),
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
              padding: EdgeInsets.fromLTRB(8 * s, 6 * s, 8 * s, 10 * s),
              child: Column(
                children: [
                  Expanded(
                    // The icons have transparent padding; enlarge them to
                    // the visual size of the reference (about 60 % of the
                    // tile height).
                    child: Transform.scale(
                      scale: 1.32,
                      child: BenaaIllustration(
                        world.icon,
                        key: Key('homeWorldIcon_${world.name}'),
                      ),
                    ),
                  ),
                  SizedBox(height: 4 * s),
                  Text(
                    world.title(l10n),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
