import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/app.dart';
import 'src/backend/backend.dart';
import 'src/backend/demo_backend.dart';
import 'src/backend/supabase_backend.dart';
import 'src/config.dart';
import 'src/errors/error_reporter.dart';

/// Entry point of the staff dashboard (BK-045). Build with
/// `flutter build web --dart-define-from-file=config/<flavor>.json`.
/// Without a backend URL the dashboard runs in demo mode with fictional
/// data (never in `prod`).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // BK-080: no reporting tool yet [Assumption – pending D31].
  installErrorReporting(const NoopErrorReporter());
  final config = DashboardConfig.fromEnvironment();
  final DashboardBackend backend;
  if (config.hasBackend) {
    await Supabase.initialize(
      url: config.backendUrl,
      publishableKey: config.backendAnonKey,
    );
    backend = SupabaseDashboardBackend(
      Supabase.instance.client,
      passwordResetRedirect: config.publicUrl.isEmpty ? null : config.publicUrl,
    );
  } else if (config.demoMode) {
    backend = DemoDashboardBackend();
  } else {
    runApp(const _NotConfiguredApp());
    return;
  }
  runApp(DashboardApp(backend: backend, config: config));
}

/// Shown by a `prod` build without a backend configuration.
class _NotConfiguredApp extends StatelessWidget {
  const _NotConfiguredApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: BinaaTheme.light(),
    locale: binaaDefaultLocale,
    supportedLocales: binaaSupportedLocales,
    localizationsDelegates: binaaLocalizationsDelegates,
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: Text(AppLocalizations.of(context).dashNotConfigured),
        ),
      ),
    ),
  );
}
