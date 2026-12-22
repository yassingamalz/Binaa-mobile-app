/// Binaa strings in Arabic (default, RTL) and English (LTR).
///
/// Edit `lib/arb/*.arb`, then run `flutter gen-l10n` in this package
/// (or `melos run l10n:generate`). The generated code is committed.
library;

import 'package:material_ui/material_ui.dart';

import 'src/generated/app_localizations.dart';

export 'src/generated/app_localizations.dart';

/// Default app locale: Arabic (RTL).
const Locale binaaDefaultLocale = Locale('ar');

/// Locales the Binaa apps support, default first.
const List<Locale> binaaSupportedLocales = AppLocalizations.supportedLocales;

/// Delegates for `MaterialApp.localizationsDelegates`: Binaa strings plus the
/// Material, Cupertino and widgets delegates from material_ui.
const List<LocalizationsDelegate<Object?>> binaaLocalizationsDelegates = [
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];
