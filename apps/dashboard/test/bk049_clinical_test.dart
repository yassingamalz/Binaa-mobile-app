// BK-049: W03 assessments, observations and staff-only suggestions
// (FR-CP-05, FR-CP-07, FR-CP-08, D19, D26, D32).
import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_dashboard/src/backend/backend.dart';
import 'package:benaa_dashboard/src/backend/demo_backend.dart';
import 'package:benaa_dashboard/src/backend/models.dart';
import 'package:benaa_dashboard/src/widgets/labels.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';

const nour = DemoDashboardBackend.childNour;
const mariam = DemoDashboardBackend.childMariam;

Future<void> _tab(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(Key('tab_$name')));
  await tester.pumpAndSettle();
}

Matcher _kind(BackendErrorKind k) =>
    throwsA(isA<BackendException>().having((e) => e.kind, 'kind', k));

void main() {
  testWidgets('assessments: list and add (specialist entry, audited)', (
    tester,
  ) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour',
      locale: const Locale('en'),
    );
    await _tab(tester, 'assessments');
    expect(find.byKey(const Key('assessment_as-1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('addAssessment')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('assessmentType')),
      'Visual discrimination check',
    );
    await tester.enterText(
      find.byKey(const Key('assessmentSummary')),
      'Matches shapes with light support.',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('assessmentSave')));
    await tester.pumpAndSettle();
    expect(find.text('Visual discrimination check'), findsOneWidget);
    expect(
      backend.auditLog.map((e) => e.action),
      contains('assessment.created'),
    );
  });

  testWidgets('observations: private or releasable, audited', (tester) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour',
      locale: const Locale('en'),
    );
    await _tab(tester, 'observations');
    expect(find.byKey(const Key('observation_obs-1')), findsOneWidget);
    expect(find.byKey(const Key('observation_obs-2')), findsOneWidget);
    await tester.tap(find.byKey(const Key('addObservation')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('observationBody')),
      'Calm during the session, asked for a break once.',
    );
    await tester.pumpAndSettle();
    // Private by default (D26).
    await tester.tap(find.byKey(const Key('observationSave')));
    await tester.pumpAndSettle();
    final list = await backend.observations(nour);
    final added = list.firstWhere((o) => o.body.startsWith('Calm during'));
    expect(added.visibility, ObservationVisibility.private);
    expect(
      backend.auditLog.map((e) => e.action),
      contains('observation.created'),
    );

    await tester.tap(find.byKey(const Key('observationMenu_obs-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menuVisibility')));
    await tester.pumpAndSettle();
    final obs1 = (await backend.observations(nour))
        .firstWhere((o) => o.id == 'obs-1');
    expect(obs1.visibility, ObservationVisibility.releasable);
    expect(
      backend.auditLog.map((e) => e.action),
      contains('observation.visibility_changed'),
    );
    // Nothing is visible to guardians before a release.
    expect(backend.guardianReleases(nour), isEmpty);
  });

  testWidgets('suggestions are staff-only and can be dismissed', (
    tester,
  ) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour',
      locale: const Locale('en'),
    );
    await _tab(tester, 'suggestions');
    expect(find.byKey(const Key('suggestion_sg-1')), findsOneWidget);
    expect(find.byKey(const Key('suggestion_sg-2')), findsOneWidget);
    expect(find.text('Staff only'), findsNWidgets(2));
    await tester.tap(find.byKey(const Key('dismiss_sg-2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('suggestion_sg-2')), findsNothing);
    expect(
      backend.auditLog.map((e) => e.action),
      contains('suggestion.dismissed'),
    );
  });

  for (final locale in ['ar', 'en']) {
    test('suggestion wording avoids the banned terms ($locale)', () async {
      final l = await AppLocalizations.delegate.load(Locale(locale));
      final texts = [
        for (final kind in SuggestionKind.values)
          suggestionText(
            l,
            StaffSuggestion(
              id: 's',
              kind: kind,
              skillId: 'VIS.DSC',
              days: 5,
              computedAt: testNow,
            ),
          ),
        l.dashItemCriteriaMet,
        l.dashItemCriteriaMetDetail('VIS.DSC'),
        l.dashItemNewResults,
        l.dashGoalReadyForReview,
        l.dashTabSuggestions,
        l.dashMetricIndependent,
        l.dashMetricWithHints,
      ];
      for (final t in texts) {
        for (final banned in bannedTerms) {
          expect(
            t.toLowerCase().contains(banned),
            isFalse,
            reason: '"$t" contains "$banned"',
          );
        }
      }
    });
  }

  test('access: unassigned specialist, guardian and admin', () async {
    final backend = DemoDashboardBackend(now: () => testNow);
    await backend.signIn(DemoAccounts.specialist, demoPassword);
    await expectLater(
      backend.suggestions(mariam),
      _kind(BackendErrorKind.notAllowed),
    );
    await expectLater(
      backend.observations(mariam),
      _kind(BackendErrorKind.notAllowed),
    );

    // A guardian account never reads staff-only data.
    backend.debugActAs(DemoDashboardBackend.guardianId);
    for (final call in [
      () => backend.suggestions(nour),
      () => backend.observations(nour),
      () => backend.assessments(nour),
      () => backend.releases(nour),
    ]) {
      await expectLater(call(), _kind(BackendErrorKind.notAllowed));
    }
    await expectLater(
      backend.addObservation(
        nour,
        observedOn: testNow,
        context: ObservationContext.home,
        visibility: ObservationVisibility.private,
        body: 'x',
      ),
      _kind(BackendErrorKind.notAllowed),
    );

    // An admin reads only after a purpose-logged open (D32) and never
    // writes.
    backend.debugActAs(DemoDashboardBackend.adminId);
    await expectLater(
      backend.suggestions(nour),
      _kind(BackendErrorKind.notAllowed),
    );
    await backend.openChildProfile(
      nour,
      purpose: const AccessPurpose(ClinicalReadPurpose.caseReview),
    );
    expect(await backend.suggestions(nour), isNotEmpty);
    await expectLater(
      backend.dismissSuggestion(nour, 'sg-1'),
      _kind(BackendErrorKind.notAllowed),
    );
  });

  testWidgets('admin sees the tabs read-only after naming a purpose', (
    tester,
  ) async {
    final backend = DemoDashboardBackend(now: () => testNow);
    await backend.signIn(DemoAccounts.admin, demoPassword);
    await backend.openChildProfile(
      nour,
      purpose: const AccessPurpose(ClinicalReadPurpose.caseReview),
    );
    await pumpDashboard(tester, backend: backend, location: '/children/$nour');
    await tester.tap(find.byKey(const Key('purpose_case_review')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('purposeOpen')));
    await tester.pumpAndSettle();
    await _tab(tester, 'suggestions');
    expect(find.byKey(const Key('suggestion_sg-1')), findsOneWidget);
    expect(find.byKey(const Key('dismiss_sg-1')), findsNothing);
    await _tab(tester, 'observations');
    expect(find.byKey(const Key('addObservation')), findsNothing);
  });
}
