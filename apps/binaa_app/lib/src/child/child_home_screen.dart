import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../choice/child_choice_screen.dart' show ChoiceScenePainter;
import '../choice/child_gender.dart';
import '../common/gradient_button.dart';
import '../common/illustrations.dart';
import '../demo/demo_child_profile.dart';
import '../features/child/child_data.dart';
import '../features/child/child_progress.dart';
import '../features/child/rewards_screens.dart' show avatarFrameColor;
import 'child_nav_rail.dart';
import 'child_shell.dart';
import 'world_activities.dart';

/// Child home C01 (BK-099, references BK-099_01 phone and BK-099_01b
/// tablet): greeting with the avatar, one big card "today's training"
/// with the cheering boy and a big start button, and two counters (stars
/// and badges). No streak, no scores (D23).
///
/// D61: text, buttons, the avatar and the counters have the size of the
/// 393-dp phone on every phone (a little less on narrower phones) and
/// ×1.5 on tablets ([BinaaFixedSizes]); the card picture and the gaps follow
/// the screen. Everything fits without scrolling on every device of the
/// matrix; extra height on tablets is split above and below.
///
/// D46: the layout follows the text direction. The card picture is drawn
/// for Arabic (boy on the end side, LEFT); English flips it.
class ChildHomeScreen extends ConsumerWidget {
  const ChildHomeScreen({
    super.key,
    required this.compact,
    this.profile,
    this.onStartTraining,
  });

  /// Phone layout (short side < 600).
  final bool compact;

  /// Child shown; the current child (`currentChildProvider`) when null.
  final DemoChildProfile? profile;

