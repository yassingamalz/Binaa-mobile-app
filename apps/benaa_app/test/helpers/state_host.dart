import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Host app for the state widgets (theme of [mode], [locale]).
Widget stateHost({
  required Locale locale,
  required Widget child,
  BenaaThemeMode mode = BenaaThemeMode.standard,
}) {
  final theme = BenaaTheme.forMode(mode);
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: theme,
    locale: locale,
    supportedLocales: benaaSupportedLocales,
    localizationsDelegates: benaaLocalizationsDelegates,
    home: Builder(
      builder: (context) => Scaffold(
        backgroundColor: BenaaTokens.of(context).surface,
        body: SafeArea(child: child),
      ),
    ),
  );
}
