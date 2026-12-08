// D58 (user 2026-12-08): the layout does not change with the system font
// size. A larger font enlarges the text by at most benaaMaxTextScale; at a
// system scale of 2.0 every screen looks exactly as at 1.15, everything
// stays on the screen, and no word is broken.
import 'package:benaa_app/src/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

const _welcomeKeys = [
  'welcomeCenterLine',
  'welcomeTagline',
  'welcomeTitle',
  'welcomeSubtitle',
  'getStartedButton',
  'signInButton',
];

const _pickerKeys = ['pickerTitle', 'pickerSubtitle', 'pickerPageDots'];

Map<String, Rect> _rects(WidgetTester tester, List<String> keys) => {
  for (final k in keys) k: tester.getRect(find.byKey(Key(k)).first),
};

void main() {
  setUpAll(loadTestFonts);

  for (final device in testDevices.where(
    (d) => d.id == 'phone_small' || d.id == 'iphone' || d.id == 'ipad11',
  )) {
    for (final code in ['ar', 'en']) {
      for (final (start, keys) in [
        (BenaaStartScreen.welcome, _welcomeKeys),
        (BenaaStartScreen.picker, _pickerKeys),
      ]) {
        testWidgets('${start.name} ${device.id} $code: system font 2.0 '
            'looks as at $benaaMaxTextScale', (tester) async {
          setDevice(tester, device, Orientation.portrait);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          tester.platformDispatcher.textScaleFactorTestValue =
              benaaMaxTextScale;
          await pumpBenaaApp(tester, Locale(code), startScreen: start);
          final clamped = _rects(tester, keys);

          tester.platformDispatcher.textScaleFactorTestValue = 2;
          await pumpBenaaApp(tester, Locale(code), startScreen: start);
          expect(tester.takeException(), isNull);
          expect(layoutProblems(tester), isEmpty);
          expect(_rects(tester, keys), clamped);

          // Everything on the screen, no scrolling needed.
          final screen =
              Offset.zero &
              tester.view.physicalSize / tester.view.devicePixelRatio;
          for (final entry in clamped.entries) {
            expect(
              screen.intersect(entry.value) == entry.value,
              isTrue,
              reason: '${entry.key} ${entry.value} off $screen',
            );
          }
        });
      }
    }
  }
}
