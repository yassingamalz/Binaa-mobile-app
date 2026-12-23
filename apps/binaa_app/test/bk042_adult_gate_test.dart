// BK-042: adult gate A07 and protected child mode (FR-ID-07, FR-CM-17,
// NFR-SEC-05, NFR-A11Y-15): the rail Settings item and system back open
// the gate; failed or cancelled returns to C01; ar and en.
import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/child/adult_gate_dialog.dart';
import 'package:binaa_app/src/features/auth/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';

final _tablet = testDevices.firstWhere((d) => d.id == 'ipad11');
final _phone = testDevices.firstWhere((d) => d.id == 'phone_small');

Future<void> _openGate(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('nav_settings')));
  await settle(tester);
  expect(find.byKey(const Key('adultGateDialog')), findsOneWidget);
}

void main() {
  for (final code in ['ar', 'en']) {
    testWidgets('[$code] the gate needs no reading: a sum of two digits and '
        'a keypad', (tester) async {
      setDevice(tester, _tablet, Orientation.landscape);
      await pumpBinaaApp(
        tester,
        Locale(code),
        startScreen: BinaaStartScreen.childHome,
      );
      await _openGate(tester);
      expect(find.byKey(const Key('adultGateQuestion')), findsOneWidget);
      for (var d = 0; d <= 9; d++) {
        expect(find.byKey(Key('keypad_$d')), findsOneWidget);
      }
      final answer = int.parse(gateAnswer(tester));
      expect(answer, inInclusiveRange(10, 18));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('cancel returns to C01', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpBinaaApp(
      tester,
      const Locale('en'),
      startScreen: BinaaStartScreen.skillsWorld,
    );
    expect(find.byKey(const Key('skillsWorldScreen')), findsOneWidget);
    await _openGate(tester);
    await tester.tap(find.byKey(const Key('adultGateCancel')));
    await settle(tester);
    expect(find.byKey(const Key('adultGateDialog')), findsNothing);
    expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
  });

  testWidgets('three wrong answers close the gate and return to C01', (
    tester,
  ) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpBinaaApp(
      tester,
      const Locale('ar'),
      startScreen: BinaaStartScreen.skillsWorld,
    );
    await _openGate(tester);
    for (var i = 0; i < adultGateMaxWrong; i++) {
      final wrong = '${int.parse(gateAnswer(tester)) == 10 ? 11 : 10}';
      await typeDigits(tester, wrong);
      await settle(tester);
    }
    expect(find.byKey(const Key('adultGateDialog')), findsNothing);
    expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
    expect(find.byKey(const Key('settingsScreen')), findsNothing);
  });

  testWidgets('a wrong answer shows a new sum', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpBinaaApp(
      tester,
      const Locale('en'),
      startScreen: BinaaStartScreen.childHome,
    );
    await _openGate(tester);
    final wrong = '${int.parse(gateAnswer(tester)) == 10 ? 11 : 10}';
    await typeDigits(tester, wrong);
    await settle(tester);
    expect(find.byKey(const Key('adultGateMessage')), findsOneWidget);
    expect(find.byKey(const Key('adultGateDialog')), findsOneWidget);
  });

  testWidgets('the right answer from the rail opens the settings A06; back '
      'returns to child mode', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpBinaaApp(
      tester,
      const Locale('en'),
      startScreen: BinaaStartScreen.childHome,
    );
    await _openGate(tester);
    await typeDigits(tester, gateAnswer(tester));
    await settle(tester);
    expect(find.byKey(const Key('settingsScreen')), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('settingsBackToChild')));
    expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
  });

  testWidgets('system back: the right answer leaves child mode to A04', (
    tester,
  ) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpBinaaApp(
      tester,
      const Locale('ar'),
      startScreen: BinaaStartScreen.childHome,
    );
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byKey(const Key('adultGateDialog')), findsOneWidget);
    await typeDigits(tester, gateAnswer(tester));
    await settle(tester);
    expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
  });

  testWidgets('the gate fits a small phone in landscape', (tester) async {
    setDevice(tester, _phone, Orientation.landscape);
    await pumpBinaaApp(
      tester,
      const Locale('ar'),
      startScreen: BinaaStartScreen.childHome,
    );
    await _openGate(tester);
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  });

  testWidgets('guardian account: leaving child mode ends it (FR-ID-06)', (
    tester,
  ) async {
    setDevice(tester, _tablet, Orientation.landscape);
    final h = await pumpIdentityApp(tester);
    await signInAs(tester, 'guardian@example.test');
    await tapVisible(tester, find.byKey(const Key('consentDone')));
    await tester.tap(find.byKey(const Key('pickerCard_skillBuilding')));
    await settle(tester);
    await tapVisible(tester, find.byKey(const Key('child_c-demo-0001')));
    // Sara is a girl: nobody asks (D66, BK-147).
    await settleChildMode(
      tester,
      until: find.byKey(const Key('childHomeScreen')),
    );
    expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await settle(tester);
    await typeDigits(tester, gateAnswer(tester));
    await settle(tester);
    expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
    expect(h.container.read(sessionProvider).activeChild, isNull);
  });
}
