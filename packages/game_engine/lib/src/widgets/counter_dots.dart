import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// A row or column of circles inside a play area: empty ones for what is
/// left, filled ones for what is [done] (differences found, story pages).
/// For children who do not read numbers; a row starts at the start edge
/// (right in Arabic).
class CounterDots extends StatelessWidget {
  const CounterDots({
    super.key,
    required this.total,
    required this.done,
    required this.dotSize,
    required this.semanticLabel,
    this.axis = Axis.horizontal,
    this.ticks = false,
  });

  final int total;
  final int done;
  final double dotSize;

  /// E.g. "Page 1 of 4".
  final String semanticLabel;
  final Axis axis;

  /// A tick in the filled circles ("found"), so the state does not rest on
  /// the colour alone.
  final bool ticks;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final gap = dotSize * 0.4;
    Widget dot(int i) {
      final filled = i < done;
      final color = ticks ? palette.correctBadge : tokens.primary;
      return AnimatedContainer(
        key: Key('counterDot_${i}_${filled ? 'done' : 'todo'}'),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : BinaaMotion.short,
        width: dotSize,
        height: dotSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? color : palette.cardFill,
          border: Border.all(
            color: filled ? color : tokens.primary,
            width: math.max(2, dotSize * 0.09),
          ),
        ),
        child: filled && ticks
            ? Icon(
                Icons.check_rounded,
                size: dotSize * 0.68,
                color: palette.correctBadgeIcon,
              )
            : null,
      );
    }

    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Flex(
        direction: axis,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) SizedBox(width: gap, height: gap),
            dot(i),
          ],
        ],
      ),
    );
  }
}
