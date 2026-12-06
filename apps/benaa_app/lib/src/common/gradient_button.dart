import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Primary pill button with the brand gradient (flat fill in
/// low-stimulation and high-contrast mode, from [BenaaTokens]) and an
/// optional icon at the end side.
///
/// [iconFollowsReference] keeps the icon pointing right in both languages,
/// as drawn in the Arabic references (D34); otherwise icons with
/// `matchTextDirection` mirror in RTL.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = BenaaSizes.buttonHeight,
    this.textStyle,
    this.iconSize,
    this.iconFollowsReference = true,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final double height;
  final TextStyle? textStyle;
  final double? iconSize;
  final bool iconFollowsReference;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final style = (textStyle ?? Theme.of(context).textTheme.titleMedium)
        ?.copyWith(color: tokens.onPrimary, fontWeight: BenaaFonts.bold);
    Widget? iconWidget;
    if (icon != null) {
      iconWidget = Icon(
        icon,
        color: tokens.onPrimary,
        size: iconSize ?? (style?.fontSize ?? 16) * 1.3,
      );
      if (iconFollowsReference) {
        iconWidget = Directionality(
          textDirection: TextDirection.ltr,
          child: iconWidget,
        );
      }
    }
    return Semantics(
      button: true,
      child: DecoratedBox(
        decoration: tokens.primaryButtonDecoration(radius: height / 2),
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
                        style: style,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (iconWidget != null) ...[
                      const SizedBox(width: BenaaSpacing.md),
                      iconWidget,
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