  /// "Start training": opens the first game (D71). When null, the
  /// coming-soon page (BK-101).
  final VoidCallback? onStartTraining;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Reads the games now, so the skills world opens complete (U14).
    ref.listen(worldsWithGamesProvider, (_, _) {});
    final girl = ref.watch(childGenderProvider) == ChildGender.girl;
    final DemoChildProfile base = profile ?? ref.watch(currentChildProvider);
    // BK-067: the child's own stars and badges once known (the demo
    // child's progress starts from the demo numbers).
    final progress = profile == null
        ? ref.watch(childProgressProvider).value
        : null;
    final shown = progress == null
        ? base
        : DemoChildProfile(
            childRef: base.childRef,
            nameAr: base.nameAr,
            nameEn: base.nameEn,
            gender: base.gender,
            journeyStage: base.journeyStage,
            stageProgress: base.stageProgress,
            activitiesCompleted: base.activitiesCompleted,
            stars: progress.stars,
            badges: progress.badges.length,
            todayActivityCount: base.todayActivityCount,
          );
    final avatar = profile == null ? ref.watch(avatarChoiceProvider) : null;
    final f = HomeSizes.factor(MediaQuery.sizeOf(context));
    return LayoutBuilder(
      key: const Key('childHomeScreen'),
      builder: (context, constraints) {
        final m = HomeSizes(f, constraints.biggest, compact: compact);
        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: m.padSide,
            vertical: m.padVertical,
          ),
          child: Center(
            child: SizedBox(
              width: m.cardWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ChildGreeting(profile: shown, m: m, avatar: avatar),
                  SizedBox(height: m.gapHeader),
                  SizedBox(
                    height: m.cardHeight,
                    child: _TrainingCard(
                      m: m,
                      girl: girl,
                      onStart: onStartTraining,
                    ),
                  ),
                  SizedBox(height: m.gapCounters),
                  _Counters(profile: shown, m: m),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Sizes of C01 (D61). [f] is 1 on the 393-dp phone, a little less on
/// narrower phones and 1.5 on tablets; the card takes the room left.
class HomeSizes {
  HomeSizes(this.f, Size content, {required this.compact}) {
    final maxWidth = content.width - 2 * padSide;
    final forCard =
        content.height -
        2 * padVertical -
        avatar -
        gapHeader -
        gapCounters -
        counterHeight;
    // The card keeps about the shape of the reference card (2.75 : 1);
    // on tall screens it stops growing and the column is centred.
    cardHeight = math.max(0, math.min(forCard, maxWidth / cardAspect));
    cardWidth = math.min(maxWidth, cardHeight * cardAspectMax);
  }

  /// Scale of text, buttons, avatar and counters on a screen of [size].
  static double factor(Size size) => BinaaFixedSizes.factor(size);

  final double f;
  final bool compact;

  /// Width : height of the card in the references.
  static const double cardAspect = 2.75;

  /// Widest card (short phones): the picture still shows the whole boy.
  static const double cardAspectMax = 3.4;

  late final double cardHeight;
  late final double cardWidth;

  double get padSide => BinaaChildSizes.pageSide(compact: compact);
  double get padVertical => BinaaChildSizes.pageVertical(compact: compact);

  double get avatar => BinaaChildSizes.avatar * f;
  double get greetingFont => BinaaChildTypeScale.pageTitle * f;
  double get gapHeader => 6 * f;
  double get gapCounters => 12 * f;

  double get cardRadius => BinaaChildSizes.cardRadius * f;
  double get cardBorder => 6 * f;
  double get cardPadding => 16 * f;

  double get titleFont => BinaaChildTypeScale.heroTitle * f;
  double get underlineWidth => 120 * f;
  double get subtitleFont => BinaaChildTypeScale.lead * f;
  double get buttonHeight =>
      math.max(BinaaChildSizes.buttonHeight * f, BinaaSizes.minTouchTarget);
  double get buttonWidth => 200 * f;
  double get buttonFont => BinaaChildTypeScale.buttonLarge * f;

  double get counterHeight =>
      math.max(BinaaChildSizes.counterHeight * f, BinaaSizes.minTouchTarget);
  double get counterWidth => BinaaChildSizes.counterWidth * f;
  double get counterFont => BinaaChildTypeScale.counter * f;
  double get counterIcon => BinaaChildSizes.counterIcon * f;
  double get counterGap => BinaaChildSizes.cardGap * f;
}

/// Avatar with the lilac ring and «أهلًا يا بطل» (C01, reference
/// BK-099_01); also the header of the coming-soon page (BK-101).
class ChildGreeting extends ConsumerWidget {
  const ChildGreeting({
    super.key,
    required this.profile,
    required this.m,
    this.startPadding,
    this.avatar,
  });

  final DemoChildProfile profile;
  final HomeSizes m;

  /// The avatar chosen in C08 (BK-067); without one, the boy or the girl
  /// in the lilac ring.
  final AvatarChoice? avatar;

  /// Space before the avatar; the card padding of C01 when null.
  final double? startPadding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final girl = ref.watch(childGenderProvider) == ChildGender.girl;
    final tokens = BinaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final highContrast = tokens.mode == BinaaThemeMode.highContrast;
    return Padding(
      padding: EdgeInsetsDirectional.only(start: startPadding ?? m.cardPadding),
      child: Row(
        children: [
          Container(
            key: const Key('childAvatar'),
            width: m.avatar,
            height: m.avatar,
            padding: EdgeInsets.all(3 * m.f),
            decoration: BoxDecoration(
              color: tokens.surfaceCard,
              shape: BoxShape.circle,
              border: highContrast
                  ? Border.all(
                      color: tokens.outline,
                      width: tokens.outlineWidth,
                    )
                  : null,
              boxShadow: tokens.cardShadow,
            ),
            // White ring outside, lilac ring and background inside, as in
            // the reference.
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color.lerp(tokens.primary, tokens.surfaceCard, 0.86),
                border: Border.all(
                  color: avatarFrameColor(
                    tokens,
                    avatar?.frame ?? AvatarFrame.lilac,
                  ),
                  width: 2 * m.f,
                ),
              ),
              child: BinaaIllustration(
                (avatar?.character ?? (girl ? 'girl' : 'boy')) == 'girl'
                    ? BinaaIllustrations.girlAvatar
                    : BinaaIllustrations.boyAvatar,
                circle: true,
              ),
            ),
          ),
          SizedBox(width: BinaaSpacing.md * m.f),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                l10n.childHomeHello(girl ? 'female' : profile.gender),
                key: const Key('childHomeHello'),
                maxLines: 1,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: m.greetingFont,
                  fontWeight: BinaaFonts.extraBold,
                  color: highContrast ? tokens.ink : tokens.primaryDark,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrainingCard extends StatelessWidget {
  const _TrainingCard({required this.m, this.girl = false, this.onStart});

  final HomeSizes m;

  /// The character of the calm card (U06): the girl instead of the boy.
  final bool girl;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final ltr = Directionality.of(context) == TextDirection.ltr;
    final highContrast = tokens.mode == BinaaThemeMode.highContrast;
    final inner = BorderRadius.circular(m.cardRadius - m.cardBorder);

    final text = FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.todayTrainingTitle,
            maxLines: 1,
            style: textTheme.headlineMedium?.copyWith(
              fontSize: m.titleFont,
              fontWeight: BinaaFonts.extraBold,
              color: highContrast ? tokens.ink : tokens.primaryDark,
              height: 1.25,
            ),
          ),
          // Short golden line under the title, as in the reference.
          Container(
            width: m.underlineWidth,
            height: 4 * m.f,
            margin: EdgeInsets.only(top: 2 * m.f, bottom: 8 * m.f),
            decoration: BoxDecoration(
              color: highContrast ? tokens.ink : tokens.star,
              borderRadius: BorderRadius.circular(2 * m.f),
            ),
          ),
          Text(
            l10n.todayTrainingSubtitle,
            maxLines: 1,
            style: textTheme.bodyLarge?.copyWith(
              fontSize: m.subtitleFont,
              color: tokens.ink,
              height: 1.4,
            ),
          ),
          SizedBox(height: 14 * m.f),
          SizedBox(
            width: m.buttonWidth,
            // The play sign sits on the right of the word in both languages
            // (reference BK-099_01): the button row is laid out left to
            // right; the label is one word, so it reads the same.
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: GradientButton(
                key: const Key('startTrainingButton'),
                label: l10n.startTraining,
                icon: Icons.play_arrow_rounded,
                // A play sign always points right, as in the reference.
                mirrorIconInRtl: false,
                centerLabel: true,
                height: m.buttonHeight,
                textStyle: textTheme.titleLarge?.copyWith(
                  fontSize: m.buttonFont,
                ),
                onPressed:
                    onStart ??
                    () => ChildShell.openComingSoon(
                      context,
                      highlight: ChildDestination.home,
                    ),
              ),
            ),
          ),
        ],
      ),
    );

    final card = Container(
      key: const Key('todayTrainingCard'),
      padding: EdgeInsets.all(m.cardBorder),
      decoration: BoxDecoration(
        color: highContrast ? tokens.outline : tokens.surfaceCard,
        borderRadius: BorderRadius.circular(m.cardRadius),
        boxShadow: tokens.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: inner,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (tokens.calm)
              // Calm mode: one small still character, no painted scene.
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 0.78,
                  child: BinaaIllustration(
                    girl
                        ? BinaaIllustrations.girlListen
                        : BinaaIllustrations.boyListen,
                    key: const Key('trainingPicture'),
                    mirrorInLtr: true,
                  ),
                ),
              )
            else if (girl)
              // The painted scene shows the boy (AR-041 asks for the girl):
              // the girl stands in the drawn scene of the choice screen.
              _GirlScene(mirror: ltr)
            else
              BinaaIllustration(
                BinaaIllustrations.childHomeTraining,
                key: const Key('trainingPicture'),
                fit: BoxFit.cover,
                // Top aligned: the cut-out above the card always meets it.
                alignment: Alignment.topLeft,
                flipX: ltr,
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1,
                child: Padding(
                  padding: EdgeInsets.all(m.cardPadding),
                  child: highContrast
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            color: tokens.surfaceCard,
                            borderRadius: BorderRadius.circular(
                              m.cardRadius / 2,
                            ),
                          ),
                          child: Center(child: text),
                        )
                      : Center(child: text),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (tokens.calm || girl) return card;
    // As in the reference, the boy comes out of the card: his hair and the
    // golden sparks by his raised fist rise over the top edge.
    return LayoutBuilder(
      builder: (context, box) {
        final innerWidth = box.maxWidth - 2 * m.cardBorder;
        final innerHeight = box.maxHeight - 2 * m.cardBorder;
        // Scale of the picture (BoxFit.cover, top left) in dp per source
        // pixel of BK-099_01.
        final s = math.max(
          innerWidth / _PictureGeometry.width,
          innerHeight / _PictureGeometry.height,
        );
        // Left edge in the Arabic picture (boy on the left); English
        // flips the picture, so positions are mirrored.
        double left(double sourceX, double sourceWidth) {
          final x = (sourceX - _PictureGeometry.left) * s;
          return m.cardBorder + (ltr ? innerWidth - x - sourceWidth * s : x);
        }

        const top = _PictureGeometry.top;
        final hairTop = BinaaIllustrations.childHomeTrainingTop;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: card),
            Positioned(
              left: left(_PictureGeometry.hairLeft, _PictureGeometry.hairWidth),
              top: m.cardBorder - (top - _PictureGeometry.hairTop) * s,
              width: _PictureGeometry.hairWidth * s,
              height: (top - _PictureGeometry.hairTop) * s,
              child: IgnorePointer(
                child: BinaaIllustration(
                  hairTop,
                  key: const Key('deco_trainingBoyTop'),
                  fit: BoxFit.fill,
                  flipX: ltr,
                  showPlaceholder: false,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The girl in the drawn scene of the choice screen, on the end half of the
/// card (left in Arabic, right in English).
class _GirlScene extends StatelessWidget {
  const _GirlScene({required this.mirror});

  final bool mirror;

  @override
  Widget build(BuildContext context) {
    final palette = BinaaChoicePalette.of(BinaaTokens.of(context));
    return CustomPaint(
      painter: ChoiceScenePainter(palette: palette, mirror: mirror),
      child: Align(
        alignment: AlignmentDirectional.bottomEnd,
        child: FractionallySizedBox(
          widthFactor: 0.5,
          heightFactor: 0.96,
          child: BinaaIllustration(
            BinaaIllustrations.girlCheer,
            key: const Key('trainingPicture'),
            mirrorInLtr: true,
          ),
        ),
      ),
    );
  }
}

/// Where the card picture and its cut-out come from in the reference
/// BK-099_01 (source pixels): the picture is the inside of the card (text
/// and button painted out), the cut-out the boy's hair and the sparks
/// above it.
abstract final class _PictureGeometry {
  static const double left = 102;
  static const double top = 206;
  static const double width = 1324;
  static const double height = 460;
  static const double hairLeft = 360;
  static const double hairTop = 150;
  static const double hairWidth = 380;
}

class _Counters extends StatelessWidget {
  const _Counters({required this.profile, required this.m});

  final DemoChildProfile profile;
  final HomeSizes m;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _Counter(
          key: const Key('starsCounter'),
          value: profile.stars,
          icon: Icons.star_rounded,
          iconColor: tokens.star,
          label: l10n.homeStarsLabel(profile.stars),
          m: m,
        ),
        SizedBox(width: m.counterGap),
        _Counter(
          key: const Key('badgesCounter'),
          value: profile.badges,
          medal: true,
          icon: Icons.star_rounded,
          iconColor: tokens.star,
          label: l10n.homeBadgesLabel(profile.badges),
          m: m,
        ),
      ],
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({
    super.key,
    this.medal = false,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.m,
  });

  /// Gold medal on a purple ribbon (reference) instead of [icon].
  final bool medal;
  final int value;
  final IconData icon;
  final Color iconColor;
  final String label;
  final HomeSizes m;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final highContrast = tokens.mode == BinaaThemeMode.highContrast;
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        width: m.counterWidth,
        height: m.counterHeight,
        decoration: BoxDecoration(
          color: tokens.surfaceCard,
          borderRadius: BorderRadius.circular(m.counterHeight / 2),
          border: highContrast
              ? Border.all(color: tokens.outline, width: tokens.outlineWidth)
              : null,
          boxShadow: tokens.cardShadow,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (medal)
              SizedBox(
                width: m.counterIcon,
                height: m.counterIcon,
                child: CustomPaint(
                  painter: _MedalPainter(
                    ribbon: highContrast ? tokens.ink : tokens.primary,
                    disc: highContrast ? tokens.surfaceCard : iconColor,
                    rim: highContrast
                        ? tokens.ink
                        : Color.lerp(iconColor, tokens.tertiary, 0.5)!,
                  ),
                ),
              )
            else
              Icon(
                icon,
                size: m.counterIcon,
                color: highContrast ? tokens.ink : iconColor,
              ),
            SizedBox(width: BinaaSpacing.sm * m.f),
            Text(
              // Western digits (D43).
              '$value',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: m.counterFont,
                fontWeight: BinaaFonts.extraBold,
                color: highContrast ? tokens.ink : tokens.primaryDark,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gold medal on a purple V ribbon with a star in the middle (reference
/// BK-099_01), drawn in token colours.
class _MedalPainter extends CustomPainter {
  _MedalPainter({required this.ribbon, required this.disc, required this.rim});

  final Color ribbon;
  final Color disc;
  final Color rim;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final ribbonPaint = Paint()..color = ribbon;
    // Two straps meeting behind the disc.
    canvas
      ..drawPath(
        Path()
          ..moveTo(w * 0.12, 0)
          ..lineTo(w * 0.38, 0)
          ..lineTo(w * 0.58, h * 0.5)
          ..lineTo(w * 0.36, h * 0.5)
          ..close(),
        ribbonPaint,
      )
      ..drawPath(
        Path()
          ..moveTo(w * 0.88, 0)
          ..lineTo(w * 0.62, 0)
          ..lineTo(w * 0.42, h * 0.5)
          ..lineTo(w * 0.64, h * 0.5)
          ..close(),
        ribbonPaint,
      );
    final centre = Offset(w * 0.5, h * 0.64);
    final r = w * 0.34;
    canvas
      ..drawCircle(centre, r, Paint()..color = rim)
      ..drawCircle(centre, r * 0.8, Paint()..color = disc);
    // Five-pointed star.
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final rr = i.isEven ? r * 0.5 : r * 0.22;
      final p = centre + Offset(math.cos(a) * rr, math.sin(a) * rr);
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(star..close(), Paint()..color = rim);
  }

  @override
  bool shouldRepaint(_MedalPainter old) =>
      old.ribbon != ribbon || old.disc != disc || old.rim != rim;
}
