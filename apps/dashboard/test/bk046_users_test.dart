// BK-046: W08 accounts and invitations (FR-ID-01, FR-ID-04, FR-ID-05,
// D22): single-use expiring invitations, role editing, deactivation.
import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_dashboard/src/backend/backend.dart';
import 'package:binaa_dashboard/src/backend/demo_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';

String tokenOf(WidgetTester tester) {
  final link = tester
      .widget<SelectableText>(find.byKey(const Key('inviteLink')))
      .data!;
  expect(link, contains('/#/invite/'));
  return link.split('/invite/').last;
}

Future<void> acceptViaPage(
  WidgetTester tester, {
  required String email,
  String name = 'أخصائي جديد',
  String password = 'pass-word-1',
}) async {
  await tester.enterText(find.byKey(const Key('inviteName')), name);
  await tester.enterText(find.byKey(const Key('inviteEmail')), email);
  await tester.enterText(find.byKey(const Key('invitePassword')), password);
  await tester.tap(find.byKey(const Key('inviteAccept')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('W08 lists accounts with roles and pending invitations', (
    tester,
  ) async {
    await pumpDashboard(
      tester,
      signInAs: DemoAccounts.admin,
      locale: const Locale('en'),
    );
    expect(
      find.byKey(const Key('account_${DemoDashboardBackend.leadId}')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('account_${DemoDashboardBackend.specialistId}')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('invitation_inv-seed-1')), findsOneWidget);
    expect(find.byKey(const Key('invitation_inv-seed-2')), findsOneWidget);
    expect(find.text('new.specialist@example.test'), findsOneWidget);
  });

  testWidgets('invite, then accept once through the link', (tester) async {
    final backend = await pumpDashboard(tester, signInAs: DemoAccounts.admin);
    await tester.tap(find.byKey(const Key('inviteButton')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('inviteEmailField')),
      'not-an-email',
    );
    await tester.tap(find.byKey(const Key('inviteSubmit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('inviteLinkDialog')), findsNothing);
    await tester.enterText(
      find.byKey(const Key('inviteEmailField')),
      'Hana.Test@Example.test',
    );
    await tester.tap(find.byKey(const Key('inviteRole_specialist')));
    await tester.tap(find.byKey(const Key('inviteSubmit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('inviteLinkDialog')), findsOneWidget);
    final token = tokenOf(tester);
    expect(token.length, 64);
    expect(
      backend.auditLog.map((e) => e.action),
      contains('invitation.created'),
    );
    await tester.tap(find.byKey(const Key('inviteLinkClose')));
    await tester.pumpAndSettle();

    // The invited person opens the link (signed out).
    await tester.tap(find.byKey(const Key('signOut')));
    await tester.pumpAndSettle();
    await pumpDashboard(tester, backend: backend, location: '/invite/$token');
    // Parents can open the same invitation in the app (BK-040).
    expect(find.byKey(const Key('inviteOpenApp')), findsOneWidget);
    await acceptViaPage(tester, email: 'other@example.test');
    expect(
      find.byKey(const Key('inviteError')),
      findsOneWidget,
      reason: 'email mismatch',
    );
    await acceptViaPage(tester, email: 'hana.test@example.test');
    expect(currentPath(tester), '/home');
    expect(find.byKey(const Key('menu_users')), findsNothing);

    // Second use of the same link is refused.
    await backend.signOut();
    await pumpDashboard(tester, backend: backend, location: '/invite/$token');
    await acceptViaPage(tester, email: 'hana.test@example.test');
    expect(find.byKey(const Key('inviteError')), findsOneWidget);
    expect(currentPath(tester), startsWith('/invite/'));
  });

  test('expired, cancelled and resent invitations', () async {
    var now = testNow;
    final backend = DemoDashboardBackend(now: () => now);
    await backend.signIn(DemoAccounts.admin, demoPassword);
    final t1 = await backend.createInvitation(
      'a.one@example.test',
      AppRole.specialist,
    );
    await backend.signOut();
    now = now.add(const Duration(hours: 73));
    await expectLater(
      backend.acceptInvitation(
        token: t1.token,
        email: 'a.one@example.test',
        password: 'long-pass',
        displayName: 'A',
      ),
      throwsA(
        isA<BackendException>().having(
          (e) => e.kind,
          'kind',
          BackendErrorKind.invitationExpired,
        ),
      ),
    );
    await backend.signIn(DemoAccounts.admin, demoPassword);
    final t2 = await backend.resendInvitation(t1.invitationId);
    expect(t2.token, isNot(t1.token));
    final t3 = await backend.createInvitation(
      'b.two@example.test',
      AppRole.guardian,
    );
    await backend.cancelInvitation(t3.invitationId);
    await backend.signOut();
    await expectLater(
      backend.acceptInvitation(
        token: t3.token,
        email: 'b.two@example.test',
        password: 'long-pass',
        displayName: 'B',
      ),
      throwsA(
        isA<BackendException>().having(
          (e) => e.kind,
          'kind',
          BackendErrorKind.invitationExpired,
        ),
      ),
    );
    await expectLater(
      backend.acceptInvitation(
        token: 'nope',
        email: 'b.two@example.test',
        password: 'long-pass',
        displayName: 'B',
      ),
      throwsA(
        isA<BackendException>().having(
          (e) => e.kind,
          'kind',
          BackendErrorKind.invitationNotFound,
        ),
      ),
    );
    final user = await backend.acceptInvitation(
      token: t2.token,
      email: 'a.one@example.test',
      password: 'long-pass',
      displayName: 'A',
    );
    expect(user!.roles, {AppRole.specialist});
  });

  testWidgets('a guardian invitation ends with the app notice', (tester) async {
    final backend = DemoDashboardBackend(now: () => testNow);
    await backend.signIn(DemoAccounts.admin, demoPassword);
    final t = await backend.createInvitation(
      'parent.new@example.test',
      AppRole.guardian,
    );
    await backend.signOut();
    await pumpDashboard(
      tester,
      backend: backend,
      location: '/invite/${t.token}',
    );
    await acceptViaPage(tester, email: 'parent.new@example.test');
    expect(find.byKey(const Key('inviteGuardianDone')), findsOneWidget);
    expect(await backend.restoreSession(), isNull);
  });

  testWidgets('expired seed invitation shows the expired message', (
    tester,
  ) async {
    await pumpDashboard(
      tester,
      location: '/invite/seed-token-expired',
      locale: const Locale('en'),
    );
    await acceptViaPage(tester, email: 'parent.late@example.test');
    expect(find.byKey(const Key('inviteError')), findsOneWidget);
  });

  testWidgets('admin gives a specialist the admin role too (FR-ID-04)', (
    tester,
  ) async {
    final backend = await pumpDashboard(tester, signInAs: DemoAccounts.admin);
    const id = DemoDashboardBackend.specialistId;
    await tester.tap(find.byKey(const Key('roles_$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('roleBox_admin')));
    await tester.tap(find.byKey(const Key('rolesSave')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('rolesDialog')), findsNothing);
    final account = (await backend.listAccounts()).firstWhere(
      (a) => a.userId == id,
    );
    expect(account.roles, {AppRole.specialist, AppRole.admin});
    expect(
      backend.auditLog.map((e) => e.action),
      contains('account.roles_changed'),
    );
  });

  testWidgets('an admin cannot remove their own admin role', (tester) async {
    await pumpDashboard(tester, signInAs: DemoAccounts.admin);
    const id = DemoDashboardBackend.adminId;
    await tester.tap(find.byKey(const Key('roles_$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('roleBox_admin')));
    await tester.tap(find.byKey(const Key('roleBox_specialist')));
    await tester.tap(find.byKey(const Key('rolesSave')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('rolesError')), findsOneWidget);
  });

  testWidgets('deactivated account can no longer sign in', (tester) async {
    final backend = await pumpDashboard(tester, signInAs: DemoAccounts.admin);
    const id = DemoDashboardBackend.specialistId;
    await tester.tap(find.byKey(const Key('deactivate_$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmAction')));
    await tester.pumpAndSettle();
    expect(
      backend.auditLog.map((e) => e.action),
      contains('account.deactivated'),
    );
    await backend.signOut();
    await expectLater(
      backend.signIn(DemoAccounts.specialist, demoPassword),
      throwsA(isA<BackendException>()),
    );
  });
}
