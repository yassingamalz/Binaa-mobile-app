import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Benaa Center logo (assets/brand, the user's file).
const String dashLogoAsset = 'assets/brand/logo_transparent.png';

/// Logo with the dashboard title, at the top of the rail and the sign-in card.
class BenaaMark extends StatelessWidget {
  const BenaaMark({super.key, this.showTitle = true, this.size = 40});

  final bool showTitle;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final logo = Image.asset(
      dashLogoAsset,
      key: const Key('benaaLogo'),
      width: size,
      height: size,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
    if (!showTitle) return logo;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        logo,
        const SizedBox(width: BenaaSpacing.sm),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l.dashBrandName,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: tokens.primary,
                fontWeight: BenaaFonts.extraBold,
                height: 1.1,
              ),
            ),
            Text(
              l.dashBrandSubtitle,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: tokens.inkMuted),
            ),
          ],
        ),
      ],
    );
  }
}
