// BK-108: welcome and picker share the logo place and the background, the
// cards of the picker come in one after the other (user choice A,
// 2026-12-08).
import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/picker/picker_screen.dart';
import 'package:binaa_app/src/welcome/welcome_waves.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

Rect _rect(WidgetTester tester, String key) =>
    tester.getRect(find.byKey(Key(key), skipOffstage: false));

void main() {
  setUpAll(loadTestFonts);

  for (final device in testDevices) {
    for (final locale in const [Locale('ar'), Locale('en')]) {
      testWidgets('${device.id} ${locale.languageCode}: the logo has the same '
          'size and place on the welcome screen and the picker', (
        tester,
      ) async {
        setDevice(tester, device, Orientation.portrait);
        await pumpBinaaApp(tester, locale);
        final welcomeLogo = _rect(tester, 'binaaLogo');
        final centerLine = _rect(tester, 'welcomeCenterLine');
        await pumpBinaaApp(
          tester,
          locale,
          startScreen: BinaaStartScreen.picker,
        );
        final pickerLogo = _rect(tester, 'binaaLogo');
        final title = _rect(tester, 'pickerTitle');
        expect(pickerLogo.top, closeTo(welcomeLogo.top, 0.5));
        expect(pickerLogo.height, closeTo(welcomeLogo.height, 0.5));
        expect(pickerLogo.center.dx, closeTo(welcomeLogo.center.dx, 0.5));
        // The text under the logo never touches it: at least 16 dp under
        // the visible logo (the file ends with an 8 % transparent strip).
        final visibleBottom = welcomeLogo.bottom - welcomeLogo.height * 0.08;
        expect(centerLine.top - visibleBottom, greaterThanOrEqualTo(16));
        expect(title.top - visibleBottom, greaterThanOrEqualTo(16));
      });
    }
  }

  // Arabic and English: the same places for the logo, the scene, the
  // buttons, the cards and the dots (user 2026-12-08); only the corner
  // buttons change sides (D46).
  const welcomeKeys = [
    'binaaLogo',
    'welcomeCenterLine',
    'welcomeTitle',
    'deco_welcomeScene',
    'getStartedButton',
    'signInButton',
  ];
  const textKeys = {'welcomeCenterLine', 'welcomeTitle', 'pickerTitle'};
  const pickerKeys = [
    'binaaLogo',
    'pickerTitle',
    'pickerCard_skillBuilding',
    'pickerCard_parent',
    'pickerCard_specialist',
  ];
  for (final device in testDevices) {
    for (final textScale in const [1.0, 2.0]) {
      testWidgets('${device.id}, system text $textScale: the same places in '
          'Arabic and English', (tester) async {
        setDevice(tester, device, Orientation.portrait);
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        for (final (screen, keys) in [
          (BinaaStartScreen.welcome, welcomeKeys),
          (BinaaStartScreen.picker, pickerKeys),
        ]) {
          final places = <String, Map<String, Rect>>{};
          for (final code in ['ar', 'en']) {
            await pumpBinaaApp(tester, Locale(code), startScreen: screen);
            places[code] = {for (final k in keys) k: _rect(tester, k)};
          }
          for (final k in keys) {
            final ar = places['ar']![k]!;
            final en = places['en']![k]!;
            // A text keeps its middle; its own width and height depend
            // on the words of each language.
            final pairs = textKeys.contains(k)
                ? [(ar.center.dy, en.center.dy)]
                : [
                    (ar.left, en.left),
                    (ar.top, en.top),
                    (ar.width, en.width),
                    (ar.height, en.height),
                  ];
            for (final (a, b) in pairs) {
              expect(b, closeTo(a, 0.5), reason: '${screen.name} $k');
            }
          }
        }
      });
    }
  }

  testWidgets('the picker has the welcome background and waves', (
    tester,
  ) async {
    setDevice(tester, testDevices.first, Orientation.portrait);
    await pumpBinaaApp(
      tester,
      const Locale('ar'),
      startScreen: BinaaStartScreen.picker,
    );
    final painter =
        tester
                .widget<CustomPaint>(find.byKey(const Key('pickerWaves')))
                .painter!
            as WelcomeWavesPainter;
    expect(painter.set, WelcomeWaveSet.welcome);
    expect(painter.picker, isNull);
    expect(painter.palette, BinaaWelcomePalette.standard);
    expect(find.byKey(const Key('pickerBackgroundImage')), findsNothing);
  });

  testWidgets('the cards come in one after the other, then stay in place', (
    tester,
  ) async {
    setDevice(tester, testDevices[1], Orientation.portrait);
    await tester.pumpWidget(
      const BinaaApp(
        startScreen: BinaaStartScreen.picker,
        initialLocale: Locale('ar'),
      ),
    );
    await tester.pump();
    double opacityOf(String key) {
      final opacity = find.ancestor(
        of: find.byKey(Key(key)),
        matching: find.byType(Opacity),
      );
      if (opacity.evaluate().isEmpty) return 1;
      return tester.widget<Opacity>(opacity.first).opacity;
    }

    await tester.pump(PickerScreen.entranceDuration * 0.2);
    final first = opacityOf('pickerCard_skillBuilding');
    final second = opacityOf('pickerCard_parent');
    expect(first, greaterThan(0));
    expect(first, lessThan(1));
    // The second card is behind the first one.
    expect(second, lessThan(first));
    await settle(tester);
    expect(opacityOf('pickerCard_skillBuilding'), 1);
    expect(opacityOf('pickerCard_parent'), 1);
  });

  testWidgets('low stimulation: the cards are in place at once', (
    tester,
  ) async {
    setDevice(tester, testDevices[1], Orientation.portrait);
    await tester.pumpWidget(
      const BinaaApp(
        startScreen: BinaaStartScreen.picker,
        initialLocale: Locale('ar'),
        themeMode: BinaaThemeMode.lowStimulation,
      ),
    );
    await tester.pump();
    expect(
      find.ancestor(
        of: find.byKey(const Key('pickerCard_skillBuilding')),
        matching: find.byType(Opacity),
      ),
      findsNothing,
    );
  });

  testWidgets('"start now" cross-fades to the picker; the waves go on '
      'from where they were', (tester) async {
    setDevice(tester, testDevices[1], Orientation.portrait);
    await pumpBinaaApp(tester, const Locale('ar'));
    await tester.pump(const Duration(milliseconds: 1500));
    final before = WelcomeWaves.phase;
    expect(before, greaterThan(0));
    await tester.tap(find.byKey(const Key('getStartedButton')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    final painter =
        tester
                .widget<CustomPaint>(find.byKey(const Key('pickerWaves')))
                .painter!
            as WelcomeWavesPainter;
    // Mid-fade both screens are there; the picker waves start where the
    // welcome waves are.
    expect(find.byKey(const Key('welcomeScreen')), findsOneWidget);
    expect(painter.phase / (2 * 3.141592653589793), closeTo(before, 0.02));
    await settle(tester);
    expect(find.byKey(const Key('welcomeScreen')), findsNothing);
    expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
  });
}
