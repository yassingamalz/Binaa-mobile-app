import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Asset path of the provisional transparent Benaa Center logo (D36:
/// derived from `assets/brand/logo.jpg` with the black background removed;
/// replaced by the vector logo when AR-001 arrives).
const String benaaLogoAsset = 'assets/brand/logo_transparent.png';

/// Width / height of [benaaLogoAsset] (909 x 1191 px).
const double benaaLogoAspectRatio = 909 / 1191;

/// The Benaa Center logo on a transparent background (no box behind it).
class BenaaLogo extends StatelessWidget {
  const BenaaLogo({super.key, required this.height});

  /// Height of the logo; the width follows the logo's aspect ratio.
  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      benaaLogoAsset,
      key: const Key('benaaLogo'),
      height: height,
      width: height * benaaLogoAspectRatio,
      fit: BoxFit.contain,
      semanticLabel: AppLocalizations.of(context).logoSemanticLabel,
    );
  }
}
