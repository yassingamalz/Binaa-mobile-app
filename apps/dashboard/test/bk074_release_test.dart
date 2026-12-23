// BK-074: control actions and release to parents (FR-MON-06 – FR-MON-09,
// FR-PA-05, D26). "Parents" here is the demo stand-in of what the parent
// app reads after its next sync (`guardianReleases`); P03/P04 are BK-077.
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

void main() {
  testWidgets('release a skill summary, then revoke it', (tester) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour',
      locale: const Locale('en'),
    );
    await _tap(tester, const Key('tab_releases'));
    expect(
      find.text('Nothing has been shared with parents yet.'),
      findsOneWidget,
    );
    await _tap(tester, const Key('newRelease'));
    final confirm = tester.widget<ButtonStyleButton>(
      find.byKey(const Key('releaseConfirm')),
    );
    expect(confirm.enabled, isFalse, reason: 'skill and text required');
    await _tap(tester, const Key('releaseSkill'));
    await tester.tap(find.text('Visual discrimination').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('releaseAr')),
      'يميّز نور الأشكال المختلفة بثقة أكبر.',
    );
    await tester.enterText(
      find.byKey(const Key('releaseEn')),
      'Nour picks out different shapes more confidently.',
    );
    await tester.pumpAndSettle();
    await _tap(tester, const Key('releaseConfirm'));

    final visible = backend.guardianReleases(nour);
    expect(visible, hasLength(1));
    expect(visible.single.kind, ReleaseKind.skillSummary);
    expect(visible.single.skillId, 'VIS.DSC');
    final id = visible.single.id;
    expect(find.byKey(Key('release_$id')), findsOneWidget);

    await _tap(tester, Key('revoke_$id'));
    await tester.tap(find.text('Withdraw').last);
    await tester.pumpAndSettle();
    expect(backend.guardianReleases(nour), isEmpty);
    expect(
      tester
          .widget<Text>(
            find.descendant(
              of: find.byKey(Key('releaseState_$id')),
              matching: find.byType(Text),
            ),
          )
          .data,
      'Withdrawn',
    );
    final actions = backend.auditLog.map((e) => e.action);
    expect(
      actions,
      containsAll(<String>['release.created', 'release.revoked']),
    );
  });

  testWidgets('a releasable observation can be shared', (tester) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour',
      locale: const Locale('en'),
    );
    await _tap(tester, const Key('tab_observations'));
    // A private observation offers no release (checked in the backend
    // test below); a releasable one does.
    await _tap(tester, const Key('observationMenu_obs-2'));
    await tester.tap(find.byKey(const Key('menuRelease')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('releaseEn')),
      'Nour waited for his turn during the group game.',
    );
    await tester.pumpAndSettle();
    await _tap(tester, const Key('releaseConfirm'));
    final visible = backend.guardianReleases(nour);
    expect(visible.single.kind, ReleaseKind.observation);
    expect(visible.single.observationId, 'obs-2');
    expect(find.byKey(const Key('released_obs-2')), findsOneWidget);
  });

  testWidgets('difficulty lock from W04 is audited and reaches the device', (
    tester,
  ) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/children/$nour/plan',
      locale: const Locale('en'),
    );
    await _tap(tester, const Key('assignmentMenu_asg-nour-2'));
    await tester.tap(find.byKey(const Key('menuEdit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('assignPanel')), findsOneWidget);
    await _tap(tester, const Key('assignLock'));
    await tester.tap(find.byKey(const Key('assignSave')));
    await tester.pumpAndSettle();
    final device = backend
        .deviceAssignments(nour, PlayContext.centerSession)
        .firstWhere((d) => d.assignmentId == 'asg-nour-2');
    expect(device.difficultyLocked, isTrue);
    expect(
      backend.auditLog.map((e) => e.action),
      contains('assignment.difficulty_locked'),
    );
  });

  test('backend refuses unsafe releases', () async {
    final backend = DemoDashboardBackend(now: () => testNow);
    await backend.signIn(DemoAccounts.specialist, demoPassword);
    Matcher kind(BackendErrorKind k) =>
        throwsA(isA<BackendException>().having((e) => e.kind, 'kind', k));
    await expectLater(
      backend.release(
        nour,
        const ReleaseDraft(
          kind: ReleaseKind.observation,
          text: BiText(en: 'x'),
          observationId: 'obs-1',
        ),
      ),
      kind(BackendErrorKind.invalidInput),
      reason: 'private observations are never released (D26)',
    );
    await expectLater(
      backend.release(
        nour,
        const ReleaseDraft(
          kind: ReleaseKind.skillSummary,
          text: BiText(),
          skillId: 'VIS.DSC',
        ),
      ),
      kind(BackendErrorKind.invalidInput),
      reason: 'empty text',
    );
    await expectLater(
      backend.release(
        DemoDashboardBackend.childMariam,
        const ReleaseDraft(
          kind: ReleaseKind.recommendation,
          text: BiText(en: 'x'),
        ),
      ),
      kind(BackendErrorKind.notAllowed),
    );
  });
}
