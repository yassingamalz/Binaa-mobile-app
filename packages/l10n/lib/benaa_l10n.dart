/// Benaa strings in Arabic (default, RTL) and English (LTR).
///
/// Edit `lib/arb/*.arb`, then run `flutter gen-l10n` in this package
/// (or `melos run l10n:generate`). The generated code is committed.
library;

import 'package:material_ui/material_ui.dart';

import 'src/generated/app_localizations.dart';

export 'src/generated/app_localizations.dart';

/// Default app locale: Arabic (RTL).
const Locale benaaDefaultLocale = Locale('ar');

/// Locales the Benaa apps support, default first.
const List<Locale> benaaSupportedLocales = AppLocalizations.supportedLocales;

/// Delegates for `MaterialApp.localizationsDelegates`: Benaa strings plus the
/// Material, Cupertino and widgets delegates from material_ui.
const List<LocalizationsDelegate<Object?>> benaaLocalizationsDelegates = [
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];
