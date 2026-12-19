/// App-level Riverpod providers: the DI root of the app (BK-037,
/// docs/12-architecture.md §6.2 and §6.4). Tests and goldens override them
/// (fixed locale, visual mode, fake logger, demo child).
library;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../demo/demo_child_profile.dart';
import '../features/auth/session.dart';
import 'config/app_config.dart';
import 'errors/crash_reporter.dart';
import 'logging/benaa_logger.dart';

/// Build configuration (flavor, application ID, feature flags). The
/// composition root overrides it with `AppConfig.fromEnvironment()`.
final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.dev());

/// The PII-free logger.
final loggerProvider = Provider<BenaaLogger>((ref) => BenaaLogger.silent());

/// Crash reporting **[Assumption – pending D31]**: no-op.
final crashReporterProvider = Provider<CrashReporter>(
  (ref) => const NoopCrashReporter(),
);

/// Locale at start-up (Arabic by default). Overridden by tests; later read
/// from the saved settings (A06).
final initialLocaleProvider = Provider<Locale>((ref) => benaaDefaultLocale);

/// Current app locale. Kept in memory only (no persistence yet).
final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

class LocaleController extends Notifier<Locale> {
  @override
  Locale build() => ref.read(initialLocaleProvider);

  void setLocale(Locale locale) {
    if (locale == state) return;
    state = locale;
    ref.read(loggerProvider).info('settings', 'locale_changed', {
      'locale': locale.languageCode,
    });
  }
}

/// The two independent comfort settings (D33): low stimulation and high
/// contrast.
@immutable
class ComfortSettings {
  const ComfortSettings({
    this.lowStimulation = false,
    this.highContrast = false,
  });

  /// Settings that give exactly [mode].
  factory ComfortSettings.forMode(BenaaThemeMode mode) => ComfortSettings(
    lowStimulation: mode == BenaaThemeMode.lowStimulation,
    highContrast: mode == BenaaThemeMode.highContrast,
  );

  final bool lowStimulation;
  final bool highContrast;

  /// Design tokens of these settings (high contrast decides colours, low
  /// stimulation decides decoration and motion).
  BenaaTokens get tokens => BenaaTokens.resolve(
    lowStimulation: lowStimulation,
    highContrast: highContrast,
  );

  ComfortSettings copyWith({bool? lowStimulation, bool? highContrast}) =>
      ComfortSettings(
        lowStimulation: lowStimulation ?? this.lowStimulation,
        highContrast: highContrast ?? this.highContrast,
      );

  @override
  bool operator ==(Object other) =>
      other is ComfortSettings &&
      other.lowStimulation == lowStimulation &&
      other.highContrast == highContrast;

  @override
  int get hashCode => Object.hash(lowStimulation, highContrast);
}

/// Comfort settings at start-up. Overridden by tests.
final initialComfortSettingsProvider = Provider<ComfortSettings>(
  (ref) => const ComfortSettings(),
);

/// Current comfort settings (visual mode).
final comfortSettingsProvider =
    NotifierProvider<ComfortSettingsController, ComfortSettings>(
      ComfortSettingsController.new,
    );

class ComfortSettingsController extends Notifier<ComfortSettings> {
  @override
  ComfortSettings build() => ref.read(initialComfortSettingsProvider);

  void update(ComfortSettings settings) {
    if (settings == state) return;
    state = settings;
    ref.read(loggerProvider).info('settings', 'comfort_changed', {
      'themeMode': settings.tokens.mode,
    });
  }
}

/// Theme of the current comfort settings.
final themeProvider = Provider<ThemeData>(
  (ref) => BenaaTheme.fromTokens(ref.watch(comfortSettingsProvider).tokens),
);

/// The FICTIONAL demo child of the demo build (no accounts). Tests
/// override it with a marker profile.
final demoChildProvider = Provider<DemoChildProfile>((ref) => demoChildProfile);

/// The child shown in child mode: the child chosen by the signed-in adult
/// (A04 or S01, D22), otherwise the demo child.
final currentChildProvider = Provider<DemoChildProfile>((ref) {
  final active = ref.watch(sessionProvider.select((s) => s.activeChild));
  return active == null
      ? ref.watch(demoChildProvider)
      : childProfileFor(active);
});

/// Adult preferences of A06 that are not comfort modes (BK-044): sound of
/// the spoken guidance and animations. Kept in memory for now
/// **[Assumption – pending BK-066]** (per-child settings that sync).
@immutable
class AppPreferences {
  const AppPreferences({this.soundOn = true, this.animationsOn = true});

  final bool soundOn;
  final bool animationsOn;

  AppPreferences copyWith({bool? soundOn, bool? animationsOn}) =>
      AppPreferences(
        soundOn: soundOn ?? this.soundOn,
        animationsOn: animationsOn ?? this.animationsOn,
      );
}

final appPreferencesProvider =
    NotifierProvider<AppPreferencesController, AppPreferences>(
      AppPreferencesController.new,
    );

class AppPreferencesController extends Notifier<AppPreferences> {
  @override
  AppPreferences build() => const AppPreferences();

  void update(AppPreferences preferences) => state = preferences;
}
