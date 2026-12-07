import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

import 'gradient_button.dart';

/// Secondary pill button of the app: white surface with a soft purple
/// outline (black outline in high-contrast mode), purple bold label and an
/// optional icon on the end side. The outlined counterpart of
/// [GradientButton]: same [PillButtonLabel], so the same height, font,
/// weight and centring on every screen (rule R7,
/// docs/21-screen-guidelines.md). Used by the welcome screen A02 and the
/// coming-soon page.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = BenaaSizes.buttonHeight,
    this.textStyle,
    this.iconSize,
    this.mirrorIconInRtl = true,
    this.horizontalPadding = BenaaSpacing.lg,
    this.centerLabel = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final double height;
  final TextStyle? textStyle;
  final double? iconSize;
  final bool mirrorIconInRtl;
  final double horizontalPadding;

  /// See [PillButtonLabel.centerLabel].
  final bool centerLabel;

  /// Outline of the pill in [tokens].
  static BorderSide outlineOf(BenaaTokens tokens) =>
      tokens.mode == BenaaThemeMode.highContrast
      ? BorderSide(color: tokens.outline, width: tokens.outlineWidth)
      : BorderSide(color: tokens.primary.withValues(alpha: 0.35), width: 2);

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final highContrast = tokens.mode == BenaaThemeMode.highContrast;
    return Semantics(
      button: true,
      child: Material(
        color: tokens.surfaceCard,
        shape: StadiumBorder(side: outlineOf(tokens)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: PillButtonLabel(
            label: label,
            icon: icon,
            color: highContrast ? tokens.ink : tokens.primary,
            height: height,
            textStyle: textStyle,
            iconSize: iconSize,
            mirrorIconInRtl: mirrorIconInRtl,
            horizontalPadding: horizontalPadding,
            centerLabel: centerLabel,
          ),
        ),
      ),
    );
  }
}
