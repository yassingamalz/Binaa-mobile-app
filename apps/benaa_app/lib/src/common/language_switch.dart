import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'locale_scope.dart';

/// Arabic / English switch. Each language name is shown in its own language.
class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = Localizations.localeOf(context).languageCode;
    final onChanged = BenaaLocaleScope.of(context).onLocaleChanged;
    return Semantics(
      label: l10n.languageLabel,
      container: true,
      child: SegmentedButton<String>(
        key: const Key('languageSwitch'),
        showSelectedIcon: false,
        segments: [
          ButtonSegment(
            value: 'ar',
            label: Text(l10n.languageArabic, key: const Key('languageAr')),
          ),
          ButtonSegment(
            value: 'en',
            label: Text(l10n.languageEnglish, key: const Key('languageEn')),
          ),
        ],
        selected: {current},
        onSelectionChanged: (selection) => onChanged(Locale(selection.first)),
      ),
    );
  }
}
