import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../common/entry_header.dart';
import '../common/gradient_button.dart';
import '../common/illustrations.dart';
import '../demo/demo_child_profile.dart';
import 'child_nav_rail.dart';
import 'child_shell.dart';

/// Child home C01 (BK-099, references BK-099_01 phone and BK-099_01b
/// tablet): greeting with the avatar, one big card "today's training"
/// with the cheering boy and a big start button, and two counters (stars
/// and badges). No streak, no scores (D23).
///
/// D61: text, buttons, the avatar and the counters have the size of the
/// 393-dp phone on every phone (a little less on narrower phones) and
/// ×1.5 on tablets ([FixedSizes]); the card picture and the gaps follow
/// the screen. Everything fits without scrolling on every device of the
/// matrix; extra height on tablets is split above and below.
///
/// D46: the layout follows the text direction. The card picture is drawn
/// for Arabic (boy on the end side, LEFT); English flips it.
class ChildHomeScreen extends ConsumerWidget {
  const ChildHomeScreen({super.key, required this.compact, this.profile});

  /// Phone layout (short side < 600).
  final bool compact;

  /// Child shown; the current child (`currentChildProvider`) when null.
  final DemoChildProfile? profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DemoChildProfile shown = profile ?? ref.watch(currentChildProvider);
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
                  _Greeting(profile: shown, m: m),
                  SizedBox(height: m.gapHeader),
                  SizedBox(
                    height: m.cardHeight,
                    child: _TrainingCard(m: m),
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
  static double factor(Size size) =>
      FixedSizes.scale(FixedSizes.phoneWidth, size);

  final double f;
  final bool compact;

  /// Width : height of the card in the references.
  static const double cardAspect = 2.75;

  /// Widest card (short phones): the picture still shows the whole boy.
  static const double cardAspectMax = 3.4;

  late final double cardHeight;
  late final double cardWidth;

  double get padSide => compact ? BenaaSpacing.md : BenaaSpacing.xl;
  double get padVertical => compact ? BenaaSpacing.sm : BenaaSpacing.lg;

  double get avatar => 64 * f;
  double get greetingFont => 28 * f;
  double get gapHeader => 6 * f;
  double get gapCounters => 12 * f;

  double get cardRadius => 28 * f;
  double get cardBorder => 4 * f;
  double get cardPadding => 16 * f;

  double get titleFont => 30 * f;
  double get underlineWidth => 96 * f;
  double get subtitleFont => 16 * f;
  double get buttonHeight => math.max(50 * f, BenaaSizes.minTouchTarget);
  double get buttonWidth => 200 * f;
  double get buttonFont => 22 * f;

  double get counterHeight => math.max(44 * f, BenaaSizes.minTouchTarget);
  double get counterWidth => 132 * f;
  double get counterFont => 22 * f;
  double get counterIcon => 30 * f;
  double get counterGap => 16 * f;
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.profile, required this.m});

  final DemoChildProfile profile;
  final HomeSizes m;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final highContrast = tokens.mode == BenaaThemeMode.highContrast;
    return Padding(
      padding: EdgeInsetsDirectional.only(start: m.cardPadding),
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
            child: const BenaaIllustration(
              BenaaIllustrations.boyAvatar,
              circle: true,
            ),
          ),
          SizedBox(width: BenaaSpacing.md * m.f),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                l10n.childHomeHello(profile.gender),
                key: const Key('childHomeHello'),
                maxLines: 1,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: m.greetingFont,
                  fontWeight: BenaaFonts.bold,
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
  const _TrainingCard({required this.m});

  final HomeSizes m;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final ltr = Directionality.of(context) == TextDirection.ltr;
    final highContrast = tokens.mode == BenaaThemeMode.highContrast;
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
              fontWeight: BenaaFonts.bold,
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
            child: GradientButton(
              key: const Key('startTrainingButton'),
              label: l10n.startTraining,
              icon: Icons.play_arrow_rounded,
              // A play sign always points right, as in the reference.
              mirrorIconInRtl: false,
              centerLabel: true,
              height: m.buttonHeight,
              textStyle: textTheme.titleLarge?.copyWith(fontSize: m.buttonFont),
              onPressed: () => ChildShell.openComingSoon(
                context,
                highlight: ChildDestination.home,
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
            BenaaIllustration(
              BenaaIllustrations.childHomeTraining,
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

    // As in the reference, the boy comes out of the card: his hair rises
    // over the top edge, with golden sparks by the raised fist.
    return LayoutBuilder(
      builder: (context, box) {
        final innerWidth = box.maxWidth - 2 * m.cardBorder;
        final innerHeight = box.maxHeight - 2 * m.cardBorder;
        // Scale of the picture (BoxFit.cover, top left) in dp per source
        // pixel of BK-099_01c.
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
        final hairTop = BenaaIllustrations.childHomeTrainingTop;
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
                child: BenaaIllustration(
                  hairTop,
                  key: const Key('deco_trainingBoyTop'),
                  fit: BoxFit.fill,
                  flipX: ltr,
                  showPlaceholder: false,
                ),
              ),
            ),
            if (!highContrast)
              Positioned(
                left: left(
                  _PictureGeometry.sparksLeft,
                  _PictureGeometry.sparks,
                ),
                top: m.cardBorder + (_PictureGeometry.sparksTop - top) * s,
                width: _PictureGeometry.sparks * s,
                height: _PictureGeometry.sparks * s,
                child: IgnorePointer(
                  child: CustomPaint(
                    key: const Key('deco_trainingSparks'),
                    painter: _SparksPainter(color: tokens.star, pointLeft: ltr),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Where the card picture and its cut-out come from in the reference
/// BK-099_01c (source pixels): the picture is the inside of the card, the
/// cut-out the boy's hair above it.
abstract final class _PictureGeometry {
  static const double left = 166;
  static const double top = 252;
  static const double width = 1348;
  static const double height = 438;
  static const double hairLeft = 300;
  static const double hairTop = 176;
  static const double hairWidth = 500;

  /// Box of the sparks, up and to the side of the raised fist.
  static const double sparksLeft = 755;
  static const double sparksTop = 200;
  static const double sparks = 110;
}

/// Three short golden strokes fanning out from the raised fist (bottom
/// corner of the box on the boy's side) – reference BK-099_01.
class _SparksPainter extends CustomPainter {
  _SparksPainter({required this.color, required this.pointLeft});

  final Color color;

  /// English: the picture is flipped, the sparks fan out to the left.
  final bool pointLeft;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.width * 0.09
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final h = size.height;
    double x(double v) => pointLeft ? w - v : v;
    for (final degrees in [72.0, 47.0, 22.0]) {
      final a = degrees * math.pi / 180;
      final from = 0.38 * w;
      final to = 0.88 * w;
      canvas.drawLine(
        Offset(x(math.cos(a) * from), h - math.sin(a) * from),
        Offset(x(math.cos(a) * to), h - math.sin(a) * to),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SparksPainter old) =>
      old.color != color || old.pointLeft != pointLeft;
}

class _Counters extends StatelessWidget {
  const _Counters({required this.profile, required this.m});

  final DemoChildProfile profile;
  final HomeSizes m;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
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
          icon: Icons.military_tech_rounded,
          iconColor: tokens.secondary,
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
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.m,
  });

  final int value;
  final IconData icon;
  final Color iconColor;
  final String label;
  final HomeSizes m;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final highContrast = tokens.mode == BenaaThemeMode.highContrast;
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
            Icon(
              icon,
              size: m.counterIcon,
              color: highContrast ? tokens.ink : iconColor,
            ),
            SizedBox(width: BenaaSpacing.sm * m.f),
            Text(
              // Western digits (D43).
              '$value',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: m.counterFont,
                fontWeight: BenaaFonts.bold,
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
