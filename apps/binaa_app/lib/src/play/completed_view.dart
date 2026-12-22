import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../child/world_activities_screen.dart' show ActivityCardPicture;
import '../choice/child_gender.dart';
import '../common/gradient_button.dart';
import '../common/illustrations.dart';
import '../common/secondary_button.dart';
import '../features/child/child_page.dart' show ChildAssetPicture;
import '../features/child/child_progress.dart' show ChildReward, RewardStep;
import '../features/child/rewards_screens.dart' show StarBar;
import 'activity_catalog.dart' show LoadedActivity;
import 'activity_player_screen.dart' show PlaySizes;
import 'moving_character.dart';

/// C06 – Completed (reference C06_01, D71): the cheering child, a big star
/// with the ribbon «أحسنت!», three stars and two buttons. The stars are
/// for finishing, always the same (D23: no score, no time, no ranking).
class CompletedView extends StatelessWidget {
  const CompletedView({
    super.key,
    required this.praise,
    required this.gender,
    required this.sizes,
    required this.onNewActivity,
    required this.onBack,
    this.showNewActivity = true,
    this.session,
    this.reward,
    this.next,
    this.allStickers = false,
    this.onStickers,
    this.moving = true,
  });

  final String praise;

  /// False on the "day completed" variant (FR-CM-02): only the way back.
  final bool showNewActivity;

  /// Games of today finished and planned (BK-127); null outside the list.
  final ({int done, int total})? session;

  /// What this game added on the way to the next sticker.
  final RewardStep? reward;

  /// The child had every sticker already: a kind line in place of the bar
  /// (BK-133).
  final bool allStickers;

  /// Opens the sticker garden (BK-133): offered when this game opened a
  /// sticker or the child has them all.
  final VoidCallback? onStickers;

  /// The character celebrates (unless the child's settings keep it still).
  final bool moving;

  /// The game the button opens, shown as a small picture.
  final LoadedActivity? next;
  final ChildGender gender;
  final PlaySizes sizes;
  final VoidCallback onNewActivity;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final text = Theme.of(context).textTheme;
    final m = sizes;
    final f = m.f;
    final girl = gender == ChildGender.girl;

    return LayoutBuilder(
      key: const Key('completedView'),
      builder: (context, constraints) {
        final size = constraints.biggest;
        final characterBox = math.min(size.height * 0.94, size.width * 0.36);
        final characterSide = size.width * 0.26;
        // Everything fits without scrolling: the column shrinks on short
        // screens.
        final scale = math.min(
          1.0,
          size.height / ((reward == null && !allStickers ? 390 : 446) * f),
        );
        final starSize = 178 * f * scale;
        final ribbonHeight = 62 * f * scale;
        final smallStar = 58 * f * scale;
        final buttonHeight = 54 * f * scale;

        Widget celebrate(Widget child) => tokens.celebrationEffects
            ? TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.6, end: 1),
                duration: BinaaMotion.long,
                curve: Curves.easeOutBack,
                builder: (context, v, child) =>
                    Transform.scale(scale: v, child: child),
                child: child,
              )
            : child;

