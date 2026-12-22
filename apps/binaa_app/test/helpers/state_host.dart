import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Host app for the state widgets (theme of [mode], [locale]).
Widget stateHost({
  required Locale locale,
  required Widget child,
  BinaaThemeMode mode = BinaaThemeMode.standard,
}) {
  final theme = BinaaTheme.forMode(mode);
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: theme,
    locale: locale,
    supportedLocales: binaaSupportedLocales,
    localizationsDelegates: binaaLocalizationsDelegates,
    home: Builder(
      builder: (context) => Scaffold(
        backgroundColor: BinaaTokens.of(context).surface,
        body: SafeArea(child: child),
      ),
    ),
  );
}
