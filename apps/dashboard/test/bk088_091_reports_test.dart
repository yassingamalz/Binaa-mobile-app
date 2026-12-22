// BK-088: printable child report (FR-RP-02, FR-RP-05), admin usage report
// (FR-RP-04) and audit log viewer (FR-AD-06). BK-091: retention periods
// [Assumption – pending D7], dry run by default, deletion off until D7,
// export on request (NFR-PRIV-07).
import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_dashboard/src/backend/backend.dart';
import 'package:binaa_dashboard/src/backend/demo_backend.dart';
import 'package:binaa_dashboard/src/backend/models.dart';
import 'package:binaa_dashboard/src/reports/child_report.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';

const nour = DemoDashboardBackend.childNour;

void main() {
  group('backend', () {
    late DemoDashboardBackend backend;
    final to = DateTime.utc(2027, 3, 10);

    setUp(() async {
      backend = DemoDashboardBackend(now: () => testNow);
      await backend.signIn(DemoAccounts.admin, demoPassword);
    });

    test('usage report: counts only, admin only (FR-RP-04)', () async {
      final r = await backend.usageReport(
        from: to.subtract(const Duration(days: 29)),
        to: to,
      );
      expect(r.childrenActive, greaterThan(0));
      expect(r.assignmentsActive, greaterThan(0));
      expect(r.specialists, greaterThan(0));
      expect(
        () => backend.usageReport(
          from: to,
          to: to.subtract(const Duration(days: 1)),
        ),
        throwsA(isA<BackendException>()),
      );
      final specialist = DemoDashboardBackend(now: () => testNow);
      await specialist.signIn(DemoAccounts.specialist, demoPassword);
      expect(
        () => specialist.usageReport(from: to, to: to),
        throwsA(
          isA<BackendException>().having(
            (e) => e.kind,
            'kind',
            BackendErrorKind.notAllowed,
          ),
        ),
      );
    });

    test('audit log: newest first, prefix filter, paging (FR-AD-06)', () async {
      await backend.openChildProfile(
        nour,
        purpose: const AccessPurpose(ClinicalReadPurpose.caseReview),
      );
      final rows = await backend.auditLogPage(const AuditQuery());
      expect(rows, isNotEmpty);
      for (var i = 1; i < rows.length; i++) {
        expect(rows[i].id, lessThan(rows[i - 1].id));
      }
      final signIns = await backend.auditLogPage(
        const AuditQuery(actionPrefix: 'auth.'),
      );
      expect(signIns, isNotEmpty);
      expect(signIns.every((r) => r.action.startsWith('auth.')), isTrue);
      final page = await backend.auditLogPage(const AuditQuery(limit: 1));
      final older = await backend.auditLogPage(
        const AuditQuery(limit: 1).olderThan(page.single.id),
      );
      expect(older.single.id, lessThan(page.single.id));
      expect(
        () => backend.auditLogPage(const AuditQuery(actionPrefix: 'auth%')),
        throwsA(isA<BackendException>()),
      );
    });

    test('retention: proposals, center values, dry run, no deletion', () async {
      final p = await backend.retentionPolicy();
      expect(p.deletionEnabled, isFalse);
      expect(p.days[RetentionDataType.exportFiles], 7);
      final saved = await backend.updateRetentionPolicy({
        RetentionDataType.auditLog: 400,
      });
      expect(saved.days[RetentionDataType.auditLog], 400);
      expect(saved.overridden, {RetentionDataType.auditLog});
      expect(
        () => backend.updateRetentionPolicy({RetentionDataType.auditLog: 0}),
        throwsA(isA<BackendException>()),
      );
      final run = await backend.runRetention();
      expect(run.dryRun, isTrue);
      expect(run.items.length, RetentionDataType.values.length);
      expect(
        () => backend.runRetention(dryRun: false),
        throwsA(
          isA<BackendException>().having(
            (e) => e.kind,
            'kind',
            BackendErrorKind.notAllowed,
          ),
        ),
      );
      expect(
        backend.auditLog.map((e) => e.action),
        contains('retention.dry_run'),
      );
    });

    test('export on request is audited and holds only the child', () async {
      final e = await backend.exportChildData(nour);
      expect(e.json, contains(nour));
      expect(e.json, isNot(contains(DemoDashboardBackend.childSalma)));
      expect(e.fileName, isNot(contains('نور')));
      expect(e.expiresAt.difference(e.exportedAt).inDays, 7);
      expect(
        backend.auditLog
            .where((a) => a.action == 'data.exported')
            .single
            .childId,
        nour,
      );
    });
  });

  group('printable report (FR-RP-02)', () {
    test('HTML: notice, no total row, direction per language', () async {
      await initializeDateFormatting();
      final backend = DemoDashboardBackend(now: () => testNow);
      await backend.signIn(DemoAccounts.specialist, demoPassword);
      final results = await backend.childResults(
        nour,
        from: DateTime.utc(2027, 1, 18),
        to: DateTime.utc(2027, 3, 10),
      );
      final data = ChildReportData.from(
        childName: 'نور',
        author: 'ليلى سامي',
        generatedAt: testNow,
        results: results,
        releases: await backend.releases(nour),
      );
      for (final code in ['ar', 'en']) {
        final l = lookupAppLocalizations(Locale(code));
        final html = childReportHtml(
          data,
          l,
          languageCode: code,
          tokens: BinaaTokens.standard,
        );
        expect(html, contains('dir="${code == 'ar' ? 'rtl' : 'ltr'}"'));
        expect(html, contains(l.dashResultsNotice));
        expect(html, contains(l.dashReportFooter));
        expect(html, contains('ليلى سامي'));
        // One table row per skill row and the header: no total row.
        expect('<tr>'.allMatches(html).length, results.skills.length + 1);
        expect(html, isNot(contains('#')), reason: 'no colour literals');
      }
    });

    testWidgets('W07 opens the report; it shows notice and author', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        signInAs: DemoAccounts.specialist,
        location: '/children/$nour/results',
        locale: const Locale('en'),
      );
      await tester.tap(find.byKey(const Key('resultsReport')));
      await tester.pumpAndSettle();
      expect(currentPath(tester), '/children/$nour/report');
      expect(find.byKey(const Key('reportNotice')), findsOneWidget);
      expect(find.textContaining('ليلى سامي'), findsWidgets);
      await tester.tap(find.byKey(const Key('reportPrint')));
      await tester.pumpAndSettle();
      // Outside a browser the page says where printing works.
      expect(
        find.text(
          lookupAppLocalizations(const Locale('en')).dashReportPrintUnavailable,
        ),
        findsOneWidget,
      );
    });

    testWidgets('an admin-only account cannot open the report route', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        signInAs: DemoAccounts.admin,
        location: '/children/$nour/report',
      );
      expect(currentPath(tester), '/admin/users');
    });
  });

  group('admin screens', () {
    testWidgets('usage, audit and data tabs for an admin', (tester) async {
      await pumpDashboard(
        tester,
        signInAs: DemoAccounts.admin,
        location: '/admin/reports',
        locale: const Locale('en'),
      );
      final l = lookupAppLocalizations(const Locale('en'));
      expect(find.byKey(const Key('usageNotice')), findsOneWidget);
      expect(find.byKey(const Key('usage_childrenActive')), findsOneWidget);

      await tester.tap(find.text(l.dashTabAudit).first);
      await tester.pumpAndSettle();
      expect(currentPath(tester), '/admin/reports/audit');
      expect(find.byKey(const Key('auditTable')), findsOneWidget);

      await tester.tap(find.text(l.dashTabData).first);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('retentionPending')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('retentionDryRun')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('retentionDryRun')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('retentionRunDone')), findsOneWidget);

      await tester.enterText(find.byKey(const Key('retention_auditLog')), '0');
      await tester.ensureVisible(find.byKey(const Key('retentionSave')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('retentionSave')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('retentionInvalid')), findsOneWidget);
    });

    testWidgets('export a child from the data tab', (tester) async {
      await pumpDashboard(
        tester,
        signInAs: DemoAccounts.admin,
        location: '/admin/reports/data',
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('exportAction')),
        300,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('dataRetention')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.byKey(const Key('exportChild')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('exportChild_$nour')).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('exportAction')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('exportReady')), findsOneWidget);
    });

    testWidgets('specialists see no reports menu and are sent home', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        signInAs: DemoAccounts.specialist,
        location: '/admin/reports',
      );
      expect(find.byKey(const Key('menu_reports')), findsNothing);
      expect(currentPath(tester), '/home');
    });
  });

  group('W07 center sessions (BK-078 dashboard part)', () {
    test('center sessions count adult-assisted answers as assisted', () async {
      final backend = DemoDashboardBackend(now: () => testNow);
      await backend.signIn(DemoAccounts.specialist, demoPassword);
      final results = await backend.childResults(
        nour,
        from: DateTime.utc(2027, 1, 4),
        to: DateTime.utc(2027, 3, 10),
      );
      final center = results.skills.firstWhere(
        (r) =>
            r.context == PlayContext.centerSession &&
            r.role == SkillRole.primary,
      );
      final sessions = await backend.resultSessions(
        nour,
        skillId: center.skillId,
        from: DateTime.utc(2027, 1, 4),
        to: DateTime.utc(2027, 3, 10),
        context: PlayContext.centerSession,
      );
      expect(sessions, isNotEmpty);
      expect(sessions.every((s) => s.centerSession), isTrue);
      final helped = sessions.firstWhere((s) => s.adultAssisted > 0);
      final trials = await backend.sessionTrials(nour, helped.id);
      final adult = trials.where((t) => t.adultAssisted).toList();
      expect(adult, hasLength(helped.adultAssisted));
      expect(adult.every((t) => t.assisted && !t.independent), isTrue);
    });

    testWidgets('session list tags center sessions; trials mark adult help', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        signInAs: DemoAccounts.specialist,
        location: '/children/$nour/results',
        locale: const Locale('en'),
      );
      final l = lookupAppLocalizations(const Locale('en'));
      final open = find.byWidgetPredicate((w) {
        final k = w.key;
        return k is ValueKey<String> &&
            k.value.startsWith('sessions_') &&
            k.value.endsWith('_center_session');
      });
      await tester.ensureVisible(open.first);
      await tester.pumpAndSettle();
      await tester.tap(open.first);
      await tester.pumpAndSettle();
      expect(find.text(l.dashTagCenterSession), findsWidgets);
      final helped = find.textContaining(l.dashSessionAdultHelped(1));
      expect(helped, findsWidgets);
      await tester.tap(helped.first);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('trialsTable')), findsOneWidget);
      expect(find.text(l.dashHelpAdult), findsWidgets);
    });
  });
}
