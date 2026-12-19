/// Build configuration of the Benaa app: flavor, application ID, backend
/// endpoint and module feature flags (BK-037, docs/12-architecture.md §7).
///
/// Values come from `--dart-define` / `--dart-define-from-file`
/// (`config/<flavor>.json`). Only NON-SECRET values are allowed there: the
/// Supabase URL and the public anon key are safe to ship because RLS
/// protects every table (§7.2). Service-role keys, passwords and signing
/// material never enter the app or the repository.
library;

import 'package:flutter/foundation.dart';

/// Build flavor (docs/12-architecture.md §7.1).
enum BenaaFlavor {
  /// Developer builds: local or dev backend, fictional seed data only.
  dev,

  /// User acceptance: separate backend project, fictional data only.
  staging,

  /// Pilot / store builds.
  prod;

  /// Parses a `BENAA_FLAVOR` value; unknown or empty values give [dev], so
  /// a build without defines can never talk to production by accident.
  static BenaaFlavor parse(String value) => switch (value.trim()) {
    'prod' => prod,
    'staging' => staging,
    _ => dev,
  };
}

/// A module of the app that can be switched off per build, so unfinished
/// modules never ship (docs/12-architecture.md §5.3).
enum BenaaModule {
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

/// One feature flag per [BenaaModule].
@immutable
class FeatureFlags {
  const FeatureFlags(this._enabled);

  /// Defaults per flavor [Suggestion]: Skill Building is the MVP module and
  /// is on everywhere; modules without screens yet are on in dev only and
  /// off in staging and prod.
  factory FeatureFlags.defaultsFor(BenaaFlavor flavor) => FeatureFlags({
    BenaaModule.skillBuilding,
    if (flavor == BenaaFlavor.dev) ...{
      BenaaModule.parentArea,
      BenaaModule.specialistTools,
      BenaaModule.settings,
    },
  });

  /// Flavor defaults overridden per module by a define such as
  /// `--dart-define=BENAA_FEATURE_PARENTAREA=false` (module name in
  /// capitals, value `true` or `false`).
  factory FeatureFlags.fromEnvironment(BenaaFlavor flavor) {
    final enabled = {...FeatureFlags.defaultsFor(flavor)._enabled};
    void apply(BenaaModule module, String value) {
      if (value == 'true') enabled.add(module);
      if (value == 'false') enabled.remove(module);
    }

    // String.fromEnvironment needs constant names, hence one line each.
    apply(
      BenaaModule.skillBuilding,
      const String.fromEnvironment('BENAA_FEATURE_SKILLBUILDING'),
    );
    apply(
      BenaaModule.parentArea,
      const String.fromEnvironment('BENAA_FEATURE_PARENTAREA'),
    );
    apply(
      BenaaModule.specialistTools,
      const String.fromEnvironment('BENAA_FEATURE_SPECIALISTTOOLS'),
    );
    apply(
      BenaaModule.settings,
      const String.fromEnvironment('BENAA_FEATURE_SETTINGS'),
    );
    apply(
      BenaaModule.communication,
      const String.fromEnvironment('BENAA_FEATURE_COMMUNICATION'),
    );
    return FeatureFlags(enabled);
  }

  final Set<BenaaModule> _enabled;

  bool isEnabled(BenaaModule module) => _enabled.contains(module);

  FeatureFlags copyWith(Map<BenaaModule, bool> changes) {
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
enum BenaaAuthMode {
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
    this.authMode = BenaaAuthMode.demo,
  });

  /// Configuration from the compile-time defines.
  factory AppConfig.fromEnvironment() {
    final flavor = BenaaFlavor.parse(
      const String.fromEnvironment('BENAA_FLAVOR', defaultValue: 'dev'),
    );
    const backendUrl = String.fromEnvironment('BENAA_BACKEND_URL');
    return AppConfig(
      flavor: flavor,
      features: FeatureFlags.fromEnvironment(flavor),
      backendUrl: backendUrl,
      backendAnonKey: const String.fromEnvironment('BENAA_BACKEND_ANON_KEY'),
      authMode: authModeFor(
        flavor: flavor,
        backendUrl: backendUrl,
        requested: const String.fromEnvironment('BENAA_AUTH'),
      ),
    );
  }

  /// Auth mode of a build: Supabase when a backend URL is configured;
  /// otherwise the fictional accounts when `BENAA_AUTH=fake` in a dev
  /// build; otherwise the demo flow without accounts.
  static BenaaAuthMode authModeFor({
    required BenaaFlavor flavor,
    required String backendUrl,
    String requested = '',
  }) {
    if (backendUrl.isNotEmpty) return BenaaAuthMode.supabase;
    if (requested.trim() == 'fake' && flavor == BenaaFlavor.dev) {
      return BenaaAuthMode.fake;
    }
    return BenaaAuthMode.demo;
  }

  /// Dev configuration without a backend (tests, goldens, `flutter run`
  /// without defines).
  factory AppConfig.dev() => AppConfig(
    flavor: BenaaFlavor.dev,
    features: FeatureFlags.defaultsFor(BenaaFlavor.dev),
  );

  /// Base application / bundle ID **[Assumption – pending D21]**. Must be
  /// decided before the first store upload.
  static const String baseApplicationId = 'com.benaacenter.benaa_app';

  final BenaaFlavor flavor;
  final FeatureFlags features;

  /// Supabase project URL of this flavor (empty until D1/D7 projects
  /// exist). Not a secret.
  final String backendUrl;

  /// Public anon key of the Supabase project (protected by RLS, §7.2).
  /// Never the service-role key.
  final String backendAnonKey;

  /// Application ID of this flavor: `.dev` / `.staging` suffix so the
  /// flavors install side by side (§7.1) **[Assumption – pending D21]**.
  /// The native Android product flavors and iOS schemes that apply it are
  /// added once D21 is decided.
  String get applicationId => switch (flavor) {
    BenaaFlavor.dev => '$baseApplicationId.dev',
    BenaaFlavor.staging => '$baseApplicationId.staging',
    BenaaFlavor.prod => baseApplicationId,
  };

  /// Whether a backend is configured for this build.
  bool get hasBackend => backendUrl.isNotEmpty;

  /// How adults sign in (BK-040).
  final BenaaAuthMode authMode;

  /// Shortcut for `features.isEnabled(module)`.
  bool isEnabled(BenaaModule module) => features.isEnabled(module);

  AppConfig copyWith({FeatureFlags? features, BenaaAuthMode? authMode}) =>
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
