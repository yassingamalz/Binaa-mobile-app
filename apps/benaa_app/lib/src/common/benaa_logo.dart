import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Asset path of the Benaa Center logo (copy of `assets/brand/logo.jpg`).
///
/// Raster logo with a black square background, clipped to a rounded square
/// until the vector logo arrives (AR-001).
const String benaaLogoAsset = 'assets/brand/logo.jpg';

class BenaaLogo extends StatelessWidget {
  const BenaaLogo({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.22),
      child: ColoredBox(
        color: BenaaColors.logoBackground,
        child: Image.asset(
          benaaLogoAsset,
          key: const Key('benaaLogo'),
          width: size,
          height: size,
          fit: BoxFit.contain,
          semanticLabel: AppLocalizations.of(context).logoSemanticLabel,
        ),
      ),
    );
  }
}
