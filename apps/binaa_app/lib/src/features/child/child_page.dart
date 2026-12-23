import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../child/child_home_screen.dart' show HomeSizes;
import '../../child/skills_world_screen.dart' show TitleRays;
import '../../choice/child_gender.dart';
import '../../common/illustrations.dart';

/// Layout of the child pages C03, C07, C08 (references C03_01, C07_01,
/// C08_01): a title with golden rays at the top, the boy or girl of the
/// A-GENDER choice standing on the end side (left in Arabic, D46), and
/// the page's content in the remaining room. [f] is the D61 size factor.
class ChildPage extends ConsumerWidget {
  const ChildPage({
    super.key,
    required this.title,
    required this.builder,
    this.pose = ChildPose.cheer,
    this.showCharacter = true,
    this.action,
    this.titleEndShare = 0,
  });

  final String title;

  /// Builds the content for its box size and the size factor.
  final Widget Function(BuildContext context, Size box, double f) builder;

  final ChildPose pose;
  final bool showCharacter;

  /// A button in the title's row, placed with a directional [Align]; [box]
  /// is the size of the row.
  final Widget Function(BuildContext context, Size box, double f)? action;

  /// Share of the width the title leaves free on the end side (for
  /// [action]).
  final double titleEndShare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = BinaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final f = HomeSizes.factor(MediaQuery.sizeOf(context));
    final compact =
        MediaQuery.sizeOf(context).shortestSide < BinaaBreakpoints.medium;
    final girl = ref.watch(childGenderProvider) == ChildGender.girl;
    final highContrast = tokens.mode == BinaaThemeMode.highContrast;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final pad = compact ? BinaaSpacing.md : BinaaSpacing.xl;
        final titleFont = 30 * f;
        final titleHeight =
            MediaQuery.textScalerOf(context).scale(titleFont) * 1.45;
        final gap = math.max(
          8 * f,
          // Room for a child-sized button beside the title, with some air
          // above it (BK-149, C92).
          action == null
              ? 0.0
              : BinaaSizes.childTouchTarget + 8 - pad - titleHeight,
        );
        final characterWidth = showCharacter ? size.width * 0.22 : 0.0;
        final spec = switch ((girl, pose)) {
          (true, ChildPose.cheer) => BinaaIllustrations.girlCheer,
          (true, ChildPose.point) => BinaaIllustrations.girlPoint,
          (false, ChildPose.cheer) => BinaaIllustrations.boyCheer,
          (false, ChildPose.point) => BinaaIllustrations.boyPoint,
        };
        final contentSize = Size(
          math.max(0, size.width - characterWidth - 2 * pad),
          math.max(0, size.height - titleHeight - 2 * pad - gap),
        );
        return Stack(
          children: [
            if (showCharacter)
              PositionedDirectional(
                end: 0,
                bottom: 0,
                width: characterWidth,
                height: size.height * 0.86,
                child: IgnorePointer(
                  child: BinaaIllustration(
                    spec,
                    key: const Key('childPageCharacter'),
                    mirrorInLtr: true,
                    alignment: Alignment.bottomCenter,
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsetsDirectional.only(
                start: pad,
                end: pad + characterWidth,
                top: pad,
                bottom: pad,
              ),
              child: Column(
                children: [
                  Container(
                    height: titleHeight,
                    padding: EdgeInsetsDirectional.only(
                      end: contentSize.width * titleEndShare,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TitleRays(
                            size: 26 * f,
                            color: tokens.star,
                            start: true,
                          ),
                          SizedBox(width: 12 * f),
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              key: const Key('childPageTitle'),
                              maxLines: 1,
                              style: textTheme.headlineMedium?.copyWith(
                                fontSize: titleFont,
                                fontWeight: BinaaFonts.extraBold,
                                color: highContrast
                                    ? tokens.ink
                                    : tokens.primaryDark,
                                height: 1.3,
                              ),
                            ),
                          ),
                          SizedBox(width: 12 * f),
                          TitleRays(
                            size: 26 * f,
                            color: tokens.star,
                            start: false,
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: gap),
                  Expanded(child: builder(context, contentSize, f)),
                ],
              ),
            ),
            if (action case final action?)
              PositionedDirectional(
                top: 0,
                start: pad,
                width: contentSize.width,
                height: pad + titleHeight + gap,
                child: action(
                  context,
                  Size(contentSize.width, pad + titleHeight + gap),
                  f,
                ),
              ),
          ],
        );
      },
    );
  }
}

