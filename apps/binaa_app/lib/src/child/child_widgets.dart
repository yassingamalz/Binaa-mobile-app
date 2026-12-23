import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/illustrations.dart';
import '../common/progress_bar.dart';
import '../demo/demo_child_profile.dart';

/// Rounded card of the child screens. Colours, outline and shadow from
/// [BinaaTokens] (flat in low-stimulation mode, 2 dp black outline in high
/// contrast). [gradient] and [color] only apply in standard mode.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.color,
    this.gradient,
    this.padding = const EdgeInsets.all(BinaaSpacing.md),
    this.radius = BinaaRadius.lg,
    this.clip = false,
  });

  final Widget child;
  final Color? color;
  final Gradient? gradient;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Clip the content to the rounded shape (illustrations inside a card).
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final standard = tokens.mode == BinaaThemeMode.standard;
    var decoration = tokens.cardDecoration(radius: radius);
    if (standard) {
      decoration = decoration.copyWith(
        color: color ?? tokens.surfaceCard,
        gradient: gradient,
      );
    }
    return Container(
      padding: padding,
      clipBehavior: clip ? Clip.antiAlias : Clip.none,
      decoration: decoration,
      child: child,
    );
  }
}

/// Round child avatar (AR-004 boy_avatar.png) in a lilac ring.
class ChildAvatar extends StatelessWidget {
  const ChildAvatar({super.key, required this.size});

  /// Outer diameter.
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final ring = (size * 0.045).clamp(2.0, 6.0);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(ring),
      decoration: BoxDecoration(
        color: tokens.surfaceTint,
        shape: BoxShape.circle,
        border: Border.all(
          color: tokens.mode == BinaaThemeMode.highContrast
              ? tokens.outline
              : tokens.primary.withValues(alpha: 0.28),
          width: tokens.mode == BinaaThemeMode.highContrast
              ? tokens.outlineWidth
              : ring,
        ),
        boxShadow: tokens.cardShadow,
      ),
      child: ClipOval(
        child: ColoredBox(
          color: tokens.surface,
          child: BinaaIllustration(
            BinaaIllustrations.boyAvatar,
            width: size,
            height: size,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            semanticLabel: AppLocalizations.of(context).childAvatarLabel,
          ),
        ),
      ),
    );
  }
}

/// Journey stage text and progress bar (D23: "Level 2 – 65%" renamed as a
/// stage of the app journey; no percentage shown to the child).
class JourneyStageProgress extends StatelessWidget {
  const JourneyStageProgress({
    super.key,
    required this.profile,
    this.style,
    this.barHeight = 10,
    this.gap = BinaaSpacing.xs,
  });

  final DemoChildProfile profile;
  final TextStyle? style;
  final double barHeight;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Shrinks instead of cutting the text (long English wording).
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            l10n.journeyStage(profile.journeyStage),
            key: const Key('journeyStageText'),
            style: style ?? Theme.of(context).textTheme.titleSmall,
            maxLines: 1,
          ),
        ),
        SizedBox(height: gap),
        BinaaProgressBar(
          value: profile.stageProgress,
          height: barHeight,
          semanticsValue: l10n.journeyStageProgress(
            (profile.stageProgress * 100).round(),
          ),
        ),
      ],
    );
  }
}

/// White pill with the journey stage and a big star (child home header,
/// reference BK-032_03: star at the end side).
class JourneyStageChip extends StatelessWidget {
  const JourneyStageChip({super.key, required this.profile, this.scale = 1});

  final DemoChildProfile profile;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SoftCard(
      key: const Key('journeyStageChip'),
      radius: 40 * scale,
      padding: EdgeInsetsDirectional.fromSTEB(
        28 * scale,
        12 * scale,
        16 * scale,
        12 * scale,
      ),
      child: Row(
        children: [
          Expanded(
            child: JourneyStageProgress(
              profile: profile,
              barHeight: (12 * scale).clamp(8, 14),
              gap: 8 * scale,
              style: textTheme.titleMedium?.copyWith(
                fontSize: (19 * scale).clamp(BinaaTypeScale.childMinimum, 24),
                fontWeight: BinaaFonts.extraBold,
                color: tokens.ink,
              ),
            ),
          ),
          SizedBox(width: 14 * scale),
          Icon(
            Icons.star_rounded,
            color: tokens.star,
            size: (60 * scale).clamp(30, 72),
          ),
        ],
      ),
    );
  }
}

