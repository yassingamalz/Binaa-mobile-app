// Golden screenshots of BK-110 (CLAUDE.md section 6): the boy / girl
// choice A-GENDER (reference BK-110_01, D66 C, D70), waves at a fixed
// phase:
// - nothing chosen yet: 2 languages x 5 devices x portrait = 10
// - last choice marked (girl): iphone and ipad11 portrait, 2 languages = 4
// - tablets in landscape (free, D53): tablet_android, ipad13, 2 languages
//   = 4
// - low-stimulation and high-contrast mode: iphone portrait, 2 languages
//   = 4
// - the rotate-phone screen after «بنت / Girl» (feminine Arabic text):
//   iphone portrait, 2 languages = 2
// Files in test/goldens/. Regenerate with:
//   flutter test --update-goldens test/bk110_golden_test.dart
import 'package:benaa_app/src/app.dart';
import 'package:benaa_app/src/choice/child_gender.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

void main() {
  setUpAll(loadTestFonts);

  Future<void> golden(
    WidgetTester tester, {
    required String name,
    required TestDevice device,
    required Orientation orientation,
    required String languageCode,
    BenaaThemeMode themeMode = BenaaThemeMode.standard,
    ChildGender? last,
  }) async {
    setDevice(tester, device, orientation);
    await pumpBenaaApp(
      tester,
      Locale(languageCode),
      startScreen: BenaaStartScreen.childChoice,
      themeMode: themeMode,
      childGenderStore: MemoryChildGenderStore(last),
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('choiceScreen')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  for (final languageCode in ['ar', 'en']) {
    for (final device in testDevices) {
      final name = 'BK-110_choice_${languageCode}_${device.id}_portrait';
      testWidgets(
        name,
        (tester) => golden(
          tester,
          name: name,
          device: device,
          orientation: Orientation.portrait,
          languageCode: languageCode,
        ),
      );
    }
    for (final id in ['iphone', 'ipad11']) {
      final name = 'BK-110_choice_last_girl_${languageCode}_${id}_portrait';
      testWidgets(
        name,
        (tester) => golden(
          tester,
          name: name,
          device: deviceById(id),
          orientation: Orientation.portrait,
          languageCode: languageCode,
          last: ChildGender.girl,
        ),
      );
    }
    for (final id in ['tablet_android', 'ipad13']) {
      final name = 'BK-110_choice_${languageCode}_${id}_landscape';
      testWidgets(
        name,
        (tester) => golden(
          tester,
          name: name,
          device: deviceById(id),
          orientation: Orientation.landscape,
          languageCode: languageCode,
          last: ChildGender.boy,
        ),
      );
    }
    for (final mode in [
      BenaaThemeMode.lowStimulation,
      BenaaThemeMode.highContrast,
    ]) {
      final name = 'BK-110_choice_${mode.name}_${languageCode}_iphone_portrait';
      testWidgets(
        name,
        (tester) => golden(
          tester,
          name: name,
          device: deviceById('iphone'),
          orientation: Orientation.portrait,
          languageCode: languageCode,
          themeMode: mode,
          last: ChildGender.boy,
        ),
      );
    }
    final rotate = 'BK-110_rotate_girl_${languageCode}_iphone_portrait';
    testWidgets(rotate, (tester) async {
      setDevice(tester, deviceById('iphone'), Orientation.portrait);
      await tester.pumpWidget(
        BenaaApp(
          initialLocale: Locale(languageCode),
          startScreen: BenaaStartScreen.rotatePhone,
          childGenderStore: MemoryChildGenderStore(ChildGender.girl),
        ),
      );
      await tester.runAsync(() async {
        for (final element in find.byType(Image).evaluate()) {
          final image = element.widget as Image;
          await precacheImage(image.image, element, onError: (_, _) {});
        }
      });
      // «Continue» shown, the phone upright (as BK-109).
      const step = Duration(milliseconds: 20);
      for (
        var t = Duration.zero;
        t < const Duration(milliseconds: 3960);
        t += step
      ) {
        await tester.pump(step);
      }
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$rotate.png'),
      );
    });
  }
}

TestDevice deviceById(String id) => testDevices.firstWhere((d) => d.id == id);
