// Golden screenshots of the identity screens (CLAUDE.md section 6),
// FICTIONAL accounts:
// - BK-040 A03 sign-in, A03 invitation, A04 children, A04 admin only,
//   A04 picker with the Admin card (specialist and admin)
// - BK-041 A05 consent
// - BK-042 A07 adult gate (over C01, landscape)
// - BK-043 S01 PIN and S01 children
// - BK-044 A06 settings, sign-out dialog with unsent results
// Each in ar and en, on a phone (iphone portrait; the gate: phone_small
// landscape) and a tablet (ipad11, landscape).
// Files in test/goldens/; made on Linux CI (update-goldens.yml). Regenerate:
//   flutter test --update-goldens test/bk040_044_golden_test.dart
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

/// Screen → how to reach it from A03 (already pumped).
final Map<String, Future<void> Function(WidgetTester, IdentityHarness)>
_screens = {
  'BK-040_signin': (tester, h) async {},
  'BK-040_invitation': (tester, h) async {
    await tapVisible(tester, find.byKey(const Key('invitationLink')));
  },
  'BK-040_children': (tester, h) async {
    await signInAs(tester, 'guardian@example.test');
    h.container.read(routerProvider).go('/children');
    await settle(tester);
  },
  'BK-040_adminonly': (tester, h) async {
    await signInAs(tester, 'admin@example.test');
  },
  'BK-040_pickeradmin': (tester, h) async {
    await signInAs(tester, 'lead@example.test');
  },
  'BK-041_consent': (tester, h) async {
    await signInAs(tester, 'guardian@example.test');
  },
  'BK-043_pin': (tester, h) async {
    h.repository.presetPin('u-specialist-1', '5937');
    await signInAs(tester, 'specialist@example.test');
  },
  'BK-043_children': (tester, h) async {
    h.repository.presetPin('u-specialist-1', '5937');
    await signInAs(tester, 'specialist@example.test');
    await typeDigits(tester, '5937');
    await tester.tap(find.byKey(const Key('keypad_ok')).last);
    await settle(tester);
  },
  'BK-044_settings': (tester, h) async {
    await signInAs(tester, 'both@example.test');
    h.container.read(routerProvider).go('/settings');
    await settle(tester);
  },
  'BK-044_signout': (tester, h) async {
    h.deviceData.unsent = 3;
    await signInAs(tester, 'both@example.test');
    h.container.read(routerProvider).go('/settings');
    await settle(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('signOutButton')),
      200,
    );
    await tapVisible(tester, find.byKey(const Key('signOutButton')));
  },
};

void main() {
  setUpAll(loadTestFonts);

  for (final code in ['ar', 'en']) {
    for (final (deviceId, orientation) in [
      ('iphone', Orientation.portrait),
      ('ipad11', Orientation.landscape),
    ]) {
      final o = orientation.name;
      for (final MapEntry(key: screen, value: open) in _screens.entries) {
        final name = '${screen}_${code}_${deviceId}_$o';
        testWidgets(name, (tester) async {
          setDevice(tester, _device(deviceId), orientation);
          final h = await pumpIdentityApp(tester, locale: Locale(code));
          await open(tester, h);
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

    // A07 over C01 (child mode is landscape): the demo build's gate.
    for (final deviceId in ['phone_small', 'ipad11']) {
      final name = 'BK-042_gate_${code}_${deviceId}_landscape';
      testWidgets(name, (tester) async {
        // Adult screens in portrait, child mode in landscape.
        setDevice(tester, _device(deviceId), Orientation.portrait);
        // Guardian child mode through the identity harness, whose gate
        // numbers are fixed (Random(7)); the demo build shows the same gate.
        await pumpIdentityApp(tester, locale: Locale(code));
        await signInAs(tester, 'guardian@example.test');
        await tapVisible(tester, find.byKey(const Key('consentDone')));
        await tapVisible(
          tester,
          find.byKey(const Key('pickerCard_skillBuilding')),
        );
        await tapVisible(tester, find.byKey(const Key('child_c-demo-0001')));
        setDevice(tester, _device(deviceId), Orientation.landscape);
        await settleChildMode(
          tester,
          until: find.byKey(const Key('childHomeScreen')),
        );
        await precacheImages(tester);
        await settle(tester);
        await tester.tap(find.byKey(const Key('nav_settings')));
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
