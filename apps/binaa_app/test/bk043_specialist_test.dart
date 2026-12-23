// BK-043: specialist PIN (S01) and fast child switching (FR-ID-08,
// FR-CS-01, NFR-SEC-06; D11, D42). FICTIONAL accounts.
import 'package:binaa_app/src/app/providers.dart';
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/choice/child_gender.dart';
import 'package:binaa_app/src/features/auth/auth_models.dart';
import 'package:binaa_app/src/features/auth/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';

final _tablet = testDevices.firstWhere((d) => d.id == 'ipad11');

Future<void> _pin(WidgetTester tester, String pin) async {
  await typeDigits(tester, pin);
  await tester.tap(find.byKey(const Key('keypad_ok')).last);
  await settle(tester);
}

void main() {
  testWidgets('first time: the specialist sets a PIN (twice), then sees only '
      'the assigned children', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpIdentityApp(tester);
    await signInAs(tester, 'specialist@example.test');
    expect(find.byKey(const Key('specialistScreen')), findsOneWidget);

    // No PIN yet on the server: the screen says so at once (BK-150).
    expect(find.text('Set your PIN'), findsWidgets);
    expect(find.text('Enter your specialist PIN.'), findsNothing);
    await _pin(tester, '1111');
    expect(
      find.text('Use 4 to 8 digits, not the same digit repeated.'),
      findsOneWidget,
    );
    await _pin(tester, '4826');
    await _pin(tester, '4827');
    expect(find.text('The PINs do not match. Start again.'), findsOneWidget);
    await _pin(tester, '4826');
    await _pin(tester, '4826');

    expect(find.text('Choose the child'), findsOneWidget);
    for (final ref in ['c-demo-0001', 'c-demo-0003', 'c-demo-0004']) {
      expect(find.byKey(Key('child_$ref')), findsOneWidget);
    }
    expect(find.byKey(const Key('child_c-demo-0002')), findsNothing);
  });

  testWidgets('wrong PIN counts down and locks after 5 tries (D42)', (
    tester,
  ) async {
    setDevice(tester, _tablet, Orientation.landscape);
    final h = IdentityHarness();
    h.repository.presetPin('u-specialist-1', '5937');
    await pumpIdentityApp(tester, harness: h);
    await signInAs(tester, 'specialist@example.test');
    await _pin(tester, '0001');
    expect(find.text('Wrong PIN. Tries left: 4'), findsOneWidget);
    for (var i = 2; i <= 5; i++) {
      await _pin(tester, '000$i');
    }
    expect(find.byKey(const Key('pinResetButton')), findsOneWidget);
    await _pin(tester, '5937');
    expect(find.text('Choose the child'), findsNothing);

    // A locked PIN is replaced after the account password.
    await tapVisible(tester, find.byKey(const Key('pinResetButton')));
    await tester.enterText(
      find.byKey(const Key('pinResetPasswordField')),
      'binaa-demo',
    );
    await tapVisible(tester, find.byKey(const Key('pinResetConfirm')));
    await _pin(tester, '2468');
    await _pin(tester, '2468');
    expect(find.text('Choose the child'), findsOneWidget);
  });

  testWidgets('switching child clears the previous child\'s state; the exit '
      'from child mode asks for the PIN', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    final h = IdentityHarness();
    h.repository.presetPin('u-specialist-1', '5937');
    await pumpIdentityApp(tester, harness: h);
    await signInAs(tester, 'specialist@example.test');
    await _pin(tester, '5937');

    // Child X.
    await tapVisible(tester, find.byKey(const Key('child_c-demo-0003')));
    await tester.tap(find.byKey(const Key('choiceCard_girl')));
    await settle(tester);
    expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
    expect(location(tester), '/child/c-demo-0003/home');
    expect(h.container.read(childGenderProvider), ChildGender.girl);
    expect(h.container.read(currentChildProvider).childRef, 'c-demo-0003');

    // Leave child mode: the specialist's gate is the PIN.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byKey(const Key('adultGateDialog')), findsOneWidget);
    expect(find.byKey(const Key('adultGateQuestion')), findsNothing);
    await typeDigits(tester, '0000');
    await tester.tap(find.byKey(const Key('keypad_ok')).last);
    await settle(tester);
    expect(find.byKey(const Key('adultGateMessage')), findsOneWidget);
    await typeDigits(tester, '5937');
    await tester.tap(find.byKey(const Key('keypad_ok')).last);
    await settle(tester);
    expect(find.byKey(const Key('specialistScreen')), findsOneWidget);
    expect(find.text('Choose the child'), findsOneWidget);

    // Child Y: nothing of X is left.
    await tapVisible(tester, find.byKey(const Key('child_c-demo-0004')));
    expect(h.container.read(childGenderProvider), isNull);
    expect(await h.genderStore.load(), isNull);
    expect(find.byKey(const Key('choiceLastMark')), findsNothing);
    await tester.tap(find.byKey(const Key('choiceCard_boy')));
    await settle(tester);
    expect(location(tester), '/child/c-demo-0004/home');
    expect(h.container.read(currentChildProvider).childRef, 'c-demo-0004');
    expect(
      h.container.read(sessionProvider).activeChild?.childRef,
      'c-demo-0004',
    );

    // X's routes are no longer reachable.
    h.container.read(routerProvider).go('/child/c-demo-0003/home');
    await settle(tester);
    expect(location(tester), '/child/c-demo-0004/home');
  });

  testWidgets('a specialist cannot open a child not assigned', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    final h = await pumpIdentityApp(tester);
    await signInAs(tester, 'specialist@example.test');
    final ok = await h.container
        .read(sessionProvider.notifier)
        .startChildMode(
          const LinkedChild(childRef: 'c-demo-0002', displayName: 'يوسف'),
          ChildModeOwner.specialist,
        );
    expect(ok, isFalse);
  });
}
