// BK-070: W06 assign and configure activities, W04 assignment list
// (FR-AS-01 – FR-AS-08, FR-AS-10). The "device" side is the demo stand-in
// of what the child's device pulls at its next sync (`deviceAssignments`);
// the real pull is BK-050.
import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_dashboard/src/backend/backend.dart';
import 'package:binaa_dashboard/src/backend/demo_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';

const nour = DemoDashboardBackend.childNour;

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

Future<void> _menu(WidgetTester tester, String assignment, String item) async {
  await _tap(tester, Key('assignmentMenu_$assignment'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(item)));
  await tester.pumpAndSettle();
}

List<String> _device(DemoDashboardBackend b, PlayContext c) => [
  for (final a in b.deviceAssignments(nour, c)) a.assignmentId,
];

void main() {
  testWidgets('assign from the library with place, days, lock and guidance', (
    tester,
  ) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/library?child=$nour',
      locale: const Locale('en'),
    );
    await searchLibrary(tester, 'ACT-ODD_COLOR-0001');
    await tester.tap(find.byKey(const Key('assign_ACT-ODD_COLOR-0001')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('assignPanel')), findsOneWidget);
    expect(find.byKey(const Key('localeWarning')), findsNothing);
    await _tap(tester, const Key('freqPlus'));
    await _tap(tester, const Key('day_1'));
    await _tap(tester, const Key('day_4'));
    await _tap(tester, const Key('assignLock'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('guidance_howToHelp_en')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('guidance_howToHelp_ar')),
      'اجلس بجانب طفلك وشجّعه',
    );
    await tester.enterText(
      find.byKey(const Key('guidance_howToHelp_en')),
      'Sit next to your child and encourage',
    );
    await tester.ensureVisible(find.byKey(const Key('assignSave')));
    await tester.tap(find.byKey(const Key('assignSave')));
    await tester.pumpAndSettle();
    expect(currentPath(tester), '/children/$nour/plan');

    final plan = (await backend.childPlan(nour))!;
    final added = plan.assignments.firstWhere(
      (a) => a.activityId == 'ACT-ODD_COLOR-0001',
    );
    expect(added.place, AssignmentPlace.home);
    expect(added.frequencyPerWeek, 3);
    expect(added.days, [1, 4]);
    expect(added.difficultyLocked, isTrue);
    expect(added.guidance.howToHelp.ar, 'اجلس بجانب طفلك وشجّعه');
    expect(find.byKey(Key('assignment_${added.id}')), findsOneWidget);
    // Reaches the home device at the next sync.
    expect(_device(backend, PlayContext.home), contains(added.id));
    expect(
      _device(backend, PlayContext.centerSession),
      isNot(contains(added.id)),
    );
    final actions = backend.auditLog.map((e) => e.action);
    expect(actions, contains('assignment.created'));
    expect(actions, contains('assignment.difficulty_locked'));
  });

  testWidgets('pause, resume and end reach the device at the next sync', (
    tester,
  ) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour/plan',
      locale: const Locale('en'),
    );
    expect(_device(backend, PlayContext.home), contains('asg-nour-1'));
    await _menu(tester, 'asg-nour-1', 'menuPause');
    expect(
      tester
          .widget<Text>(
            find.descendant(
              of: find.byKey(const Key('status_asg-nour-1')),
              matching: find.byType(Text),
            ),
          )
          .data,
      'Paused',
    );
    expect(_device(backend, PlayContext.home), isNot(contains('asg-nour-1')));

    await _menu(tester, 'asg-nour-1', 'menuResume');
    expect(_device(backend, PlayContext.home), contains('asg-nour-1'));

    await _menu(tester, 'asg-nour-2', 'menuEnd');
    await tester.tap(find.text('End activity').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('assignment_asg-nour-2')), findsNothing);
    expect(
      _device(backend, PlayContext.centerSession),
      isNot(contains('asg-nour-2')),
    );

    final history = await backend.assignmentHistory(nour, 'asg-nour-1');
    expect(
      history.map((h) => h.change),
      containsAll(<String>['paused', 'resumed']),
    );
    final actions = backend.auditLog.map((e) => e.action).toList();
    expect(
      actions,
      containsAll(<String>[
        'assignment.paused',
        'assignment.resumed',
        'assignment.ended',
      ]),
    );
  });

  testWidgets('replace an assignment with a newer activity', (tester) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour/plan',
      locale: const Locale('en'),
    );
    // FR-AS-10: a newer published version is shown, never applied silently.
    expect(find.byKey(const Key('newer_asg-nour-1')), findsOneWidget);
    await _menu(tester, 'asg-nour-1', 'menuReplace');
    expect(currentPath(tester), '/library');
    await searchLibrary(tester, 'ACT-ODD_SHAPE-0001');
    await _tap(tester, const Key('assign_ACT-ODD_SHAPE-0001'));
    await tester.ensureVisible(find.byKey(const Key('assignSave')));
    await tester.tap(find.byKey(const Key('assignSave')));
    await tester.pumpAndSettle();
    expect(currentPath(tester), '/children/$nour/plan');
    final plan = (await backend.childPlan(nour))!;
    final old = plan.assignments.firstWhere((a) => a.id == 'asg-nour-1');
    expect(old.status, AssignmentStatus.replaced);
    final fresh = plan.assignments.firstWhere(
      (a) => a.activityId == 'ACT-ODD_SHAPE-0001' && a.id != 'asg-nour-1',
    );
    expect(fresh.activityVersion, 2);
    expect(fresh.newerVersion, isNull);
    final device = backend.deviceAssignments(nour, PlayContext.home);
    expect(device.map((d) => d.assignmentId), contains(fresh.id));
    expect(device.map((d) => d.assignmentId), isNot(contains('asg-nour-1')));
  });

  testWidgets('free practice is off by default and switches per child', (
    tester,
  ) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/${DemoDashboardBackend.childYoussef}/plan',
    );
    await tester.tap(find.byKey(const Key('createPlan')));
    await tester.pumpAndSettle();
    final sw = tester.widget<SwitchListTile>(
      find.byKey(const Key('freePracticeSwitch')),
    );
    expect(sw.value, isFalse);
    await tester.tap(find.byKey(const Key('freePracticeSwitch')));
    await tester.pumpAndSettle();
    final plan = await backend.childPlan(DemoDashboardBackend.childYoussef);
    expect(plan!.freePractice.enabled, isTrue);
    expect(
      backend.auditLog.map((e) => e.action),
      contains('free_practice.changed'),
    );
  });

  test('backend refuses drafts, center-only at home and bad bounds', () async {
    final backend = DemoDashboardBackend(now: () => testNow);
    await backend.signIn(DemoAccounts.specialist, demoPassword);
    Matcher kind(BackendErrorKind k) =>
        throwsA(isA<BackendException>().having((e) => e.kind, 'kind', k));
    AssignmentDraft draft(
      String id, {
      int version = 1,
      AssignmentPlace place = AssignmentPlace.center,
      int frequency = 2,
      List<int> days = const [],
    }) => AssignmentDraft(
      activityId: id,
      activityVersion: version,
      skillId: 'VIS.DSC',
      place: place,
      frequencyPerWeek: frequency,
      days: days,
    );
    await expectLater(
      backend.assignActivity(nour, draft('ACT-RULE_SWITCH-0001')),
      kind(BackendErrorKind.notAssignable),
      reason: 'draft content cannot be assigned (FR-LIB-07)',
    );
    await expectLater(
      backend.assignActivity(nour, draft('ACT-MATCH_SHAPE-0001', version: 2)),
      kind(BackendErrorKind.notAssignable),
      reason: 'a version in review cannot be assigned',
    );
    await expectLater(
      backend.assignActivity(
        nour,
        draft('ACT-MEMORY_ANIMAL-0001', place: AssignmentPlace.home),
      ),
      kind(BackendErrorKind.notAssignable),
      reason: 'center-only activity at home',
    );
    await expectLater(
      backend.assignActivity(nour, draft('ACT-ODD_COLOR-0001', frequency: 0)),
      kind(BackendErrorKind.invalidInput),
    );
    await expectLater(
      backend.assignActivity(nour, draft('ACT-ODD_COLOR-0001', days: [8])),
      kind(BackendErrorKind.invalidInput),
    );
    await expectLater(
      backend.assignActivity(
        DemoDashboardBackend.childMariam,
        draft('ACT-ODD_COLOR-0001'),
      ),
      kind(BackendErrorKind.notAllowed),
    );
  });
}
