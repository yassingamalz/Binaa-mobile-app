// BK-073: W01 specialist home and the "ready for review" list
// (FR-MON-01, FR-MON-10, FR-MON-11, FR-PL-05, FR-NT-01).
import 'package:benaa_dashboard/src/backend/backend.dart';
import 'package:benaa_dashboard/src/backend/demo_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';

const nour = DemoDashboardBackend.childNour;
const salma = DemoDashboardBackend.childSalma;
const youssef = DemoDashboardBackend.childYoussef;
const mariam = DemoDashboardBackend.childMariam;

void main() {
  testWidgets('W01 shows the ready-for-review list and home figures', (
    tester,
  ) async {
    await pumpDashboard(tester, signInAs: DemoAccounts.specialist);
    expect(currentPath(tester), '/home');
    expect(find.byKey(const Key('reviewList')), findsOneWidget);
    expect(
      find.byKey(const Key('item_criteriaMet_${nour}_goal-nour-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('item_newHomeResults_${nour}_')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('item_unsynced_${salma}_')), findsOneWidget);
    // Only assigned children (FR-CP-03).
    for (final id in [nour, salma, youssef]) {
      expect(find.byKey(Key('homeChild_$id')), findsOneWidget, reason: id);
    }
    expect(find.byKey(const Key('homeChild_$mariam')), findsNothing);
    final week = tester.widget<Text>(find.byKey(const Key('week_$nour')));
    expect(week.data, contains('2'));
    expect(week.data, contains('3'));
  });

  testWidgets('mark reviewed with a note removes the item and is audited', (
    tester,
  ) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      locale: const Locale('en'),
    );
    await tester.tap(find.byKey(const Key('markReviewed_$nour')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reviewNoteDialog')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('reviewNote')),
      'Home sessions look steady.',
    );
    await tester.tap(find.byKey(const Key('reviewSave')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('item_newHomeResults_${nour}_')), findsNothing);
    // The criteria-met goal stays until the plan is reviewed (FR-PL-05).
    expect(
      find.byKey(const Key('item_criteriaMet_${nour}_goal-nour-1')),
      findsOneWidget,
    );
    final marks = await backend.reviewMarks(nour);
    expect(marks.first.note, 'Home sessions look steady.');
    expect(
      backend.auditLog.where(
        (e) => e.action == 'review.marked' && e.childId == nour,
      ),
      hasLength(1),
    );
  });

  testWidgets('criteria-met item opens the plan', (tester) async {
    await pumpDashboard(tester, signInAs: DemoAccounts.specialist);
    await tester.tap(
      find.byKey(const Key('openPlan_criteriaMet_${nour}_goal-nour-1')),
    );
    await tester.pumpAndSettle();
    expect(currentPath(tester), '/children/$nour/plan');
  });

  testWidgets('W02 cards show this week and the last sync', (tester) async {
    await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children',
    );
    expect(find.byKey(const Key('childFigures_$nour')), findsOneWidget);
    expect(find.byKey(const Key('childFigures_$salma')), findsOneWidget);
  });

  testWidgets('an admin-only account has no W01', (tester) async {
    await pumpDashboard(
      tester,
      signInAs: DemoAccounts.admin,
      location: '/home',
    );
    expect(currentPath(tester), '/admin/users');
  });

  test('specialist home is refused to an admin-only account', () async {
    final backend = DemoDashboardBackend(now: () => testNow);
    await backend.signIn(DemoAccounts.admin, demoPassword);
    await expectLater(
      backend.specialistHome(),
      throwsA(
        isA<BackendException>().having(
          (e) => e.kind,
          'kind',
          BackendErrorKind.notAllowed,
        ),
      ),
    );
  });

  test('a note over 1000 characters is refused', () async {
    final backend = DemoDashboardBackend(now: () => testNow);
    await backend.signIn(DemoAccounts.specialist, demoPassword);
    await expectLater(
      backend.markReviewed(nour, note: 'x' * 1001),
      throwsA(isA<BackendException>()),
    );
  });
}
