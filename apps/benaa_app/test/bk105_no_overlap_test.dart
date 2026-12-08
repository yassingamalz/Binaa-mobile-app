// BK-105 (user 2026-12-08: "i testi non devono sovrapporsi"): every
// screen that exists, on the 5 devices, in both orientations a device can
// show it in, in Arabic and English, at the normal and the largest system
// font, has no text over another text, over a character or decoration,
// outside the screen or cut (layoutProblems, BK-095).
import 'package:benaa_app/src/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

typedef _Screen = ({
  String name,
  Future<void> Function(WidgetTester, Locale) pump,
  bool phonePortrait,
  bool phoneLandscape,
});

final List<_Screen> _screens = [
  (
    name: 'welcome',
    pump: (t, l) => pumpBenaaApp(t, l),
    phonePortrait: true,
    phoneLandscape: false,
  ),
  (
    name: 'picker',
    pump: (t, l) => pumpBenaaApp(t, l, startScreen: BenaaStartScreen.picker),
    phonePortrait: true,
    phoneLandscape: false,
  ),
  (
    name: 'picker_page2',
    pump: (t, l) async {
      await pumpBenaaApp(t, l, startScreen: BenaaStartScreen.picker);
      await showPickerCard(t, 'specialist');
    },
    phonePortrait: true,
    phoneLandscape: false,
  ),
  (
    name: 'coming_soon_portrait',
    pump: (t, l) => pumpPortraitComingSoon(t, l),
    phonePortrait: true,
    phoneLandscape: false,
  ),
  (
    name: 'child_home',
    pump: (t, l) => pumpBenaaApp(t, l, startScreen: BenaaStartScreen.childHome),
    phonePortrait: false,
    phoneLandscape: true,
  ),
  (
    name: 'skills_world',
    pump: (t, l) =>
        pumpBenaaApp(t, l, startScreen: BenaaStartScreen.skillsWorld),
    phonePortrait: false,
    phoneLandscape: true,
  ),
  (
    name: 'coming_soon',
    pump: (t, l) => pumpComingSoon(t, l),
    phonePortrait: false,
    phoneLandscape: true,
  ),
];

void main() {
  setUpAll(loadTestFonts);

  for (final screen in _screens) {
    for (final device in testDevices) {
      final tablet = device.portraitSize.shortestSide >= 600;
      final child = screen.phoneLandscape;
      final orientations = [
        if (tablet && !child) Orientation.portrait,
        if (tablet) Orientation.landscape,
        if (!tablet && screen.phonePortrait) Orientation.portrait,
        if (!tablet && screen.phoneLandscape) Orientation.landscape,
      ];
      for (final orientation in orientations) {
        for (final code in ['ar', 'en']) {
          for (final font in [1.0, 2.0]) {
            testWidgets('${screen.name} ${device.id} ${orientation.name} '
                '$code font $font: no text overlaps', (tester) async {
              setDevice(tester, device, orientation);
              tester.platformDispatcher.textScaleFactorTestValue = font;
              addTearDown(
                tester.platformDispatcher.clearTextScaleFactorTestValue,
              );
              await screen.pump(tester, Locale(code));
              expect(tester.takeException(), isNull);
              expect(layoutProblems(tester), isEmpty);
            });
          }
        }
      }
    }
  }
}
