import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/config/app_config.dart';
import 'app/errors/crash_reporter.dart';
import 'app/logging/benaa_logger.dart';
import 'app/providers.dart';
import 'app/routing/app_router.dart';
import 'common/full_screen.dart';
import 'common/voice_prompts.dart';
import 'demo/demo_child_profile.dart';

/// First screen of the app: the splash (A01, BK-102) in the real app;
/// tests may start directly on the welcome or a child screen.
enum BenaaStartScreen {
  splash,
  welcome,
  picker,
  rotatePhone,
  childHome,
  skillsWorld,
}

/// Root widget of the Benaa app.
///
/// Creates the [ProviderScope] (DI root, BK-037) from its parameters and
/// shows [BenaaRouterApp]. Arabic (RTL) is the default locale; the
/// language switch is on the welcome screen and in the adult-gate
/// placeholder. Locale and comfort settings are kept in memory only.
///
/// Flow (BK-032, BK-033, BK-102, BK-103): Splash (A01) → Welcome (A02) →
/// Get started → picker (A04) → Skill Building → child home (C01, demo
/// data) ↔ skills world (C02) via the navigation rail.
class BenaaApp extends StatelessWidget {
  const BenaaApp({
    super.key,
    this.config,
    this.logger,
    this.crashReporter,
    this.voicePrompts,
    this.initialLocale = benaaDefaultLocale,
    this.startScreen = BenaaStartScreen.splash,
    this.themeMode = BenaaThemeMode.standard,
    this.child,
  });

  /// Build configuration; dev configuration when null (tests).
  final AppConfig? config;

  /// Spoken guidance (BK-109); silent when null (tests).
  final VoicePrompts? voicePrompts;

  /// PII-free logger; silent when null (tests).
  final BenaaLogger? logger;

  /// Crash reporter; no-op when null **[Assumption – pending D31]**.
  final CrashReporter? crashReporter;

  /// Locale used at start-up. Tests pass a locale here.
  final Locale initialLocale;

  /// Screen shown at start-up. Tests use it for the child screens.
  final BenaaStartScreen startScreen;

  /// Visual mode (standard, low stimulation, high contrast) at start-up.
  /// The comfort settings (D33) change it once they exist.
  final BenaaThemeMode themeMode;

  /// Demo child (tests use a marker profile).
  final DemoChildProfile? child;

  @override
  Widget build(BuildContext context) {
    final profile = child ?? demoChildProfile;
    final location = switch (startScreen) {
      BenaaStartScreen.splash => AppRoute.splash.location(),
      BenaaStartScreen.welcome => AppRoute.welcome.location(),
      BenaaStartScreen.picker => AppRoute.picker.location(),
      BenaaStartScreen.rotatePhone => AppRoute.rotatePhone.location(),
      BenaaStartScreen.childHome => AppRoute.childHome.location(
        childRef: profile.childRef,
      ),
      BenaaStartScreen.skillsWorld => AppRoute.skillsWorld.location(
        childRef: profile.childRef,
      ),
    };
    return ProviderScope(
      // A new configuration (tests pump several apps) gets a fresh scope
      // and router.
      key: ValueKey((
        config,
        logger,
        crashReporter,
        voicePrompts,
        initialLocale,
        startScreen,
        themeMode,
        profile,
      )),
      overrides: [
        if (config != null) appConfigProvider.overrideWithValue(config!),
        if (logger != null) loggerProvider.overrideWithValue(logger!),
        if (crashReporter != null)
          crashReporterProvider.overrideWithValue(crashReporter!),
        if (voicePrompts != null)
          voicePromptsProvider.overrideWithValue(voicePrompts!),
        initialLocaleProvider.overrideWithValue(initialLocale),
        initialComfortSettingsProvider.overrideWithValue(
          ComfortSettings.forMode(themeMode),
        ),
        currentChildProvider.overrideWithValue(profile),
        initialLocationProvider.overrideWithValue(location),
      ],
      child: const BenaaRouterApp(),
    );
  }
}

/// Largest text scale the app applies, whatever the system font size
/// (D58, user 2026-12-08: "devi mantenere le dimensioni dell'applicativo a
/// seconda anche del cambiamento di schermo, cambiamento di fonte"). The
/// screens are drawn from references at a fixed proportion; a larger
/// system font enlarges the text by at most 15 % and the layout stays the
/// same. Smaller system fonts are followed as they are.
const double benaaMaxTextScale = 1.15;

/// The [MaterialApp] with the router, locale and theme from the providers.
class BenaaRouterApp extends ConsumerWidget {
  const BenaaRouterApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: ref.watch(themeProvider),
      locale: ref.watch(localeProvider),
      supportedLocales: benaaSupportedLocales,
      localizationsDelegates: benaaLocalizationsDelegates,
      routerConfig: ref.watch(routerProvider),
      // System bars hidden on every screen (BK-106, D59); the system font
      // size changes the text only a little and never the layout (D58).
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: benaaMaxTextScale,
        child: BenaaFullScreen(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}
