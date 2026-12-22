// BK-047: W09 children of the center (FR-CP-01..05, FR-DS-01/02/03).
import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_dashboard/src/backend/demo_backend.dart';
import 'package:binaa_dashboard/src/backend/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';

const nour = DemoDashboardBackend.childNour;
const salma = DemoDashboardBackend.childSalma;
const youssef = DemoDashboardBackend.childYoussef;

Iterable<String> actions(DemoDashboardBackend b) =>
    b.auditLog.map((e) => e.action);

Future<void> pickDropdown(WidgetTester tester, String key, String item) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('list flags children without consent', (tester) async {
    await pumpDashboard(
      tester,
      signInAs: DemoAccounts.admin,
      location: '/admin/children',
    );
    for (final id in [nour, salma, youssef, DemoDashboardBackend.childMariam]) {
      expect(find.byKey(Key('adminChild_$id')), findsOneWidget);
    }
    expect(find.byKey(const Key('noConsent_$salma')), findsOneWidget);
    expect(find.byKey(const Key('noConsent_$youssef')), findsOneWidget);
    expect(find.byKey(const Key('noConsent_$nour')), findsNothing);
    await tester.enterText(find.byKey(const Key('childrenAdminSearch')), 'سل');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('adminChild_$nour')), findsNothing);
    expect(find.byKey(const Key('adminChild_$salma')), findsOneWidget);
  });

  testWidgets('detail shows guardians, specialists and consent', (
    tester,
  ) async {
    await pumpDashboard(
      tester,
      signInAs: DemoAccounts.admin,
      location: '/admin/children/$nour',
    );
    expect(find.byKey(const Key('childAdminDetail')), findsOneWidget);
    expect(
      find.byKey(const Key('guardian_${DemoDashboardBackend.guardianId}')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('guardian_${DemoDashboardBackend.guardianTwoId}')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('specialist_${DemoDashboardBackend.specialistId}')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('consent_${DemoDashboardBackend.guardianId}')),
      findsOneWidget,
    );
  });

  testWidgets('add a child with minimal fields; center defaults apply', (
    tester,
  ) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.admin,
      location: '/admin/children',
      locale: const Locale('en'),
    );
    await tester.tap(find.byKey(const Key('addChildButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addChildSubmit')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('addChildDialog')),
      findsOneWidget,
      reason: 'name is required',
    );
    await tester.enterText(find.byKey(const Key('childNameField')), 'Zein');
    await tester.tap(find.byKey(const Key('addChildSubmit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('addChildDialog')), findsNothing);
    expect(currentPath(tester), startsWith('/admin/children/'));
    final id = currentPath(tester).split('/').last;
    final detail = await backend.childAdminDetail(id);
    expect(detail.child.displayName, 'Zein');
    expect(detail.numeralStyle, backend.defaultNumeralStyle);
    expect(detail.missingConsent, isTrue);
    expect(actions(backend), contains('child.created'));
  });

  testWidgets('link a guardian and assign a specialist, then remove', (
    tester,
  ) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.admin,
      location: '/admin/children/$youssef',
    );
    await tester.tap(find.byKey(const Key('linkGuardian')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pickPersonDialog')), findsOneWidget);
    await tester.tap(
      find.byKey(const Key('pick_${DemoDashboardBackend.guardianTwoId}')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('guardian_${DemoDashboardBackend.guardianTwoId}')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('assignSpecialist')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('pick_${DemoDashboardBackend.specialistTwoId}')),
    );
    await tester.pumpAndSettle();
    const row = Key('specialist_${DemoDashboardBackend.specialistTwoId}');
    expect(find.byKey(row), findsOneWidget);

    await tester.tap(
      find.descendant(of: find.byKey(row), matching: find.byType(IconButton)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmAction')));
    await tester.pumpAndSettle();
    expect(find.byKey(row), findsNothing);
    final log = actions(backend).toList();
    expect(
      log,
      containsAll(['guardian.linked', 'case.assigned', 'case.ended']),
    );
  });

  testWidgets('deactivate, reactivate and request deletion', (tester) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.admin,
      location: '/admin/children/$salma',
    );
    await tester.tap(find.byKey(const Key('deactivateChild')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmAction')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reactivateChild')), findsOneWidget);
    expect(
      (await backend.childAdminDetail(salma)).child.status,
      ChildStatus.deactivated,
    );
    await tester.tap(find.byKey(const Key('reactivateChild')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('deactivateChild')), findsOneWidget);

    await tester.tap(find.byKey(const Key('requestDeletion')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmAction')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('requestDeletion')), findsNothing);
    final detail = await backend.childAdminDetail(salma);
    expect(detail.deletionRequested, isTrue);
    expect(
      actions(backend),
      containsAll(['child.deactivated', 'child.updated', 'deletion.requested']),
    );
  });

  testWidgets('center settings set the default numerals of new children', (
    tester,
  ) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.admin,
      location: '/settings',
      locale: const Locale('en'),
    );
    expect(find.byKey(const Key('centerCard')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('centerNumerals')));
    await pickDropdown(tester, 'centerNumerals', 'Western 1 2 3');
    await tester.ensureVisible(find.byKey(const Key('centerSave')));
    await tester.tap(find.byKey(const Key('centerSave')));
    await tester.pumpAndSettle();
    expect(backend.defaultNumeralStyle, NumeralStyle.western);
    final created = await backend.createChild(
      const NewChild(
        displayName: 'Test',
        contentLocale: ContentLocale.ar,
        numeralStyle: NumeralStyle.western,
      ),
    );
    expect(
      (await backend.childAdminDetail(created.id)).numeralStyle,
      NumeralStyle.western,
    );
    expect(actions(backend), contains('center.settings_changed'));
  });
}
