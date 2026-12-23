// BK-062: W10 content review and publish (FR-AD-04, FR-LIB-07, FR-LIB-09,
// docs/18 §2 – §4). Approval is a specialist act, publishing an admin act;
// TTS audio or incomplete asset notes block both.
import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_dashboard/src/backend/backend.dart';
import 'package:binaa_dashboard/src/backend/demo_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';

/// The list holds every activity: rows are built while scrolling.
Future<void> _scrollTo(WidgetTester tester, Key key) async {
  await tester.scrollUntilVisible(
    find.byKey(key),
    400,
    scrollable: find.descendant(
      of: find.byKey(const Key('contentList')),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, String key) async {
  await _scrollTo(tester, Key('content_$key'));
  await tester.tap(find.byKey(Key('content_$key')));
  await tester.pumpAndSettle();
}

Future<void> _check(WidgetTester tester, String section, String label) async {
  final row = find.byKey(Key('check_$section'));
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: row, matching: find.text(label)));
  await tester.pumpAndSettle();
}

bool _enabled(WidgetTester tester, String key) =>
    tester.widget<ButtonStyleButton>(find.byKey(Key(key))).enabled;

Matcher _kind(BackendErrorKind k) =>
    throwsA(isA<BackendException>().having((e) => e.kind, 'kind', k));

void main() {
  testWidgets('a specialist approves with the full checklist', (tester) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/content',
      locale: const Locale('en'),
    );
    expect(find.byKey(const Key('contentList')), findsOneWidget);
    await _scrollTo(tester, const Key('blocker_ACT-EMOTION_FACE-0001@2_tts'));
    expect(
      find.byKey(const Key('blocker_ACT-EMOTION_FACE-0001@2_tts')),
      findsOneWidget,
    );
    await _open(tester, 'ACT-MATCH_SHAPE-0001@2');
    expect(find.byKey(const Key('reviewDialog')), findsOneWidget);
    expect(find.byKey(const Key('publish')), findsNothing);
    expect(_enabled(tester, 'approve'), isFalse);
    for (final s in ['a', 'b', 'c', 'd', 'e', 'f', 'g']) {
      await _check(tester, s, 'Yes');
    }
    // AI-generated content also needs section H.
    expect(_enabled(tester, 'approve'), isFalse);
    await _check(tester, 'h', 'Yes');
    expect(_enabled(tester, 'approve'), isTrue);
    await _check(tester, 'c', 'No');
    expect(_enabled(tester, 'approve'), isFalse);
    await _check(tester, 'c', 'N/A');
    expect(_enabled(tester, 'approve'), isTrue);
    await tester.tap(find.byKey(const Key('approve')));
    await tester.pumpAndSettle();
    final v = (await backend.contentVersions()).firstWhere(
      (v) => v.activity.key == 'ACT-MATCH_SHAPE-0001@2',
    );
    expect(v.status, ReviewStatus.approved);
    expect(v.approvedByName, isNotNull);
    expect(
      backend.auditLog.map((e) => e.action),
      contains('content.status_changed'),
    );
    final history = await backend.contentHistory('ACT-MATCH_SHAPE-0001', 2);
    expect(history.last.to, ReviewStatus.approved);
  });

  testWidgets('request changes needs a comment; staging preview opens', (
    tester,
  ) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/content',
      locale: const Locale('en'),
    );
    await _open(tester, 'ACT-MATCH_SHAPE-0001@2');
    await tester.tap(find.byKey(const Key('reviewPreview')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('previewDialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('previewClose')));
    await tester.pumpAndSettle();

    expect(_enabled(tester, 'requestChanges'), isFalse);
    await tester.enterText(
      find.byKey(const Key('reviewComment')),
      'The second card is too similar to the first.',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('requestChanges')));
    await tester.pumpAndSettle();
    final history = await backend.contentHistory('ACT-MATCH_SHAPE-0001', 2);
    expect(history.last.to, ReviewStatus.changesRequested);
    expect(history.last.comment, contains('too similar'));
  });

  testWidgets('an admin publishes an approved version, then it is in W05', (
    tester,
  ) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.admin,
      location: '/content',
      locale: const Locale('en'),
    );
    await tester.tap(find.byKey(const Key('status_approved')));
    await tester.pumpAndSettle();
    await _open(tester, 'ACT-SORT_COLOR-0001@2');
    expect(find.byKey(const Key('approve')), findsNothing);
    await tester.tap(find.byKey(const Key('publish')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish').last);
    await tester.pumpAndSettle();
    expect(
      backend.auditLog.map((e) => e.action),
      contains('content.published'),
    );
    final lib = await backend.library();
    expect(lib.map((a) => a.key), contains('ACT-SORT_COLOR-0001@2'));
  });

  test('rules: roles, blockers and checklist', () async {
    final backend = DemoDashboardBackend(now: () => testNow);
    await backend.signIn(DemoAccounts.admin, demoPassword);
    const all = {
      ChecklistSection.a: ChecklistResult.pass,
      ChecklistSection.b: ChecklistResult.pass,
      ChecklistSection.c: ChecklistResult.pass,
      ChecklistSection.d: ChecklistResult.pass,
      ChecklistSection.e: ChecklistResult.pass,
      ChecklistSection.f: ChecklistResult.pass,
      ChecklistSection.g: ChecklistResult.pass,
      ChecklistSection.h: ChecklistResult.pass,
    };
    // Clinical approval is never an admin act alone.
    await expectLater(
      backend.reviewContent(
        'ACT-MATCH_SHAPE-0001',
        2,
        ReviewStatus.approved,
        checklist: all,
      ),
      _kind(BackendErrorKind.notAllowed),
    );
    await backend.signOut();
    await backend.signIn(DemoAccounts.specialist, demoPassword);
    // TTS audio blocks approval (docs/18 §2.1).
    await expectLater(
      backend.reviewContent(
        'ACT-EMOTION_FACE-0001',
        2,
        ReviewStatus.approved,
        checklist: all,
      ),
      _kind(BackendErrorKind.publishBlocked),
    );
    // A specialist cannot publish.
    await expectLater(
      backend.reviewContent('ACT-SORT_COLOR-0001', 2, ReviewStatus.published),
      _kind(BackendErrorKind.notAllowed),
    );
    // Incomplete checklist.
    await expectLater(
      backend.reviewContent(
        'ACT-MATCH_SHAPE-0001',
        2,
        ReviewStatus.approved,
        checklist: {...all}..remove(ChecklistSection.h),
      ),
      _kind(BackendErrorKind.invalidInput),
    );
    // A draft cannot jump to published.
    await expectLater(
      backend.reviewContent('ACT-RULE_SWITCH-0001', 1, ReviewStatus.approved),
      _kind(BackendErrorKind.invalidInput),
    );
  });
}