enum ChildPose { cheer, point }

/// A round white button of the child pages with a picture sign; the touch
/// target is never below 64 dp. Faded and still when [onTap] is null.
class RoundChildButton extends StatelessWidget {
  const RoundChildButton({
    super.key,
    required this.icon,
    required this.label,
    required this.size,
    required this.onTap,
  });

  final IconData icon;

  /// For screen readers.
  final String label;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final standard = tokens.mode == BinaaThemeMode.standard;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: math.max(size, BinaaSizes.childTouchTarget),
          child: Center(
            child: Opacity(
              opacity: onTap == null ? 0.35 : 1,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tokens.surfaceCard,
                  border: Border.all(
                    color: standard ? tokens.primary : tokens.outlineStrong,
                    width: 2,
                  ),
                ),
                child: Icon(icon, size: size * 0.6, color: tokens.primary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A white rounded card of the child pages (token card decoration).
class ChildCard extends StatelessWidget {
  const ChildCard({
    super.key,
    required this.child,
    required this.f,
    this.padding,
  });

  final Widget child;
  final double f;
  final double? padding;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return Container(
      padding: EdgeInsets.all(padding ?? 10 * f),
      decoration: tokens.cardDecoration(radius: 24 * f),
      child: child,
    );
  }
}

/// Greys out a picture that is not unlocked yet (calm, no red, no cross).
class LockedPicture extends StatelessWidget {
  const LockedPicture({
    super.key,
    required this.locked,
    required this.child,
    required this.lockSize,
  });

  final bool locked;
  final Widget child;
  final double lockSize;

  @override
  Widget build(BuildContext context) {
    if (!locked) return child;
    final tokens = BinaaTokens.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child: Opacity(
            opacity: 0.55,
            child: ColorFiltered(
              colorFilter: const ColorFilter.matrix([
                0.33, 0.33, 0.33, 0, 20, //
                0.33, 0.33, 0.33, 0, 20, //
                0.33, 0.33, 0.33, 0, 20, //
                0, 0, 0, 1, 0, //
              ]),
              child: child,
            ),
          ),
        ),
        PositionedDirectional(
          end: 0,
          bottom: 0,
          child: Container(
            width: lockSize,
            height: lockSize,
            decoration: BoxDecoration(
              color: tokens.surfaceCard,
              shape: BoxShape.circle,
              border: Border.all(color: tokens.outline, width: 1.5),
            ),
            child: Icon(
              Icons.lock_rounded,
              size: lockSize * 0.55,
              color: tokens.ink.withValues(alpha: 0.6),
            ),
          ),
        ),
      ],
    );
  }
}

/// Picture from an asset path (badges, rewards) with a calm grey box when
/// the file is missing.
class ChildAssetPicture extends StatelessWidget {
  const ChildAssetPicture(this.assetPath, {super.key});

  final String assetPath;

  @override
  Widget build(BuildContext context) => Image.asset(
    assetPath,
    fit: BoxFit.contain,
    errorBuilder: (context, _, _) => ColoredBox(
      color: BinaaTokens.of(context).outline.withValues(alpha: 0.2),
    ),
  );
}

/// The ARB gender argument of the boy / girl choice: `female` or `other`.
String childGenderArg(WidgetRef ref) =>
    ref.watch(childGenderProvider) == ChildGender.girl ? 'female' : 'other';
