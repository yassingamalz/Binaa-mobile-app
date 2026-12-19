// BK-041: consent per child at the first guardian sign-in (A05), view and
// withdraw in A06; a child without consent cannot open child mode
// (FR-ID-09, NFR-PRIV-01). FICTIONAL accounts.
import 'package:benaa_app/src/app/routing/app_router.dart';
import 'package:benaa_app/src/features/auth/auth_models.dart';
import 'package:benaa_app/src/features/auth/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';

final _tablet = testDevices.firstWhere((d) => d.id == 'ipad11');

void main() {
  testWidgets('first guardian sign-in asks consent for the child without it; '
      'the placeholder text is marked as such', (tester) async {
    setDevice(tester, _tablet, Orientation.portrait);
    final h = await pumpIdentityApp(tester);
    await signInAs(tester, 'guardian@example.test');
    expect(find.byKey(const Key('consentScreen')), findsOneWidget);
    expect(
      find.text('Placeholder text – pending legal review'),
      findsOneWidget,
    );
    // Only the child without consent is asked.
    expect(find.byKey(const Key('consentCard_c-demo-0002')), findsOneWidget);
    expect(find.byKey(const Key('consentCard_c-demo-0001')), findsNothing);
    expect(find.text('Text version: 2027-01-placeholder'), findsOneWidget);

    await tapVisible(tester, find.byKey(const Key('consentAgree_c-demo-0002')));
    expect(find.byKey(const Key('consentGiven_c-demo-0002')), findsOneWidget);
    expect(h.repository.consentLog, [
      (childRef: 'c-demo-0002', given: true, version: '2027-01-placeholder'),
    ]);
    await tapVisible(tester, find.byKey(const Key('consentDone')));
    expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
  });

  testWidgets('a child without consent cannot be opened in child mode', (
    tester,
  ) async {
    setDevice(tester, _tablet, Orientation.landscape);
    final h = await pumpIdentityApp(tester);
    await signInAs(tester, 'guardian@example.test');
    await tester.tap(find.byKey(const Key('consentDone'))); // "Not now"
    await settle(tester);
    await tester.tap(find.byKey(const Key('pickerCard_skillBuilding')));
    await settle(tester);
    expect(find.text('Needs your consent'), findsOneWidget);

    await tapVisible(tester, find.byKey(const Key('child_c-demo-0002')));
    expect(find.byKey(const Key('consentScreen')), findsOneWidget);
    expect(h.container.read(sessionProvider).activeChild, isNull);

    // The session refuses it too, and so does the route guard.
    final controller = h.container.read(sessionProvider.notifier);
    expect(
      await controller.startChildMode(
        const LinkedChild(childRef: 'c-demo-0002', displayName: 'يوسف'),
        ChildModeOwner.guardian,
      ),
      isFalse,
    );
    h.container.read(routerProvider).go('/child/c-demo-0002/home');
    await settle(tester);
    expect(find.byKey(const Key('childHomeScreen')), findsNothing);
  });

  testWidgets('a child with consent opens child mode', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    final h = await pumpIdentityApp(tester);
    await signInAs(tester, 'guardian@example.test');
    await tapVisible(tester, find.byKey(const Key('consentDone')));
    await tester.tap(find.byKey(const Key('pickerCard_skillBuilding')));
    await settle(tester);
    await tapVisible(tester, find.byKey(const Key('child_c-demo-0001')));
    await chooseBoy(tester);
    expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
    expect(location(tester), '/child/c-demo-0001/home');
    expect(
      h.container.read(sessionProvider).activeChild?.childRef,
      'c-demo-0001',
    );
  });

  testWidgets('A06 shows consent per child and withdraws it', (tester) async {
    setDevice(tester, _tablet, Orientation.portrait);
    final h = await pumpIdentityApp(tester);
    await signInAs(tester, 'guardian@example.test');
    h.container.read(routerProvider).go('/settings');
    await settle(tester);
    expect(find.byKey(const Key('settingsScreen')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('withdrawConsent_c-demo-0001')),
      200,
    );
    expect(find.byKey(const Key('consentStatus_c-demo-0001')), findsOneWidget);
    expect(find.text('Consent given'), findsOneWidget);
    expect(find.text('No consent'), findsOneWidget);

    await tapVisible(
      tester,
      find.byKey(const Key('withdrawConsent_c-demo-0001')),
    );
    expect(find.byKey(const Key('withdrawConsentDialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('withdrawConsentConfirm')));
    await settle(tester);
    expect(find.text('Consent given'), findsNothing);
    expect(h.repository.consentLog.last.given, isFalse);
    expect(
      h.container
          .read(sessionProvider)
          .account!
          .guardianChildren
          .every((c) => c.consentGiven != true),
      isTrue,
    );
  });
}