        final heading = SizedBox(
          width: 340 * f * scale,
          height: starSize * 1.16 + ribbonHeight * 0.45,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              if (palette.rays.a > 0)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _StarRaysPainter(palette.rays, starSize),
                  ),
                ),
              Positioned(
                top: starSize * 0.16,
                width: starSize,
                height: starSize,
                child: CustomPaint(painter: _BigStarPainter(palette)),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: ribbonHeight,
                child: CustomPaint(
                  painter: _RibbonPainter(palette),
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: ribbonHeight * 0.9,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          praise,
                          key: const Key('completedPraise'),
                          maxLines: 1,
                          style: text.headlineMedium?.copyWith(
                            fontWeight: BinaaFonts.extraBold,
                            fontSize: sizes.ribbonFont * scale,
                            color: palette.ribbonText,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );

        final stars = Semantics(
          label: l10n.playStarsLabel,
          excludeSemantics: true,
          child: Row(
            key: const Key('completedStars'),
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) SizedBox(width: smallStar * 0.3),
                SizedBox.square(
                  dimension: smallStar,
                  child: CustomPaint(painter: _BigStarPainter(palette)),
                ),
              ],
            ],
          ),
        );

        final buttonStyle = text.titleLarge?.copyWith(
          fontWeight: BinaaFonts.extraBold,
          fontSize: sizes.completedButtonFont * scale,
        );
        final buttons = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (next case final next? when showNewActivity) ...[
              ExcludeSemantics(
                child: Container(
                  key: const Key('completedNextPicture'),
                  width: 120 * f * scale,
                  height: 64 * f * scale,
                  padding: EdgeInsets.all(4 * f * scale),
                  decoration: BoxDecoration(
                    color: palette.promptFill,
                    borderRadius: BorderRadius.circular(16 * f * scale),
                    border: Border.all(
                      color: palette.outline ?? palette.cardBorder,
                      width: 2,
                    ),
                  ),
                  child: ActivityCardPicture(activity: next),
                ),
              ),
              SizedBox(width: 10 * f * scale),
            ],
            if (showNewActivity) ...[
              SizedBox(
                width: 200 * f * scale,
                child: GradientButton(
                  key: const Key('completedNewActivity'),
                  label: session == null
                      ? l10n.playNewActivity
                      : l10n.playNextGame,
                  height: buttonHeight,
                  centerLabel: true,
                  textStyle: buttonStyle,
                  onPressed: onNewActivity,
                ),
              ),
              SizedBox(width: 16 * f * scale),
            ],
            SizedBox(
              width: 170 * f * scale,
              child: SecondaryButton(
                key: const Key('completedBack'),
                label: l10n.playBack,
                height: buttonHeight,
                centerLabel: true,
                textStyle: buttonStyle,
                onPressed: onBack,
              ),
            ),
          ],
        );

        final step = reward;
        final sticker = step == null
            ? (allStickers ? ChildReward.values.last : null)
            : (step.unlocked ? step.reward : null);
        final cardSide = math.max(BinaaSizes.childTouchTarget, 104 * f * scale);

        return Stack(
          children: [
            PositionedDirectional(
              end: characterSide / 2 - characterBox / 2,
              bottom: 0,
              width: characterBox,
              height: characterBox,
              child: MovingCharacter(
                move: CharacterMove.celebrate,
                moving: moving && characterMoves(context),
                child: BinaaIllustration(
                  girl
                      ? BinaaIllustrations.girlCheer
                      : BinaaIllustrations.boyCheer,
                  key: Key('completedCharacter_${girl ? 'girl' : 'boy'}'),
                  mirrorInLtr: true,
                ),
              ),
            ),
            if (session case final session?)
              PositionedDirectional(
                top: 8 * f * scale,
                start: 12 * f,
                child: ProgressDots(
                  key: const Key('completedSession'),
                  total: session.total,
                  done: session.done,
                  dotSize: sizes.dot,
                  semanticLabel: l10n.playSessionProgress(
                    session.done,
                    session.total,
                  ),
                ),
              ),
            if (onStickers case final open? when sticker != null)
              PositionedDirectional(
                top: 52 * f * scale,
                start: 12 * f,
                child: _GardenCard(
                  sticker: sticker,
                  side: cardSide,
                  onTap: open,
                ),
              ),
            Padding(
              padding: EdgeInsetsDirectional.only(end: characterSide),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    celebrate(heading),
                    SizedBox(height: 14 * f * scale),
                    celebrate(stars),
                    if (step != null || allStickers) ...[
                      SizedBox(height: 10 * f * scale),
                      _RewardLine(
                        step: step,
                        gender: girl ? 'female' : 'other',
                        size: 46 * f * scale,
                        moving: tokens.celebrationEffects,
                      ),
                    ],
                    SizedBox(
                      height:
                          (step == null && !allStickers ? 22 : 12) * f * scale,
                    ),
                    buttons,
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Where the stars go (BK-127): the next sticker and a bar that grows by
/// this game's stars; the open sticker and a few words when it is reached.
/// The same for every finished game, never about right answers (D24).
class _RewardLine extends StatelessWidget {
  const _RewardLine({
    required this.step,
    required this.gender,
    required this.size,
    required this.moving,
  });

  /// Null when the child already had every sticker.
  final RewardStep? step;
  final String gender;
  final double size;
  final bool moving;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final step = this.step;
    if (step == null) {
      return SizedBox(
        height: size,
        child: Center(
          widthFactor: 1,
          child: Text(
            l10n.playAllStickers(gender),
            key: const Key('completedAllStickers'),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontSize: size * 0.46,
              fontWeight: BinaaFonts.extraBold,
              color: palette.promptText,
            ),
          ),
        ),
      );
    }
    return Semantics(
      key: Key(step.unlocked ? 'completedNewSticker' : 'completedRewardBar'),
      label: step.unlocked
          ? l10n.playNewSticker(gender)
          : l10n.childRewardOpensAt(step.reward.stars),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (step.unlocked)
            Text(
              l10n.playNewSticker(gender),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: size * 0.46,
                fontWeight: BinaaFonts.extraBold,
                color: palette.promptText,
              ),
            )
          else
            SizedBox(
              width: size * 4.4,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: moving ? step.from : step.to, end: step.to),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOut,
                builder: (_, value, _) =>
                    StarBar(value: value, height: size * 0.42),
              ),
            ),
          SizedBox(width: size * 0.2),
          SizedBox.square(
            dimension: size,
            child: ChildAssetPicture(step.reward.assetPath),
          ),
        ],
      ),
    );
  }
}

