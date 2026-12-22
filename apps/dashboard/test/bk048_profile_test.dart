// BK-048: W02 my children and W03 child profile (FR-CP-03, FR-CP-06,
// FR-AC-01/02/03, D19, D32, D41).
import 'package:binaa_dashboard/src/backend/backend.dart';
import 'package:binaa_dashboard/src/backend/demo_backend.dart';
import 'package:binaa_dashboard/src/backend/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';

const nour = DemoDashboardBackend.childNour;
const salma = DemoDashboardBackend.childSalma;
const youssef = DemoDashboardBackend.childYoussef;
const mariam = DemoDashboardBackend.childMariam;

void main() {
  testWidgets('W02 lists only assigned children', (tester) async {
    await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children',
    );
    expect(find.byKey(const Key('child_$nour')), findsOneWidget);
    expect(find.byKey(const Key('child_$youssef')), findsOneWidget);
    expect(find.byKey(const Key('child_$salma')), findsOneWidget);
    expect(find.byKey(const Key('child_$mariam')), findsNothing);
    await tester.enterText(find.byKey(const Key('childrenSearch')), 'يو');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('child_$nour')), findsNothing);
  });

  testWidgets('W03 overview of an assigned child, audited', (tester) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children',
    );
    await tester.tap(find.byKey(const Key('child_$nour')));
    await tester.pumpAndSettle();
    expect(currentPath(tester), '/children/$nour');
    expect(find.byKey(const Key('profileView')), findsOneWidget);
    for (final k in [
      'glancePlan',
      'glanceActivity',
      'glanceSync',
      'glanceMix',
      'devProfile',
      'comfortCard',
      'accommodationsCard',
    ]) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
    expect(find.byKey(const Key('readOnlyBadge')), findsNothing);
    expect(find.byKey(const Key('entry_pe-1')), findsOneWidget);
    final opened = backend.auditLog.where((e) => e.action == 'profile.opened');
    expect(opened.single.childId, nour);
    await tester.tap(find.byKey(const Key('profileBack')));
    await tester.pumpAndSettle();
    expect(currentPath(tester), '/children');
  });

  testWidgets('empty profile is usable (D19) and accepts a new entry', (
    tester,
  ) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$youssef',
    );
    expect(find.byKey(const Key('profileEmpty')), findsOneWidget);
    await tester.tap(find.byKey(const Key('addEntry')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entrySave')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('addEntryDialog')),
      findsOneWidget,
      reason: 'skill required',
    );
    await tester.tap(find.byKey(const Key('entrySkill')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تنمية الحصيلة اللغوية').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('entryNote')),
      'يسمي ألوانًا كثيرة.',
    );
    await tester.tap(find.byKey(const Key('entrySave')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('addEntryDialog')), findsNothing);
    expect(find.byKey(const Key('profileEmpty')), findsNothing);
    final profile = await backend.openChildProfile(youssef);
    expect(profile.entries.single.skillId, 'LNG.VOC');
  });

  testWidgets('comfort settings change is saved and audited', (tester) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour',
    );
    final before = (await backend.openChildProfile(nour)).comfort.soundOn;
    await tester.ensureVisible(find.byKey(const Key('comfortSound')));
    await tester.tap(find.byKey(const Key('comfortSound')));
    await tester.pumpAndSettle();
    expect((await backend.openChildProfile(nour)).comfort.soundOn, !before);
    expect(
      backend.auditLog.map((e) => e.action),
      contains('settings.comfort_changed'),
    );
  });

  testWidgets('a specialist cannot open a child not assigned to them', (
    tester,
  ) async {
    await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$mariam',
      locale: const Locale('en'),
    );
    expect(find.byKey(const Key('profileView')), findsNothing);
    expect(find.text('You are not allowed to do this.'), findsOneWidget);
  });

  testWidgets('admin must give a purpose; the read is audited and read-only', (
    tester,
  ) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.admin,
      location: '/admin/children/$nour',
    );
    await tester.tap(find.byKey(const Key('openProfile')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('purposeForm')), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('purposeOpen')))
          .onPressed,
      isNull,
    );

    await tester.tap(find.byKey(const Key('purpose_other')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('purposeOpen')))
          .onPressed,
      isNull,
      reason: '"other" needs a note (D41)',
    );
    await tester.enterText(
      find.byKey(const Key('purposeNote')),
      'مراجعة طلب ولي الأمر',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('purposeOpen')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profileView')), findsOneWidget);
    expect(find.byKey(const Key('readOnlyBadge')), findsOneWidget);
    expect(find.byKey(const Key('addEntry')), findsNothing);
    final read = backend.auditLog
        .where((e) => e.action == 'clinical.read')
        .single;
    expect(read.purpose, 'other');
    expect(read.childId, nour);
    await tester.tap(find.byKey(const Key('profileBack')));
    await tester.pumpAndSettle();
    expect(currentPath(tester), '/admin/children/$nour');
  });

  test('backend refuses an admin read without purpose', () async {
    final backend = DemoDashboardBackend(now: () => testNow);
    await backend.signIn(DemoAccounts.admin, demoPassword);
    await expectLater(
      backend.openChildProfile(nour),
      throwsA(
        isA<BackendException>().having(
          (e) => e.kind,
          'kind',
          BackendErrorKind.purposeRequired,
        ),
      ),
    );
    await expectLater(
      backend.openChildProfile(
        nour,
        purpose: const AccessPurpose(ClinicalReadPurpose.other),
      ),
      throwsA(isA<BackendException>()),
    );
  });

  testWidgets(
    'admin + specialist: own child direct, other child with purpose',
    (tester) async {
      await pumpDashboard(
        tester,
        signInAs: DemoAccounts.lead,
        location: '/children/$mariam',
      );
      expect(find.byKey(const Key('profileView')), findsOneWidget);
      expect(find.byKey(const Key('readOnlyBadge')), findsNothing);
      await pumpDashboard(
        tester,
        backend: null,
        signInAs: DemoAccounts.lead,
        location: '/children/$nour',
      );
      expect(find.byKey(const Key('purposeForm')), findsOneWidget);
      await tester.tap(find.byKey(const Key('purpose_case_review')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('purposeOpen')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('readOnlyBadge')), findsOneWidget);
    },
  );
}
