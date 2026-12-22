import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'backend/backend.dart';
import 'config.dart';
import 'router.dart';
import 'scope.dart';
import 'session.dart';

/// Root widget of the staff dashboard (D2, BK-045): Flutter Web, Arabic
/// (RTL) by default and English (LTR), for web browsers and tablets in
/// landscape.
class DashboardApp extends StatefulWidget {
  const DashboardApp({
    super.key,
    required this.backend,
    this.config = const DashboardConfig(),
    this.initialLocale = binaaDefaultLocale,
    this.initialLocation,
    this.now,
    this.followUserLocale = true,
    this.sessionCheckInterval = const Duration(seconds: 30),
  });

  final DashboardBackend backend;
  final DashboardConfig config;
  final Locale initialLocale;

  /// First route (tests); the browser address otherwise.
  final String? initialLocation;

  /// Clock (tests pass a fixed time); [DateTime.now] when null.
  final DateTime Function()? now;

  /// Switch to the interface language saved in the user's profile after
  /// sign-in (W11). Tests that check one language turn it off.
  final bool followUserLocale;

  /// How often the session expiry is checked; null turns the timer off
  /// (tests call [SessionController.checkExpiry] themselves).
  final Duration? sessionCheckInterval;

  @override
  State<DashboardApp> createState() => _DashboardAppState();
}

class _DashboardAppState extends State<DashboardApp> {
  late final DateTime Function() _now = widget.now ?? DateTime.now;
  late final SessionController _session = SessionController(
    widget.backend,
    now: _now,
    idleTimeout: widget.config.idleTimeout,
    maxSession: widget.config.maxSession,
    checkInterval: widget.sessionCheckInterval,
  );
  late final ValueNotifier<Locale> _locale = ValueNotifier(
    widget.initialLocale,
  );
  late final GoRouter _router = buildRouter(
    _session,
    initialLocation: widget.initialLocation,
  );
  String? _lastUser;

  @override
  void initState() {
    super.initState();
    _session.addListener(_onSession);
    // Restores a session kept by the backend (page reload).
    _session.restore();
  }

  void _onSession() {
    final user = _session.user;
    if (user != null && user.userId != _lastUser && widget.followUserLocale) {
      _locale.value = Locale(user.uiLocale);
    }
    _lastUser = user?.userId;
  }

  @override
  void dispose() {
    _session
      ..removeListener(_onSession)
      ..dispose();
    _locale.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DashboardScope(
      backend: widget.backend,
      session: _session,
      locale: _locale,
      config: widget.config,
      now: _now,
      child: ValueListenableBuilder<Locale>(
        valueListenable: _locale,
        builder: (context, locale, _) => Listener(
          // Any input keeps the staff session alive (NFR-SEC-11).
          onPointerDown: (_) => _session.recordActivity(),
          onPointerSignal: (_) => _session.recordActivity(),
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onKeyEvent: (_, _) {
              _session.recordActivity();
              return KeyEventResult.ignored;
            },
            child: MaterialApp.router(
              onGenerateTitle: (context) =>
                  AppLocalizations.of(context).dashAppTitle,
              debugShowCheckedModeBanner: false,
              theme: dashboardTheme(),
              locale: locale,
              supportedLocales: binaaSupportedLocales,
              localizationsDelegates: binaaLocalizationsDelegates,
              routerConfig: _router,
            ),
          ),
        ),
      ),
    );
  }
}

/// The light theme with the smallest text sizes raised for long reading at
/// a desk (docs/10: adult text at least 14, labels at least 12).
ThemeData dashboardTheme() {
  final base = BinaaTheme.light();
  final text = base.textTheme;
  return base.copyWith(
    textTheme: text.copyWith(
      bodySmall: text.bodySmall?.copyWith(fontSize: BinaaTypeScale.bodyMedium),
      labelSmall: text.labelSmall?.copyWith(
        fontSize: BinaaTypeScale.labelMedium,
      ),
    ),
  );
}
