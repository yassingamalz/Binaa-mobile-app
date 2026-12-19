import 'package:material_ui/material_ui.dart';

import 'backend/backend.dart';
import 'config.dart';
import 'session.dart';

/// Gives the screens the backend, the session, the locale and the clock.
class DashboardScope extends InheritedWidget {
  const DashboardScope({
    super.key,
    required this.backend,
    required this.session,
    required this.locale,
    required this.config,
    required this.now,
    required super.child,
  });

  final DashboardBackend backend;
  final SessionController session;

  /// Interface language; Arabic (RTL) by default.
  final ValueNotifier<Locale> locale;
  final DashboardConfig config;

  /// Clock of the dashboard (tests use a fixed time).
  final DateTime Function() now;

  static DashboardScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<DashboardScope>();
    assert(scope != null, 'No DashboardScope above this context');
    return scope!;
  }

  @override
  bool updateShouldNotify(DashboardScope oldWidget) =>
      backend != oldWidget.backend ||
      session != oldWidget.session ||
      locale != oldWidget.locale ||
      config != oldWidget.config;
}
