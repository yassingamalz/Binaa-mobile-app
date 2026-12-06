import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Rounded progress bar that fills from the start side (right in Arabic,
/// left in English).
class BenaaProgressBar extends StatelessWidget {
  const BenaaProgressBar({
    super.key,
    required this.value,
    required this.semanticsValue,
  });

  /// Progress between 0 and 1.
  final double value;

  /// Screen-reader text, e.g. "Stage progress 65 percent".
  final String semanticsValue;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(BenaaRadius.sm);
    return Semantics(
      value: semanticsValue,
      child: Container(
        height: BenaaSizes.progressBarHeight,
        decoration: BoxDecoration(
          color: BenaaColors.progressTrack,
          borderRadius: radius,
        ),
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          key: const Key('progressFill'),
          widthFactor: value.clamp(0.0, 1.0),
          heightFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: BenaaColors.progress,
              borderRadius: radius,
            ),
          ),
        ),
      ),
    );
  }
}
