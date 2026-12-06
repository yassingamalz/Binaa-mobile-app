import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Primary pill button with the brand gradient and an optional icon at the
/// end side (icons with `matchTextDirection` mirror in RTL).
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = BenaaSizes.buttonHeight,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(context).textTheme.titleMedium
        ?.copyWith(color: BenaaColors.white);
    return Semantics(
      button: true,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: BenaaGradients.primaryButton,
          borderRadius: BorderRadius.all(Radius.circular(BenaaRadius.xl)),
          boxShadow: BenaaShadows.button,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            customBorder: const StadiumBorder(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: height),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: BenaaSpacing.lg,
                  vertical: BenaaSpacing.xs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        style: textStyle,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (icon != null) ...[
                      const SizedBox(width: BenaaSpacing.sm),
                      Icon(icon, color: BenaaColors.white),
                    ],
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