/// The way to the sticker garden (BK-133): the sticker on a white card.
class _GardenCard extends StatelessWidget {
  const _GardenCard({
    required this.sticker,
    required this.side,
    required this.onTap,
  });

  final ChildReward sticker;
  final double side;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = BinaaPlayPalette.of(BinaaTokens.of(context));
    return Semantics(
      button: true,
      label: l10n.stickersOpen,
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('completedStickers'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: side * 1.1,
          height: side,
          padding: EdgeInsets.all(side * 0.07),
          decoration: BoxDecoration(
            color: palette.promptFill,
            borderRadius: BorderRadius.circular(side * 0.2),
            border: Border.all(
              color: palette.outline ?? palette.cardBorder,
              width: 2,
            ),
          ),
          child: Column(
            children: [
              Expanded(child: ChildAssetPicture(sticker.assetPath)),
              SizedBox(
                height: side * 0.26,
                child: FittedBox(
                  child: Text(
                    l10n.stickersTitle,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: BinaaFonts.extraBold,
                      color: palette.promptText,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A rounded five-point star with a soft top light (C06_01).
class _BigStarPainter extends CustomPainter {
  _BigStarPainter(this.palette);
  final BinaaPlayPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final path = shapePath(DrawnShape.star, size.shortestSide);
    final bounds = path.getBounds();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.star, palette.starDark],
        ).createShader(bounds),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = math.max(2, size.shortestSide * 0.03)
        ..color = palette.outline ?? palette.starDark,
    );
  }

  @override
  bool shouldRepaint(_BigStarPainter old) => old.palette != palette;
}

/// The ribbon across the star: a band with folded tails at both ends.
class _RibbonPainter extends CustomPainter {
  _RibbonPainter(this.palette);
  final BinaaPlayPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final tail = h * 0.75;
    final dark = Paint()..color = palette.ribbonDark;
    for (final left in [true, false]) {
      final x0 = left ? 0.0 : w;
      final dir = left ? 1.0 : -1.0;
      canvas.drawPath(
        Path()
          ..moveTo(x0 + dir * tail * 1.2, h * 0.2)
          ..lineTo(x0, h * 0.2)
          ..lineTo(x0 + dir * tail * 0.4, h * 0.62)
          ..lineTo(x0, h * 1.05)
          ..lineTo(x0 + dir * tail * 1.2, h * 1.05)
          ..close(),
        dark,
      );
    }
    final band = RRect.fromRectAndRadius(
      Rect.fromLTWH(tail * 0.7, 0, w - tail * 1.4, h * 0.88),
      Radius.circular(h * 0.18),
    );
    canvas.drawRRect(band, Paint()..color = palette.ribbon);
    final outline = palette.outline;
    if (outline != null) {
      canvas.drawRRect(
        band,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = palette.ribbonText,
      );
    }
  }

  @override
  bool shouldRepaint(_RibbonPainter old) => old.palette != palette;
}

/// Short rays around the big star (standard mode only).
class _StarRaysPainter extends CustomPainter {
  _StarRaysPainter(this.color, this.star);
  final Color color;
  final double star;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, star * 0.66);
    final paint = Paint()
      ..color = color
      ..strokeWidth = star * 0.045
      ..strokeCap = StrokeCap.round;
    for (final a in [-2.5, -2.15, -1.8, -1.34, -0.99, -0.64]) {
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + dir * star * 0.5, c + dir * star * 0.64, paint);
    }
  }

  @override
  bool shouldRepaint(_StarRaysPainter old) =>
      old.color != color || old.star != star;
}
