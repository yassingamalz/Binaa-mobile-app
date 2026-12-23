import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

/// A rounded action button of the recall play areas (≥ 64 dp, a switch
/// scan target, BK-094).
class RecallActionButton extends StatelessWidget {
  const RecallActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.height,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final enabled = onTap != null;
    final radius = BorderRadius.circular(height / 2);
    final button = Opacity(
      opacity: enabled ? 1 : palette.dimmedOpacity,
      child: Material(
        color: palette.promptFill,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: palette.outline ?? tokens.primary,
            width: palette.outline == null ? 2 : 3,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height, minWidth: height),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: height * 0.3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: tokens.primary, size: height * 0.42),
                  SizedBox(width: height * 0.15),
                  // Smaller in a narrow column, never cut off.
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: height * 0.34,
                          fontWeight: BinaaFonts.extraBold,
                          color: palette.promptText,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: ScanTarget(onActivate: onTap, borderRadius: radius, child: button),
    );
  }
}

/// Room for the [RecallActionButton] of a recall play area. Usually it
/// stands under the pictures; in a low area (a phone in landscape) it goes
/// beside them, in a column at the end edge, so nothing is cut off and
/// nothing scrolls (UX U16).
class RecallLayout {
  RecallLayout(this.area, double targetSize)
    : low = area.height < 4 * minButton && area.width > area.height * 2,
      gap = max(6, targetSize * 0.12),
      button = max(minButton, min(targetSize * 0.4, area.height * 0.16));

  /// Smallest height of the button (≥ 64 dp).
  static const double minButton = BinaaSizes.childTouchTarget;

  /// Height of the button: it grows with the screen (BK-149, C77).
  final double button;

  final Size area;
  final bool low;
  final double gap;

  /// Width of the column beside the pictures.
  double get side => low ? min(240, area.width * 0.27) : area.width;

  /// Room left for the pictures when [above] dp are used over them.
  Size pictures({double above = 0}) => low
      ? Size(max(0, area.width - side - gap), area.height)
      : Size(area.width, max(0, area.height - above - button - gap));

  /// [pictures] with [status] over them and [button] under them, or both
  /// beside them.
  Widget build({
    Widget? status,
    required Widget pictures,
    required Widget button,
  }) {
    final space = SizedBox(width: gap, height: gap);
    // The scale is only a last resort for areas smaller than any phone.
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: low
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  pictures,
                  space,
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: side),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (status != null) ...[status, space],
                        button,
                      ],
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (status != null) ...[status, space],
                  pictures,
                  space,
                  button,
                ],
              ),
      ),
    );
  }
}
