import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Rounded progress bar that fills from the start side (right in Arabic,
/// left in English). Colours from [BenaaTokens] (follows the comfort
/// modes).
class BenaaProgressBar extends StatelessWidget {
  const BenaaProgressBar({
    super.key,
    required this.value,
    required this.semanticsValue,
    this.height = BenaaSizes.progressBarHeight,
  });

  /// Progress between 0 and 1.
  final double value;

  /// Screen-reader text, e.g. "Stage progress 65 percent".
  final String semanticsValue;

  final double height;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final radius = BorderRadius.circular(height / 2);
    return Semantics(
      value: semanticsValue,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: tokens.progressTrack,
          borderRadius: radius,
        ),
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          key: const Key('progressFill'),
          widthFactor: value.clamp(0.0, 1.0),
          heightFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.progress,
              borderRadius: radius,
            ),
          ),
        ),
      ),
    );
  }
}
