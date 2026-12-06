import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'home/home_screen.dart';

/// Root widget of the Benaa app.
///
/// Arabic (RTL) is the default locale; the user can switch to English on the
/// home screen. The choice is kept in memory only (no persistence yet).
class BenaaApp extends StatefulWidget {
  const BenaaApp({super.key, this.initialLocale = benaaDefaultLocale});

  /// Locale used at start-up. Tests pass a locale here.
  final Locale initialLocale;

  @override
  State<BenaaApp> createState() => _BenaaAppState();
}

class _BenaaAppState extends State<BenaaApp> {
  late Locale _locale = widget.initialLocale;

  void _setLocale(Locale locale) {
    if (locale == _locale) return;
    setState(() => _locale = locale);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: BenaaTheme.light(),
      locale: _locale,
      supportedLocales: benaaSupportedLocales,
      localizationsDelegates: benaaLocalizationsDelegates,
      home: HomeScreen(onLocaleChanged: _setLocale),
    );
  }
}
