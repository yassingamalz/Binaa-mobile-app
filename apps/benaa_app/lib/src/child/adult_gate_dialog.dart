import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/language_switch.dart';

/// Placeholder for the adult gate in front of the settings (D11: parental
/// gate + specialist PIN). The real gate comes with auth in Phase 2; until
/// then the dialog only explains it and keeps the language switch reachable.
Future<void> showAdultGatePlaceholder(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      final l10n = AppLocalizations.of(context);
      return AlertDialog(
        key: const Key('adultGateDialog'),
        icon: Icon(Icons.lock_rounded, color: BenaaTokens.of(context).primary),
        title: Text(l10n.adultGateTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.adultGateBody, textAlign: TextAlign.center),
              const SizedBox(height: BenaaSpacing.md),
              const LanguageSwitch(),
            ],
          ),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(
                BenaaSizes.minTouchTarget,
                BenaaSizes.minTouchTarget,
              ),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.closeAction),
          ),
        ],
      );
    },
  );
}
