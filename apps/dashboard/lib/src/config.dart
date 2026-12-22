/// Build configuration of the dashboard (BK-045).
///
/// Values come from `--dart-define` / `--dart-define-from-file`
/// (`config/<flavor>.json`, see config/README.md). Only non-secret values:
/// the Supabase URL and the public anon key (RLS protects every table).
/// They are never committed **[Assumption – pending D7]** (hosting); the
/// files in `config/` keep them empty.
library;

import 'package:flutter/foundation.dart';

@immutable
class DashboardConfig {
  const DashboardConfig({
    this.flavor = 'dev',
    this.backendUrl = '',
    this.backendAnonKey = '',
    this.publicUrl = '',
    this.idleTimeout = const Duration(minutes: 30),
    this.maxSession = const Duration(hours: 12),
  });

  /// Reads the compile-time defines.
  factory DashboardConfig.fromEnvironment() => DashboardConfig(
    flavor: const String.fromEnvironment('BINAA_FLAVOR', defaultValue: 'dev'),
    backendUrl: const String.fromEnvironment('BINAA_BACKEND_URL'),
    backendAnonKey: const String.fromEnvironment('BINAA_BACKEND_ANON_KEY'),
    publicUrl: const String.fromEnvironment('BINAA_DASHBOARD_URL'),
    idleTimeout: Duration(
      minutes: const int.fromEnvironment(
        'BINAA_IDLE_MINUTES',
        defaultValue: 30,
      ),
    ),
  );

  /// `dev`, `staging` or `prod`.
  final String flavor;
  final String backendUrl;
  final String backendAnonKey;

  /// Public address of the dashboard, for invitation links. Empty: the
  /// address the page was loaded from.
  final String publicUrl;

  /// Staff session ends after this time without input (NFR-SEC-11)
  /// **[Assumption – pending D7]**: 30 minutes.
  final Duration idleTimeout;

  /// Staff session ends after this time in any case (NFR-SEC-11)
  /// **[Assumption – pending D7]**: 12 hours (one working day).
  final Duration maxSession;

  /// True when a Supabase project is configured.
  bool get hasBackend => backendUrl.isNotEmpty && backendAnonKey.isNotEmpty;

  /// Demo mode: in-memory backend with fictional data. Never in `prod`, so
  /// a production build without a backend shows an error instead.
  bool get demoMode => !hasBackend && flavor != 'prod';
}
