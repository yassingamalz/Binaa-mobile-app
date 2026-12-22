// BK-068: W04 individual plan and goals with versions (FR-PL-01 – FR-PL-04,
// FR-PL-07, FR-PL-08, NFR-CONT-06).
import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_dashboard/src/backend/backend.dart';
import 'package:binaa_dashboard/src/backend/demo_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';

const nour = DemoDashboardBackend.childNour;
const youssef = DemoDashboardBackend.childYoussef;
const mariam = DemoDashboardBackend.childMariam;

Future<void> _saveWithReason(WidgetTester tester, String reason) async {
  await tester.tap(find.byKey(const Key('planSave')));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('planReason')), reason);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('reasonSave')));
  await tester.pumpAndSettle();
}

Future<void> _pickDropdown(WidgetTester tester, Key key, String item) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('W04 shows goals, criteria and versions', (tester) async {
    await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour/plan',
      locale: const Locale('en'),
    );
    expect(find.byKey(const Key('goalsCard')), findsOneWidget);
    expect(find.byKey(const Key('goal_goal-nour-1')), findsOneWidget);
    expect(find.byKey(const Key('goal_goal-nour-2')), findsOneWidget);
    expect(find.text('Criteria not yet set'), findsOneWidget);
    expect(find.text('Criteria met – awaiting review'), findsOneWidget);
    expect(find.byKey(const Key('version_2')), findsOneWidget);
    expect(find.byKey(const Key('version_1')), findsOneWidget);
    // Nothing changed yet: no save.
    final save = tester.widget<ButtonStyleButton>(
      find.byKey(const Key('planSave')),
    );
    expect(save.enabled, isFalse);
  });

  testWidgets('a new goal starts with empty criteria and saves a version', (
    tester,
  ) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour/plan',
      locale: const Locale('en'),
    );
    await tester.tap(find.byKey(const Key('addGoal')));
    await tester.pumpAndSettle();
    // Criteria fields are empty by default (NFR-CONT-06).
    final threshold = tester.widget<TextField>(
      find.byKey(const Key('criteriaThreshold')),
    );
    expect(threshold.controller!.text, isEmpty);
    final sessions = tester.widget<TextField>(
      find.byKey(const Key('criteriaSessions')),
    );
    expect(sessions.controller!.text, isEmpty);
    expect(find.byKey(const Key('goalIncomplete')), findsOneWidget);

    await _pickDropdown(
      tester,
      const Key('goalSkill'),
      'Vocabulary development',
    );
    await tester.enterText(find.byKey(const Key('goalLevel')), 'D2');
    await tester.enterText(
      find.byKey(const Key('goalClinical')),
      'Names familiar pictures',
    );
    await tester.enterText(
      find.byKey(const Key('goalParentAr')),
      'يسمي صوراً مألوفة',
    );
    await tester.enterText(
      find.byKey(const Key('goalParentEn')),
      'Names familiar pictures',
    );
    await tester.pumpAndSettle();
    // Still incomplete: criteria neither set nor marked "not yet set".
    expect(find.byKey(const Key('goalIncomplete')), findsOneWidget);
    await _pickDropdown(
      tester,
      const Key('criteriaMetric'),
      'Accuracy without help',
    );
    await tester.enterText(find.byKey(const Key('criteriaThreshold')), '70');
    await tester.enterText(find.byKey(const Key('criteriaSessions')), '2');
    await tester.tap(find.byKey(const Key('criteriaContext_home')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('goalIncomplete')), findsNothing);
    await tester.tap(find.byKey(const Key('goalSave')));
    await tester.pumpAndSettle();

    await _saveWithReason(tester, 'Added vocabulary goal');
    expect(find.text('Version 3 saved.'), findsOneWidget);
    final plan = await backend.childPlan(nour);
    expect(plan!.versionNo, 3);
    expect(plan.versions.first.reason, 'Added vocabulary goal');
    expect(plan.versions.first.authorName, isNotEmpty);
    final goal = plan.goals.firstWhere((g) => g.skillId == 'LNG.VOC');
    expect(goal.targetLevel, 'D2');
    expect(goal.criteria!.threshold, 70);
    expect(goal.parentText.ar, 'يسمي صوراً مألوفة');
    expect(
      backend.auditLog.where((e) => e.action == 'plan.version_created'),
      isNotEmpty,
    );
    // Earlier versions stay as they were.
    final v2 = await backend.planVersion(nour, 2);
    expect(v2.goals.any((g) => g.skillId == 'LNG.VOC'), isFalse);
  });

  testWidgets('"criteria not yet set" is a valid choice', (tester) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour/plan',
      locale: const Locale('en'),
    );
    await tester.tap(find.byKey(const Key('addGoal')));
    await tester.pumpAndSettle();
    await _pickDropdown(tester, const Key('goalSkill'), 'Emotion recognition');
    await tester.tap(find.byKey(const Key('criteriaNotSet')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goalSave')));
    await tester.pumpAndSettle();
    await _saveWithReason(tester, 'Emotion goal, criteria later');
    final plan = await backend.childPlan(nour);
    final goal = plan!.goals.firstWhere((g) => g.skillId == 'SOC.EMR');
    expect(goal.criteria, isNull);
  });

  testWidgets('a concurrent save is refused and nothing is overwritten', (
    tester,
  ) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour/plan',
      locale: const Locale('en'),
    );
    // A colleague assigned to Nour saves first.
    backend.debugActAs(DemoDashboardBackend.specialistTwoId);
    final theirs = await backend.childPlan(nour);
    await backend.savePlan(
      nour,
      expectedRowVersion: theirs!.rowVersion,
      reason: 'Colleague review',
      goals: [for (final g in theirs.goals) GoalDraft.of(g)],
      reviewDate: DateTime.utc(2027, 6, 1),
    );
    backend.debugActAs(DemoDashboardBackend.specialistId);

    await tester.tap(find.byKey(const Key('keepGoal_0')));
    await tester.pumpAndSettle();
    await _saveWithReason(tester, 'Keep working on it');
    expect(find.byKey(const Key('planConflict')), findsOneWidget);
    final plan = await backend.childPlan(nour);
    expect(plan!.versions.first.reason, 'Colleague review');
    expect(
      plan.goals.first.status,
      GoalStatus.criteriaMetPendingReview,
      reason: 'the stale save changed nothing',
    );
    await tester.tap(find.byKey(const Key('planReload')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('planConflict')), findsNothing);
    expect(find.byKey(const Key('version_3')), findsOneWidget);
  });

  testWidgets('earlier versions open read-only', (tester) async {
    await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour/plan',
      locale: const Locale('en'),
    );
    await tester.tap(find.byKey(const Key('version_1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('versionDialog')), findsOneWidget);
    expect(find.text('Earlier version, read-only.'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('versionDialog')),
        matching: find.byType(TextField),
      ),
      findsNothing,
    );
  });

  testWidgets('a child without a plan gets one', (tester) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$youssef/plan',
    );
    await tester.tap(find.byKey(const Key('createPlan')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('goalsCard')), findsOneWidget);
    expect((await backend.childPlan(youssef))!.status, PlanStatus.draft);
  });

  test('backend rules: reason, criteria, skill, assignment', () async {
    final backend = DemoDashboardBackend(now: () => testNow);
    await backend.signIn(DemoAccounts.specialist, demoPassword);
    final plan = (await backend.childPlan(nour))!;
    Future<void> save(List<GoalDraft> goals, [String reason = 'r']) =>
        backend.savePlan(
          nour,
          expectedRowVersion: plan.rowVersion,
          reason: reason,
          goals: goals,
        );
    final bad = throwsA(
      isA<BackendException>().having(
        (e) => e.kind,
        'kind',
        BackendErrorKind.invalidInput,
      ),
    );
    await expectLater(save(const [], '   '), bad);
    await expectLater(
      save([const GoalDraft(skillId: 'VIS.DSC')]),
      bad,
      reason: 'criteria neither set nor marked not set',
    );
    await expectLater(
      save([const GoalDraft(skillId: 'XXX.NOPE', criteriaNotSet: true)]),
      bad,
    );
    await expectLater(
      backend.childPlan(mariam),
      throwsA(
        isA<BackendException>().having(
          (e) => e.kind,
          'kind',
          BackendErrorKind.notAllowed,
        ),
      ),
    );
  });
}
