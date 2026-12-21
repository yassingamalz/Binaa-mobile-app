// BK-118: "new home results" window per center (D78): since the last
// review mark (default) or the last 7 days; set by an admin in W11.
import 'package:benaa_dashboard/src/backend/backend.dart';
import 'package:benaa_dashboard/src/backend/demo_backend.dart';
import 'package:benaa_dashboard/src/backend/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';

const nour = DemoDashboardBackend.childNour;

ReviewItem? _newResults(SpecialistHome h) => h.items
    .where((i) => i.kind == ReviewItemKind.newHomeResults && i.childId == nour)
    .firstOrNull;

void main() {
  test('default: since the last review mark', () async {
    final b = DemoDashboardBackend(now: () => testNow);
    await b.signIn(DemoAccounts.specialist, demoPassword);
    expect(
      (await b.centerSettings()).newResultsWindow,
      NewResultsWindow.sinceLastReview,
    );
    expect(_newResults(await b.specialistHome())?.lastSevenDays, isFalse);
    await b.markReviewed(nour);
    expect(_newResults(await b.specialistHome()), isNull);
  });

  test('last 7 days: sessions stay listed after a review mark', () async {
    final b = DemoDashboardBackend(now: () => testNow);
    await b.signIn(DemoAccounts.specialist, demoPassword);
    await b.markReviewed(nour);
    await b.signIn(DemoAccounts.admin, demoPassword);
    final s = await b.centerSettings();
    await b.updateCenterSettings(
      s.copyWith(newResultsWindow: NewResultsWindow.last7Days),
    );
    await b.signIn(DemoAccounts.specialist, demoPassword);
    final item = _newResults(await b.specialistHome());
    expect(item, isNotNull);
    expect(item!.count, 2);
    expect(item.lastSevenDays, isTrue);
    expect(
      b.auditLog.where((e) => e.action == 'center.settings_changed'),
      isNotEmpty,
    );
  });

  test('a specialist cannot change the setting', () async {
    final b = DemoDashboardBackend(now: () => testNow);
    await b.signIn(DemoAccounts.specialist, demoPassword);
    final s = await b.centerSettings();
    expect(
      () => b.updateCenterSettings(
        s.copyWith(newResultsWindow: NewResultsWindow.last7Days),
      ),
      throwsA(isA<BackendException>()),
    );
  });

  testWidgets('W11: the admin picks the window and saves', (tester) async {
    final b = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.lead,
      location: '/settings',
      locale: const Locale('en'),
    );
    final field = find.byKey(const Key('centerResultsWindow'));
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Last 7 days').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('centerSave')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('centerSave')));
    await tester.pumpAndSettle();
    expect(
      (await b.centerSettings()).newResultsWindow,
      NewResultsWindow.last7Days,
    );
  });
}
