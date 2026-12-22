/// Build configuration of the Binaa app: flavor, application ID, backend
/// endpoint and module feature flags (BK-037, docs/12-architecture.md §7).
///
/// Values come from `--dart-define` / `--dart-define-from-file`
/// (`config/<flavor>.json`). Only NON-SECRET values are allowed there: the
/// Supabase URL and the public anon key are safe to ship because RLS
/// protects every table (§7.2). Service-role keys, passwords and signing
/// material never enter the app or the repository.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;

/// Build flavor (docs/12-architecture.md §7.1).
enum BinaaFlavor {
  /// Developer builds: local or dev backend, fictional seed data only.
  dev,

  /// User acceptance: separate backend project, fictional data only.
  staging,

  /// Pilot / store builds.
  prod;

  /// Parses a `BINAA_FLAVOR` value; unknown or empty values give [dev], so
  /// a build without defines can never talk to production by accident.
  static BinaaFlavor parse(String value) => switch (value.trim()) {
    'prod' => prod,
    'staging' => staging,
    _ => dev,
  };
}

/// A module of the app that can be switched off per build, so unfinished
/// modules never ship (docs/12-architecture.md §5.3).
enum BinaaModule {
  /// Child mode, تنمية المهارات / Skill Building (C01–C09).
  skillBuilding,

  /// Parent area (P01–P05).
  parentArea,

  /// Specialist tablet tools (S01–S02).
  specialistTools,

  /// Settings (A06).
  settings,

  /// Future communication module (BK-030).
  communication,
}

/// One feature flag per [BinaaModule].
@immutable
class FeatureFlags {
  const FeatureFlags(this._enabled);

  /// Defaults per flavor: every module that has screens is on everywhere
  /// (the full application, user 2026-12-22); [BinaaModule.communication] is
  /// not built yet and off. Today only [BinaaModule.skillBuilding] is read by
  /// the router: the adult areas depend on the account's roles, not on a flag.
  factory FeatureFlags.defaultsFor(BinaaFlavor flavor) => const FeatureFlags({
    BinaaModule.skillBuilding,
    BinaaModule.parentArea,
    BinaaModule.specialistTools,
    BinaaModule.settings,
  });

  /// Flavor defaults overridden per module by a define such as
  /// `--dart-define=BINAA_FEATURE_PARENTAREA=false` (module name in
  /// capitals, value `true` or `false`).
  factory FeatureFlags.fromEnvironment(BinaaFlavor flavor) {
    final enabled = {...FeatureFlags.defaultsFor(flavor)._enabled};
    void apply(BinaaModule module, String value) {
      if (value == 'true') enabled.add(module);
      if (value == 'false') enabled.remove(module);
    }

    // String.fromEnvironment needs constant names, hence one line each.
    apply(
      BinaaModule.skillBuilding,
      const String.fromEnvironment('BINAA_FEATURE_SKILLBUILDING'),
    );
    apply(
      BinaaModule.parentArea,
      const String.fromEnvironment('BINAA_FEATURE_PARENTAREA'),
    );
    apply(
      BinaaModule.specialistTools,
      const String.fromEnvironment('BINAA_FEATURE_SPECIALISTTOOLS'),
    );
    apply(
      BinaaModule.settings,
      const String.fromEnvironment('BINAA_FEATURE_SETTINGS'),
    );
    apply(
      BinaaModule.communication,
      const String.fromEnvironment('BINAA_FEATURE_COMMUNICATION'),
    );
    return FeatureFlags(enabled);
  }

  final Set<BinaaModule> _enabled;

  bool isEnabled(BinaaModule module) => _enabled.contains(module);

  FeatureFlags copyWith(Map<BinaaModule, bool> changes) {
    final enabled = {..._enabled};
    for (final MapEntry(key: module, value: on) in changes.entries) {
      on ? enabled.add(module) : enabled.remove(module);
    }
    return FeatureFlags(enabled);
  }

  @override
  String toString() =>
      'FeatureFlags(${_enabled.map((m) => m.name).join(', ')})';
}

/// How adults identify themselves in this build (BK-040, D22).
enum BinaaAuthMode {
  /// No accounts: welcome → picker → Skill Building with the fictional
  /// demo child, as before sign-in existed (dev builds without a backend,
  /// tests and goldens).
  demo,

  /// Sign-in with the in-memory FICTIONAL accounts of
  /// `FakeAuthRepository` (no network): tries the whole identity flow
  /// (A03 – A07, S01) on a device without a backend. Dev only.
  fake,

  /// Sign-in against the Supabase project of the flavor
  /// ([AppConfig.backendUrl]) **[Assumption – pending D7]** for hosting.
  supabase;

