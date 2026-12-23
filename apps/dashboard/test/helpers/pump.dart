import 'package:binaa_dashboard/src/app.dart';
import 'package:binaa_dashboard/src/backend/demo_backend.dart';
import 'package:binaa_dashboard/src/config.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Fixed clock of the dashboard tests (goldens must not change daily).
final DateTime testNow = DateTime.utc(2027, 3, 10, 9);

/// Web wide and tablet landscape (iPad 11" class) sizes (CLAUDE.md §9:
/// dashboard on tablet landscape and web).
const Size webWide = Size(1440, 900);
const Size tabletLandscape = Size(1194, 834);

/// A clock tests can move.
class TestClock {
  DateTime now = testNow;
  DateTime call() => now;
  void advance(Duration d) => now = now.add(d);
}

void setSize(WidgetTester tester, Size size) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
}

/// Pumps the dashboard. When [signInAs] is given, that demo account is
/// signed in first, so the app restores its session and opens its home.
Future<DemoDashboardBackend> pumpDashboard(
  WidgetTester tester, {
  DemoDashboardBackend? backend,
  String? signInAs,
  Locale locale = const Locale('ar'),
  Size size = webWide,
  String? location,
  TestClock? clock,
  DashboardConfig config = const DashboardConfig(),
}) async {
  final c = clock ?? TestClock();
  final b = backend ?? DemoDashboardBackend(now: c.call);
  if (signInAs != null) await b.signIn(signInAs, demoPassword);
  setSize(tester, size);
  // Bundled content read by an earlier test stays cached as a load that
  // belongs to that test's fake clock and never completes here: read it
  // afresh (W06 off-screen catalogue, activity builder).
  rootBundle.clear();
  // A fresh app each call (a second call starts a new router).
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    DashboardApp(
      backend: b,
      config: config,
      initialLocale: locale,
      initialLocation: location,
      now: c.call,
      followUserLocale: false,
      sessionCheckInterval: null,
    ),
  );
  await tester.pumpAndSettle();
  return b;
}

/// Writes [text] in the search of the library, which lists every game: only
/// the cards near the top are built.
Future<void> searchLibrary(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const Key('librarySearch')), text);
  await tester.pumpAndSettle();
}

/// Signs in through the sign-in form.
Future<void> signInWithForm(
  WidgetTester tester,
  String email, [
  String password = demoPassword,
]) async {
  await tester.enterText(find.byKey(const Key('emailField')), email);
  await tester.enterText(find.byKey(const Key('passwordField')), password);
  await tester.tap(find.byKey(const Key('signInButton')));
  await tester.pumpAndSettle();
}

/// Location shown by the router.
String currentPath(WidgetTester tester) {
  final context = tester.element(find.byType(Navigator).first);
  return GoRouter.of(context).routerDelegate.currentConfiguration.uri.path;
}
