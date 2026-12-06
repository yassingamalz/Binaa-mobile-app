import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'child/child_nav_rail.dart';
import 'child/child_shell.dart';
import 'common/locale_scope.dart';
import 'welcome/welcome_screen.dart';

/// First screen of the app (tests start directly on a child screen).
enum BenaaStartScreen { welcome, childHome, skillsWorld }

/// Root widget of the Benaa app.
///
/// Arabic (RTL) is the default locale; the language switch is on the
/// welcome screen and in the settings placeholder. The choice is kept in
/// memory only (no persistence yet).
///
/// Flow (BK-032, BK-033): Welcome → Get started → child home (demo data) ↔ skills
/// world via the navigation rail.
class BenaaApp extends StatefulWidget {
  const BenaaApp({
    super.key,
    this.initialLocale = benaaDefaultLocale,
    this.startScreen = BenaaStartScreen.welcome,
    this.themeMode = BenaaThemeMode.standard,
  });

  /// Locale used at start-up. Tests pass a locale here.
  final Locale initialLocale;

  /// Screen shown at start-up. Tests use it for the child screens.
  final BenaaStartScreen startScreen;

  /// Visual mode (standard, low stimulation, high contrast). The comfort
  /// settings (D33) set it once they exist; tests pass it directly.
  final BenaaThemeMode themeMode;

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
      theme: BenaaTheme.forMode(widget.themeMode),
      locale: _locale,
      supportedLocales: benaaSupportedLocales,
      localizationsDelegates: benaaLocalizationsDelegates,
      builder: (context, child) =>
          BenaaLocaleScope(onLocaleChanged: _setLocale, child: child!),
      home: switch (widget.startScreen) {
        BenaaStartScreen.welcome => const WelcomeScreen(),
        BenaaStartScreen.childHome => const ChildShell(),
        BenaaStartScreen.skillsWorld => const ChildShell(
          initial: ChildDestination.skills,
        ),
      },
    );
  }
}