  /// Whether adults must sign in (every mode but [demo]).
  bool get requiresSignIn => this != demo;
}

/// Configuration of one build.
@immutable
class AppConfig {
  const AppConfig({
    required this.flavor,
    required this.features,
    this.backendUrl = '',
    this.backendAnonKey = '',
    this.authMode = BinaaAuthMode.demo,
  });

  /// Configuration from the compile-time defines.
  factory AppConfig.fromEnvironment() {
    final flavor = flavorFor(
      define: const String.fromEnvironment('BINAA_FLAVOR'),
      native: appFlavor ?? '',
    );
    const backendUrl = String.fromEnvironment('BINAA_BACKEND_URL');
    return AppConfig(
      flavor: flavor,
      features: FeatureFlags.fromEnvironment(flavor),
      backendUrl: backendUrl,
      backendAnonKey: const String.fromEnvironment('BINAA_BACKEND_ANON_KEY'),
      authMode: authModeFor(
        flavor: flavor,
        backendUrl: backendUrl,
        requested: const String.fromEnvironment('BINAA_AUTH'),
      ),
    );
  }

  /// Flavor of a build: the `BINAA_FLAVOR` define, or else the native
  /// flavor (`--flavor`), or else [BinaaFlavor.dev]. The two may not
  /// contradict each other: a test build must never carry the ID of the
  /// real app (BK-081). Android already stops such a build
  /// (android/app/build.gradle.kts); on iOS the app stops at start.
  static BinaaFlavor flavorFor({
    required String define,
    required String native,
  }) {
    final flavor = BinaaFlavor.parse(define.trim().isEmpty ? native : define);
    if (native.isNotEmpty && BinaaFlavor.parse(native) != flavor) {
      throw StateError(
        'Built with --flavor $native but BINAA_FLAVOR is ${flavor.name}',
      );
    }
    return flavor;
  }

  /// Auth mode of a build: Supabase when a backend URL is configured;
  /// otherwise the fictional accounts when `BINAA_AUTH=fake` in a dev
  /// build; otherwise the demo flow without accounts.
  static BinaaAuthMode authModeFor({
    required BinaaFlavor flavor,
    required String backendUrl,
    String requested = '',
  }) {
    if (backendUrl.isNotEmpty) return BinaaAuthMode.supabase;
    if (requested.trim() == 'fake' && flavor == BinaaFlavor.dev) {
      return BinaaAuthMode.fake;
    }
    return BinaaAuthMode.demo;
  }

  /// Dev configuration without a backend (tests, goldens, `flutter run`
  /// without defines).
  factory AppConfig.dev() => AppConfig(
    flavor: BinaaFlavor.dev,
    features: FeatureFlags.defaultsFor(BinaaFlavor.dev),
  );

  /// Base application / bundle ID (D21, user 2026-12-22). Fixed after the
  /// first store upload.
  static const String baseApplicationId = 'com.binaacenter.mobile';

  final BinaaFlavor flavor;
  final FeatureFlags features;

  /// Supabase project URL of this flavor (empty until D1/D7 projects
  /// exist). Not a secret.
  final String backendUrl;

  /// Public anon key of the Supabase project (protected by RLS, §7.2).
  /// Never the service-role key.
  final String backendAnonKey;

  /// Application ID of this flavor: `.dev` / `.staging` suffix so the
  /// flavors install side by side (§7.1). Applied by the Android product
  /// flavors (android/app/build.gradle.kts) and the iOS schemes; a test
  /// compares the three (BK-081).
  String get applicationId => switch (flavor) {
    BinaaFlavor.dev => '$baseApplicationId.dev',
    BinaaFlavor.staging => '$baseApplicationId.staging',
    BinaaFlavor.prod => baseApplicationId,
  };

  /// Whether a backend is configured for this build.
  bool get hasBackend => backendUrl.isNotEmpty;

  /// How adults sign in (BK-040).
  final BinaaAuthMode authMode;

  /// Shortcut for `features.isEnabled(module)`.
  bool isEnabled(BinaaModule module) => features.isEnabled(module);

  AppConfig copyWith({FeatureFlags? features, BinaaAuthMode? authMode}) =>
      AppConfig(
        flavor: flavor,
        features: features ?? this.features,
        backendUrl: backendUrl,
        backendAnonKey: backendAnonKey,
        authMode: authMode ?? this.authMode,
      );

  /// No keys in logs or crash reports.
  @override
  String toString() =>
      'AppConfig(flavor: ${flavor.name}, applicationId: $applicationId, '
      'backend: ${hasBackend ? 'configured' : 'none'}, '
      'auth: ${authMode.name}, $features)';
}