/// An icon above a centred title, the two centred as one group in the
/// available box (world tiles, BK-095).
///
/// The title is measured first (up to two lines, with the system text
/// scale); the icon gets the remaining height, at most [maxIconShare] of
/// the width. If even the title does not fit (very large text), the group
/// shrinks instead of overflowing.
class IconTitleGroup extends StatelessWidget {
  const IconTitleGroup({
    super.key,
    required this.icon,
    required this.title,
    required this.style,
    this.gap = BinaaSpacing.xs,
    this.maxIconShare = 0.62,
  });

  /// Builds the icon for a square of the given size.
  final Widget Function(double size) icon;
  final String title;
  final TextStyle? style;

  /// Space between the icon and the title.
  final double gap;

  /// Largest icon size as a share of the width.
  final double maxIconShare;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final style = styleFittingWords(context, title, this.style, width);
        final painter = TextPainter(
          text: TextSpan(text: title, style: style),
          textAlign: TextAlign.center,
          textDirection: Directionality.of(context),
          locale: Localizations.maybeLocaleOf(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 2,
        )..layout(maxWidth: width);
        final titleHeight = painter.height;
        painter.dispose();
        final iconSize = math.max(
          0.0,
          math.min(
            constraints.maxHeight - titleHeight - gap,
            width * maxIconShare,
          ),
        );
        return Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: width,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (iconSize >= BinaaSizes.icon) ...[
                    icon(iconSize),
                    SizedBox(height: gap),
                  ],
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: style,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// [style] with its font size reduced (never below the child minimum)
/// until [text] fits in [maxLines] lines of [width]: the text is never cut
/// or ellipsised (BK-105, D58: large system fonts).
TextStyle? styleFittingLines(
  BuildContext context,
  String text,
  TextStyle? style,
  double width, {
  required int maxLines,
}) {
  if (style == null || width <= 0 || !width.isFinite) return style;
  final scaler = MediaQuery.textScalerOf(context);
  var size = style.fontSize ?? BinaaTypeScale.titleMedium;
  for (var i = 0; i < 20; i++) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(fontSize: size),
      ),
      textDirection: Directionality.of(context),
      locale: Localizations.maybeLocaleOf(context),
      textScaler: scaler,
      maxLines: maxLines,
    )..layout(maxWidth: width - 2);
    final fits = !painter.didExceedMaxLines;
    painter.dispose();
    if (fits || size <= BinaaTypeScale.childMinimum) break;
    size = math.max(size * 0.94, BinaaTypeScale.childMinimum);
  }
  return style.copyWith(fontSize: size);
}

/// [style] with its font size reduced (never below the child minimum) so
/// that the longest word of [text] fits in [width]: titles wrap between
/// words and are never broken inside a word (docs/10-design-system.md
/// section 10).
TextStyle? styleFittingWords(
  BuildContext context,
  String text,
  TextStyle? style,
  double width,
) {
  if (style == null || width <= 0) return style;
  final scaler = MediaQuery.textScalerOf(context);
  var widest = 0.0;
  for (final word in text.split(RegExp(r'\s+'))) {
    if (word.isEmpty) continue;
    final painter = TextPainter(
      text: TextSpan(text: word, style: style),
      textDirection: Directionality.of(context),
      locale: Localizations.maybeLocaleOf(context),
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    widest = math.max(widest, painter.width);
    painter.dispose();
  }
  final size = style.fontSize ?? BinaaTypeScale.titleMedium;
  // A small margin: the paragraph lays the word out with sub-pixel
  // rounding.
  final room = width - 2;
  if (widest <= room) return style;
  return style.copyWith(
    fontSize: math.max(size * room / widest, BinaaTypeScale.childMinimum),
  );
}

/// Name on a picture tile (skill worlds C02, topics of a world): two lines
/// of room. Long names wrap; with large system text a name that needs more
/// shrinks to fit (never cut), and a single long word never breaks.
class TileLabel extends StatelessWidget {
  const TileLabel(
    this.text, {
    super.key,
    required this.fontSize,
    required this.color,
  });

  final String text;
  final double fontSize;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.textScalerOf(context).scale(fontSize) * 1.15 * 2,
    child: LayoutBuilder(
      builder: (context, box) => FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: text.contains(' ') ? box.maxWidth : null,
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: fontSize,
              fontWeight: BinaaFonts.extraBold,
              color: color,
              height: 1.15,
            ),
          ),
        ),
      ),
    ),
  );
}
