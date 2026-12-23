// BK-150: the keyboard sends the sign-in form (C89) and the first sign-in of
// a specialist asks to choose a PIN at once (C90). FICTIONAL accounts.
import 'package:binaa_app/src/features/auth/auth_models.dart';
import 'package:binaa_app/src/features/auth/fake_auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

/// A server that cannot say whether there is a PIN.
class _SilentServer extends FakeAuthRepository {
  @override
  Future<bool> hasStaffPin() async =>
      throw const AuthException(AuthFailure.network);
}

void main() {
  setUpAll(loadTestFonts);

  testWidgets('Enter goes to the password, then signs in', (tester) async {
    setDevice(tester, _device('phone_small'), Orientation.portrait);
    await pumpIdentityApp(tester);
    await tester.enterText(
      find.byKey(const Key('emailField')),
      'specialist@example.test',
    );
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await settle(tester);
    final password = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('passwordField')),
        matching: find.byType(EditableText),
      ),
    );
    expect(password.focusNode.hasFocus, isTrue);

    // An empty password is told, nothing is sent.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(find.text('This field is required.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('passwordField')),
      FakeAuthRepository.demoPassword,
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(find.byKey(const Key('specialistScreen')), findsOneWidget);
  });

  testWidgets('Enter sends the recovery form too', (tester) async {
    setDevice(tester, _device('phone_small'), Orientation.portrait);
    await pumpIdentityApp(tester);
    await tapVisible(tester, find.byKey(const Key('forgotPasswordLink')));
    await tester.enterText(
      find.byKey(const Key('emailField')),
      'guardian@example.test',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(find.byKey(const Key('signInInfo')), findsOneWidget);
  });

  testWidgets('with a PIN, or when the server cannot say, it is asked for', (
    tester,
  ) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    final h = IdentityHarness();
    h.repository.presetPin('u-specialist-1', '5937');
    await pumpIdentityApp(tester, harness: h);
    await signInAs(tester, 'specialist@example.test');
    expect(find.text('Enter your specialist PIN.'), findsOneWidget);
  });

  testWidgets('no answer about the PIN: typing one still leads to choosing', (
    tester,
  ) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    await pumpIdentityApp(
      tester,
      harness: IdentityHarness(repository: _SilentServer()),
    );
    await signInAs(tester, 'specialist@example.test');
    expect(find.text('Enter your specialist PIN.'), findsOneWidget);
    await typeDigits(tester, '4826');
    await tester.tap(find.byKey(const Key('keypad_ok')).last);
    await settle(tester);
    expect(find.text('Set your PIN'), findsWidgets);
  });

  for (final code in ['ar', 'en']) {
    for (final (id, orientation) in [
      ('phone_small', Orientation.portrait),
      ('ipad11', Orientation.landscape),
    ]) {
      final name = 'BK-150_first_pin_${code}_${id}_${orientation.name}';
      testWidgets(name, (tester) async {
        setDevice(tester, _device(id), orientation);
        await pumpIdentityApp(tester, locale: Locale(code));
        await signInAs(tester, 'specialist@example.test');
        await precacheImages(tester);
        await settle(tester);
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/$name.png'),
        );
      });
    }
  }
}
