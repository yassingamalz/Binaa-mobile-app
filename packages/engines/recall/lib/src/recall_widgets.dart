import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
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
    final tokens = BenaaTokens.of(context);
    final palette = BenaaPlayPalette.of(tokens);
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
                  Text(
                    label,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: BenaaFonts.extraBold,
                      color: palette.promptText,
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
