import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Primary pill button with the brand gradient (flat fill in
/// low-stimulation and high-contrast mode, from [BenaaTokens]) and an
/// optional icon at the end side. Its outlined counterpart is
/// `SecondaryButton` (secondary_button.dart); both share [PillButtonLabel],
/// so height, font, weight and centring are the same (rule R7,
/// docs/21-screen-guidelines.md).
///
/// D46: the icon points towards the end side – left in Arabic. Icons with
/// `matchTextDirection` (chevrons, arrows) mirror by themselves; other
/// directional glyphs (play) are flipped in RTL unless [mirrorIconInRtl]
/// is false.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = BenaaSizes.buttonHeight,
    this.textStyle,
    this.iconSize,
    this.mirrorIconInRtl = true,
    this.horizontalPadding = BenaaSpacing.lg,
    this.gradient,
    this.centerLabel = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final double height;
  final TextStyle? textStyle;
  final double? iconSize;
  final bool mirrorIconInRtl;

  /// Space between the pill's ends and its label.
  final double horizontalPadding;

  /// Replaces the gradient of the tokens (screen palettes); ignored where
  /// the tokens use a flat fill (low-stimulation and high-contrast mode).
  final Gradient? gradient;

  /// See [PillButtonLabel.centerLabel].
  final bool centerLabel;

  BoxDecoration _decoration(BenaaTokens tokens) {
    final base = tokens.primaryButtonDecoration(radius: height / 2);
    final custom = gradient;
    if (custom == null || tokens.primaryButtonGradient == null) return base;
    return base.copyWith(gradient: custom);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    return Semantics(
      button: true,
      child: DecoratedBox(
        decoration: _decoration(tokens),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            customBorder: const StadiumBorder(),
            child: PillButtonLabel(
              label: label,
              icon: icon,
              color: tokens.onPrimary,
              height: height,
              textStyle: textStyle,
              iconSize: iconSize,
              mirrorIconInRtl: mirrorIconInRtl,
              horizontalPadding: horizontalPadding,
              centerLabel: centerLabel,
            ),
          ),
        ),
      ),
    );
  }
}

/// Content of the app's pill buttons ([GradientButton] and
/// `SecondaryButton`): the bold label and an optional icon on its end
/// side, at least [height] tall.
class PillButtonLabel extends StatelessWidget {
  const PillButtonLabel({
    super.key,
    required this.label,
    required this.color,
    required this.height,
    required this.horizontalPadding,
    this.icon,
    this.textStyle,
    this.iconSize,
    this.mirrorIconInRtl = true,
    this.centerLabel = false,
  });

  final String label;
  final Color color;
  final double height;
  final double horizontalPadding;
  final IconData? icon;
  final TextStyle? textStyle;
  final double? iconSize;
  final bool mirrorIconInRtl;

  /// True: the label itself sits exactly in the middle of the pill (R7)
  /// and the icon beside it, balanced by an empty slot of the same width
  /// on the other side. False: label and icon are centred as one group.
  final bool centerLabel;

  /// Space between the label and the icon.
  static const double iconGap = BenaaSpacing.sm + 4;

  @override
  Widget build(BuildContext context) {
    final style = (textStyle ?? Theme.of(context).textTheme.titleMedium)
        ?.copyWith(color: color, fontWeight: BenaaFonts.extraBold);
    final glyph = iconSize ?? (style?.fontSize ?? 16) * 1.3;
    Widget? iconWidget;
    if (icon case final data?) {
      iconWidget = Icon(data, color: color, size: glyph);
      final rtl = Directionality.of(context) == TextDirection.rtl;
      if (rtl && mirrorIconInRtl && !data.matchTextDirection) {
        iconWidget = Transform.flip(flipX: true, child: iconWidget);
      }
    }
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: BenaaSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (iconWidget != null && centerLabel)
              SizedBox(width: glyph + iconGap),
            Flexible(
              child: Text(label, style: style, textAlign: TextAlign.center),
            ),
            if (iconWidget != null) ...[
              const SizedBox(width: iconGap),
              iconWidget,
            ],
          ],
        ),
      ),
    );
  }
}
