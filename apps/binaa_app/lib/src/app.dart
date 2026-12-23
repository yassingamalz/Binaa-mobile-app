import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/config/app_config.dart';
import 'app/errors/crash_reporter.dart';
import 'app/logging/binaa_logger.dart';
import 'app/providers.dart';
import 'app/routing/app_router.dart';
import 'choice/child_gender.dart';
import 'common/full_screen.dart';
import 'common/game_sounds.dart';
import 'common/voice_prompts.dart';
import 'data/sync.dart';
import 'demo/demo_child_profile.dart';
import 'features/auth/session.dart';
import 'features/child/child_data.dart' show effectiveSoundOnProvider;
import 'features/child/game_sound_setting.dart';
import 'features/common/adult_text_scale.dart';
import 'features/parent/parent_device_store.dart';
import 'features/parent/parent_reminder.dart';

/// First screen of the app: the splash (A01, BK-102) in the real app;
/// tests may start directly on the welcome or a child screen.
enum BinaaStartScreen {
  splash,
  welcome,
  picker,
  childChoice,
  rotatePhone,
  childHome,
  skillsWorld,
}

/// Root widget of the Binaa app.
///
/// Creates the [ProviderScope] (DI root, BK-037) from its parameters and
/// shows [BinaaRouterApp]. Arabic (RTL) is the default locale; the
/// language switch is on the welcome screen and in the adult-gate
/// placeholder. Locale and comfort settings are kept in memory only.
///
/// Flow (BK-032, BK-033, BK-102, BK-103): Splash (A01) → Welcome (A02) →
/// Get started → picker (A04) → Skill Building → boy or girl (A-GENDER,
/// BK-110) → turn the phone (A-ROTATE, phones in portrait) → child home
/// (C01, demo data) ↔ skills world (C02) via the navigation rail.
class BinaaApp extends StatelessWidget {
  const BinaaApp({
    super.key,
    this.config,
    this.logger,
    this.crashReporter,
    this.voicePrompts,
    this.gameSounds,
    this.childGenderStore,
    this.parentDeviceStore,
    this.reminderScheduler,
    this.initialLocale = binaaDefaultLocale,
    this.startScreen = BinaaStartScreen.splash,
    this.themeMode = BinaaThemeMode.standard,
    this.child,
  });

  /// Build configuration; dev configuration when null (tests).
  final AppConfig? config;

  /// Spoken guidance (BK-109); silent when null (tests).
  final VoicePrompts? voicePrompts;

  /// Soft game sounds (BK-132); silent when null (tests).
  final GameSounds? gameSounds;

  /// Where the boy / girl choice is kept (BK-110); in memory when null
  /// (tests).
  final ChildGenderStore? childGenderStore;

  /// Where favourite ideas and the reminder are kept (BK-135, BK-136); in
  /// memory when null (tests).
  final ParentDeviceStore? parentDeviceStore;

  /// Shows the parent's reminder (BK-136); none when null (tests).
  final ReminderScheduler? reminderScheduler;

  /// PII-free logger; silent when null (tests).
  final BinaaLogger? logger;

  /// Crash reporter; no-op when null **[Assumption – pending D31]**.
  final CrashReporter? crashReporter;

  /// Locale used at start-up. Tests pass a locale here.
  final Locale initialLocale;

  /// Screen shown at start-up. Tests use it for the child screens.
  final BinaaStartScreen startScreen;

  /// Visual mode (standard, low stimulation, high contrast) at start-up.
  /// The comfort settings (D33) change it once they exist.
  final BinaaThemeMode themeMode;

  /// Demo child (tests use a marker profile).
  final DemoChildProfile? child;

  @override
  Widget build(BuildContext context) {
    final profile = child ?? demoChildProfile;
    final location = switch (startScreen) {
      BinaaStartScreen.splash => AppRoute.splash.location(),
      BinaaStartScreen.welcome => AppRoute.welcome.location(),
      BinaaStartScreen.picker => AppRoute.picker.location(),
      BinaaStartScreen.childChoice => AppRoute.childChoice.location(),
      BinaaStartScreen.rotatePhone => AppRoute.rotatePhone.location(),
      BinaaStartScreen.childHome => AppRoute.childHome.location(
        childRef: profile.childRef,
      ),
      BinaaStartScreen.skillsWorld => AppRoute.skillsWorld.location(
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
        gameSounds,
        childGenderStore,
        parentDeviceStore,
        reminderScheduler,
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
          // Sound switch of A06 (BK-044) silences the spoken guidance.
          voicePromptsProvider.overrideWith(
            (ref) => SwitchableVoicePrompts(
              voicePrompts!,
              // BK-066: the child's own sound setting also applies.
              isOn: () => ref.read(effectiveSoundOnProvider),
            ),
          ),
        if (gameSounds != null)
          gameSoundsProvider.overrideWith(
            (ref) => SwitchableGameSounds(
              gameSounds!,
              isOn: () => ref.read(gameSoundsOnProvider),
              volume: () => ref.read(gameSoundsVolumeProvider),
            ),
          ),
        if (childGenderStore != null)
          childGenderStoreProvider.overrideWithValue(childGenderStore!),
        if (parentDeviceStore != null)
          parentDeviceStoreProvider.overrideWithValue(parentDeviceStore!),
        if (reminderScheduler != null)
          reminderSchedulerProvider.overrideWithValue(reminderScheduler!),
        // Result sync (BK-050) uses the session of the sign-in (BK-040).
        authSessionTokensOverride,
        initialLocaleProvider.overrideWithValue(initialLocale),
        initialComfortSettingsProvider.overrideWithValue(
          ComfortSettings.forMode(themeMode),
        ),
        demoChildProvider.overrideWithValue(profile),
        initialLocationProvider.overrideWithValue(location),
      ],
      child: const BinaaRouterApp(),
    );
  }
}

/// Largest text scale the app applies, whatever the system font size
/// (D58, user 2026-12-08: "devi mantenere le dimensioni dell'applicativo a
/// seconda anche del cambiamento di schermo, cambiamento di fonte"). The
/// screens are drawn from references at a fixed proportion; a larger
/// system font enlarges the text by at most 15 % and the layout stays the
/// same. Smaller system fonts are followed as they are. Adult pages follow
/// the phone further (UX U13, features/common/adult_text_scale.dart).
const double binaaMaxTextScale = 1.15;

/// The [MaterialApp] with the router, locale and theme from the providers.
class BinaaRouterApp extends ConsumerWidget {
  const BinaaRouterApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: ref.watch(themeProvider),
      locale: ref.watch(localeProvider),
      supportedLocales: binaaSupportedLocales,
      localizationsDelegates: binaaLocalizationsDelegates,
      routerConfig: ref.watch(routerProvider),
      // System bars hidden on every screen (BK-106, D59); the system font
      // size changes the text only a little and never the layout (D58).
      // Animations off in A06 (BK-044) stop the moving decoration the same
      // way the system's "remove animations" does.
      builder: (context, child) {
        final animationsOn = ref.watch(
          appPreferencesProvider.select((p) => p.animationsOn),
        );
        final framed = PhoneTextScale(
          scaler: MediaQuery.textScalerOf(context),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: binaaMaxTextScale,
            // Result sync (BK-050): starts only when a backend is configured.
            child: SyncHost(
              child: BinaaFullScreen(child: child ?? const SizedBox.shrink()),
            ),
          ),
        );
        if (animationsOn) return framed;
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: framed,
        );
      },
    );
  }
}
