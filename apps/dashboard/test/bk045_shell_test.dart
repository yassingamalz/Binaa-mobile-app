// BK-045: sign-in, role-based menu (FR-ID-04), role guards, session expiry
// (NFR-SEC-11), language switch (FR-LC-05), W11 account settings.
import 'package:benaa_dashboard/src/backend/demo_backend.dart';
import 'package:benaa_dashboard/src/config.dart';
import 'package:benaa_dashboard/src/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';

TextDirection directionOf(WidgetTester tester) =>
    Directionality.of(tester.element(find.byKey(const Key('emailField'))));

void main() {
  testWidgets('sign-in page in Arabic (RTL) and English (LTR)', (tester) async {
    await pumpDashboard(tester);
    expect(find.text('تسجيل دخول فريق المركز'), findsOneWidget);
    expect(directionOf(tester), TextDirection.rtl);
    expect(find.byKey(const Key('demoAccounts')), findsOneWidget);
    await tester.tap(find.byKey(const Key('languageSwitch')));
    await tester.pumpAndSettle();
    expect(find.text('Center staff sign-in'), findsOneWidget);
    expect(directionOf(tester), TextDirection.ltr);
  });

  testWidgets('no demo hint when a backend is configured', (tester) async {
    await pumpDashboard(
      tester,
      config: const DashboardConfig(
        backendUrl: 'https://x.invalid',
        backendAnonKey: 'k',
      ),
    );
    expect(find.byKey(const Key('demoAccounts')), findsNothing);
  });

  testWidgets('wrong password and guardian account are refused', (
    tester,
  ) async {
    await pumpDashboard(tester, locale: const Locale('en'));
    await signInWithForm(tester, DemoAccounts.admin, 'wrong-password');
    expect(find.text('The e-mail or password is not correct.'), findsOneWidget);
    await signInWithForm(tester, DemoAccounts.guardian);
    expect(find.textContaining('Parents use the Benaa app'), findsOneWidget);
    expect(currentPath(tester), '/sign-in');
  });

  testWidgets('specialist lands on W01 with specialist menu only', (
    tester,
  ) async {
    await pumpDashboard(tester);
    await signInWithForm(tester, DemoAccounts.specialist);
    expect(currentPath(tester), '/home');
    expect(find.byKey(const Key('menu_home')), findsOneWidget);
    expect(find.byKey(const Key('menu_children')), findsOneWidget);
    expect(find.byKey(const Key('menu_library')), findsOneWidget);
    expect(find.byKey(const Key('menu_content')), findsOneWidget);
    expect(find.byKey(const Key('menu_settings')), findsOneWidget);
    expect(find.byKey(const Key('menu_users')), findsNothing);
    expect(find.byKey(const Key('menu_children_admin')), findsNothing);
  });

  testWidgets('admin-only account lands on W08, no W02 entry', (tester) async {
    await pumpDashboard(tester, signInAs: DemoAccounts.admin);
    expect(currentPath(tester), '/admin/users');
    expect(find.byKey(const Key('menu_users')), findsOneWidget);
    expect(find.byKey(const Key('menu_children_admin')), findsOneWidget);
    expect(find.byKey(const Key('menu_children')), findsNothing);
    expect(find.byKey(const Key('menu_home')), findsNothing);
  });

  testWidgets('account with two roles sees both menus (FR-ID-04)', (
    tester,
  ) async {
    await pumpDashboard(tester, signInAs: DemoAccounts.lead);
    for (final k in [
      'menu_children',
      'menu_users',
      'menu_children_admin',
      'menu_settings',
    ]) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
  });

  testWidgets('a specialist cannot open admin routes', (tester) async {
    await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/admin/users',
    );
    expect(currentPath(tester), '/home');
  });

  testWidgets('signed-out visitors are sent to sign-in', (tester) async {
    await pumpDashboard(tester, location: '/admin/children');
    expect(currentPath(tester), '/sign-in');
  });

  testWidgets('session ends after 30 minutes without activity', (tester) async {
    final clock = TestClock();
    await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      clock: clock,
    );
    final element = tester.element(find.byKey(const Key('dashRail')));
    final session = DashboardScope.of(element).session;
    clock.advance(const Duration(minutes: 29));
    expect(session.checkExpiry(), isFalse);
    await tester.tap(find.byKey(const Key('menu_settings')));
    await tester.pumpAndSettle();
    clock.advance(const Duration(minutes: 29));
    expect(
      session.checkExpiry(),
      isFalse,
      reason: 'input keeps the session alive',
    );
    clock.advance(const Duration(minutes: 31));
    expect(session.checkExpiry(), isTrue);
    await tester.pumpAndSettle();
    expect(currentPath(tester), '/sign-in');
    expect(find.byKey(const Key('sessionExpired')), findsOneWidget);
  });

  testWidgets('session ends after 12 hours even with activity', (tester) async {
    final clock = TestClock();
    await pumpDashboard(tester, signInAs: DemoAccounts.admin, clock: clock);
    final session = DashboardScope.of(
      tester.element(find.byKey(const Key('dashRail'))),
    ).session;
    for (var i = 0; i < 25; i++) {
      clock.advance(const Duration(minutes: 29));
      session.recordActivity();
      if (session.checkExpiry()) break;
    }
    expect(session.signedIn, isFalse);
  });

  testWidgets('sign out returns to the sign-in page', (tester) async {
    await pumpDashboard(tester, signInAs: DemoAccounts.admin);
    await tester.tap(find.byKey(const Key('signOut')));
    await tester.pumpAndSettle();
    expect(currentPath(tester), '/sign-in');
    expect(find.byKey(const Key('sessionExpired')), findsNothing);
  });

  testWidgets('W11 saves name and interface language', (tester) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/settings',
    );
    await tester.enterText(find.byKey(const Key('settingsName')), 'ليلى س.');
    await tester.tap(find.text('الإنجليزية'));
    await tester.tap(find.byKey(const Key('settingsSave')));
    await tester.pumpAndSettle();
    expect(find.text('Account settings'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('userName'))).data,
      'ليلى س.',
    );
    final restored = await backend.restoreSession();
    expect(restored!.uiLocale, 'en');
    expect(find.byKey(const Key('sessionNote')), findsOneWidget);
    expect(
      find.byKey(const Key('centerCard')),
      findsNothing,
      reason: 'admin only',
    );
  });
}
