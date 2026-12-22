import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Asset path of the provisional transparent Binaa Center logo (D36:
/// derived from `assets/brand/logo.jpg` with the black background removed;
/// replaced by the vector logo when AR-001 arrives).
const String binaaLogoAsset = 'assets/brand/logo_transparent.png';

/// Width / height of [binaaLogoAsset] (909 x 1191 px).
const double binaaLogoAspectRatio = 909 / 1191;

/// The Binaa Center logo on a transparent background (no box behind it).
class BinaaLogo extends StatelessWidget {
  const BinaaLogo({super.key, required this.height});

  /// Height of the logo; the width follows the logo's aspect ratio.
  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      binaaLogoAsset,
      key: const Key('binaaLogo'),
      height: height,
      width: height * binaaLogoAspectRatio,
      fit: BoxFit.contain,
      semanticLabel: AppLocalizations.of(context).logoSemanticLabel,
    );
  }
}
