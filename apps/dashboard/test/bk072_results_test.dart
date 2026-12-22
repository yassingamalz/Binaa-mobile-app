// BK-072: W07 progress and results (FR-MON-02 – FR-MON-05, FR-RA-04 –
// FR-RA-07, FR-RA-09, FR-RP-01).
import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_dashboard/src/backend/backend.dart';
import 'package:binaa_dashboard/src/backend/demo_backend.dart';
import 'package:binaa_dashboard/src/widgets/labels.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';

const nour = DemoDashboardBackend.childNour;

void main() {
  group('backend', () {
    late DemoDashboardBackend backend;
    final to = DateTime.utc(2027, 3, 10);
    final from = DateTime.utc(2027, 1, 18);

    setUp(() async {
      backend = DemoDashboardBackend(now: () => testNow);
      await backend.signIn(DemoAccounts.specialist, demoPassword);
    });

    test('per skill: independent and assisted apart, no total row', () async {
      final r = await backend.childResults(nour, from: from, to: to);
      expect(r.skills, isNotEmpty);
      for (final row in r.skills) {
        expect(row.skillId, isNotEmpty, reason: 'every row is one skill');
        if (row.trials > 0) {
          expect(
            row.correctIndependent + row.correctAssisted,
            lessThanOrEqualTo(row.trials),
          );
        }
      }
      final main = r.skills.firstWhere(
        (s) =>
            s.skillId == 'VIS.DSC' &&
            s.role == SkillRole.primary &&
            s.source == ResultSource.game,
      );
      expect(main.correctIndependent, greaterThan(0));
      expect(main.correctAssisted, greaterThan(0));
      // Secondary skills are labelled separately (FR-RA-03).
      expect(r.skills.any((s) => s.role == SkillRole.secondary), isTrue);
      // A parent report never adds to game figures (FR-RA-06).
      final parent = r.skills.where(
        (s) => s.source == ResultSource.parentReport,
      );
      expect(parent, isNotEmpty);
      expect(parent.every((s) => s.trials == 0), isTrue);
    });

    test('home and center filters (FR-MON-02)', () async {
      final r = await backend.childResults(
        nour,
        from: from,
        to: to,
        context: PlayContext.home,
      );
      expect(r.skills.every((s) => s.context == PlayContext.home), isTrue);
      final c = await backend.childResults(
        nour,
        from: from,
        to: to,
        context: PlayContext.centerSession,
      );
      expect(
        c.skills.every((s) => s.context == PlayContext.centerSession),
        isTrue,
      );
      expect(c.skills.any((s) => s.skillId == 'COG.MEM'), isTrue);
    });

    test('weekly trend with plan and difficulty markers (FR-RA-07)', () async {
      final r = await backend.childResults(nour, from: from, to: to);
      expect(r.trendSkills, containsAll(['VIS.DSC', 'COG.MEM']));
      expect(
        r.markers.where((m) => m.kind == MarkerKind.planVersion),
        isNotEmpty,
      );
      expect(
        r.markers.where((m) => m.kind == MarkerKind.difficultyChange),
        isNotEmpty,
      );
    });

    test('goals with criteria status and feeding assignments', () async {
      final r = await backend.childResults(nour, from: from, to: to);
      final g1 = r.goals.firstWhere((g) => g.goal.id == 'goal-nour-1');
      expect(g1.criteriaSet, isTrue);
      expect(g1.met, isTrue);
      expect(g1.assignments.map((a) => a.id), contains('asg-nour-1'));
      final g2 = r.goals.firstWhere((g) => g.goal.id == 'goal-nour-2');
      expect(g2.criteriaSet, isFalse);
    });

    test('home adherence: this week 2 of 3 (FR-MON-05)', () async {
      final r = await backend.childResults(nour, from: from, to: to);
      final a = r.adherence.firstWhere((a) => a.assignment.id == 'asg-nour-1');
      expect(a.weeks.last.planned, 3);
      expect(a.weeks.last.doneGame, 2);
      expect(a.weeks.any((w) => w.doneParentReport > 0), isTrue);
    });

    test('drill-down to sessions and trials (FR-MON-04)', () async {
      final sessions = await backend.resultSessions(
        nour,
        skillId: 'VIS.DSC',
        from: from,
        to: to,
      );
      expect(sessions, isNotEmpty);
      expect(sessions.first.startedAt.isAfter(sessions.last.startedAt), isTrue);
      final trials = await backend.sessionTrials(nour, sessions.first.id);
      expect(trials, hasLength(sessions.first.trials));
      expect(trials.first.index, 1);
    });

    test('accounts that are not the assigned specialist are refused', () async {
      final other = DemoDashboardBackend(now: () => testNow);
      await other.signIn(DemoAccounts.admin, demoPassword);
      expect(
        () => other.childResults(nour, from: from, to: to),
        throwsA(isA<BackendException>()),
      );
    });
  });

  testWidgets('W07 opens from W03 and shows the notice and sections', (
    tester,
  ) async {
    await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour',
      locale: const Locale('en'),
    );
    await tester.tap(find.byKey(const Key('openResults')));
    await tester.pumpAndSettle();
    expect(currentPath(tester), '/children/$nour/results');
    expect(find.byKey(const Key('resultsNotice')), findsOneWidget);
    for (final k in [
      'resultsSkills',
      'resultsTrend',
      'resultsGoals',
      'resultsAdherence',
      'resultsObservations',
    ]) {
      await tester.scrollUntilVisible(
        find.byKey(Key(k)),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
  });

  testWidgets('BK-136: what the parent said, under the home activity, as the '
      'view of the family', (tester) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour/results',
      locale: const Locale('en'),
    );
    final said = find.byKey(const Key('parentSaid_asg-nour-1'));
    await tester.scrollUntilVisible(
      said,
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
    );
    expect(
      find.descendant(of: said, matching: find.textContaining('not a measure')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: said,
        matching: find.textContaining('Too difficult · The child needed help'),
      ),
      findsOneWidget,
    );
    // Newest first, and never part of the figures.
    final to = DateTime.utc(testNow.year, testNow.month, testNow.day);
    final r = await backend.childResults(
      nour,
      from: to.subtract(const Duration(days: 60)),
      to: to,
    );
    final days = [
      for (final f
          in r.adherence
              .firstWhere((a) => a.assignment.id == 'asg-nour-1')
              .feedback)
        f.day,
    ];
    expect(days, hasLength(4));
    expect(days, [...days]..sort((a, b) => b.compareTo(a)));
  });

  testWidgets('W07 drill-down lists sessions, then trials', (tester) async {
    await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour/results',
      locale: const Locale('en'),
    );
    await tester.ensureVisible(find.byKey(const Key('sessions_VIS.DSC_home')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sessions_VIS.DSC_home')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sessionsDialog')), findsOneWidget);
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('trialsTable')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sessionsClose')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sessionsDialog')), findsNothing);
  });

  testWidgets('W07 home filter hides center rows', (tester) async {
    await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour/results',
      locale: const Locale('en'),
    );
    expect(
      find.byKey(const Key('sessions_COG.MEM_center_session')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('resultsContext')),
        matching: find.text('Home'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('sessions_COG.MEM_center_session')),
      findsNothing,
    );
    expect(find.byKey(const Key('sessions_VIS.DSC_home')), findsOneWidget);
  });

  test('W07 texts use no banned terms (FR-RA-09)', () async {
    for (final code in ['ar', 'en']) {
      final l = await AppLocalizations.delegate.load(Locale(code));
      final texts = [
        l.dashResultsTitle,
        l.dashSkillsHelp,
        l.dashTrendHelp,
        l.dashGoalCriteriaMet,
        l.dashGoalCriteriaNotYet,
        l.dashAdherenceHelp,
        l.dashFeedbackTitle,
        l.dashColIndependent,
        l.dashColAssisted,
      ].join(' ').toLowerCase();
      for (final term in bannedTerms) {
        expect(texts.contains(term), isFalse, reason: '$code: $term');
      }
    }
  });

  testWidgets('W01 new home results open W07', (tester) async {
    await pumpDashboard(tester, signInAs: DemoAccounts.specialist);
    await tester.tap(find.byKey(const Key('openResults_$nour')));
    await tester.pumpAndSettle();
    expect(currentPath(tester), '/children/$nour/results');
  });
}
