import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the "coming soon" message for placeholder destinations.
void showComingSoon(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l10n.comingSoon)));
}

/// Formats a number shown to the child.
///
/// Western digits for now. D16 (decided: numeral style chosen per child,
/// default by the center) plugs in here once child settings exist.
String formatChildNumber(int value) => '$value';
