// Golden screenshots of BK-109 (CLAUDE.md section 6): the rotate-phone
// screen A-ROTATE, look A (D63), with «Continue» shown:
// - 2 languages x 5 devices x portrait = 10 (the screen is never shown in
//   landscape)
// - low-stimulation and high-contrast mode: iphone, 2 languages = 4
// - animation frames (upright, turning, sideways): iphone, Arabic = 2 more
// Files in test/goldens/. Regenerate with:
//   flutter test --update-goldens test/bk109_golden_test.dart
import 'package:benaa_app/src/app.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

/// Time after the start: «Continue» shown (3 s + fade), the phone upright
/// with its arrows (10 % of the 3.6 s cycle).
const Duration _upright = Duration(milliseconds: 3960);

void main() {
  setUpAll(loadTestFonts);

  Future<void> golden(
    WidgetTester tester, {
    required String name,
    required TestDevice device,
    required String languageCode,
    BenaaThemeMode themeMode = BenaaThemeMode.standard,
    Duration at = _upright,
  }) async {
    setDevice(tester, device, Orientation.portrait);
    await tester.pumpWidget(
      BenaaApp(
        initialLocale: Locale(languageCode),
        startScreen: BenaaStartScreen.rotatePhone,
        themeMode: themeMode,
      ),
    );
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        final image = element.widget as Image;
        await precacheImage(image.image, element, onError: (_, _) {});
      }
    });
    await tester.pump();
    const step = Duration(milliseconds: 20);
    for (var t = Duration.zero; t < at; t += step) {
      await tester.pump(step);
    }
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('rotatePhoneScreen')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  for (final languageCode in ['ar', 'en']) {
    for (final device in testDevices) {
      final name = 'BK-109_rotate_${languageCode}_${device.id}_portrait';
      testWidgets(
        name,
        (tester) => golden(
          tester,
          name: name,
          device: device,
          languageCode: languageCode,
        ),
      );
    }
    for (final mode in [
      BenaaThemeMode.lowStimulation,
      BenaaThemeMode.highContrast,
    ]) {
      final name = 'BK-109_rotate_${mode.name}_${languageCode}_iphone_portrait';
      testWidgets(
        name,
        (tester) => golden(
          tester,
          name: name,
          device: testDevices[1],
          languageCode: languageCode,
          themeMode: mode,
        ),
      );
    }
  }

  for (final (frame, ms) in [('turning', 4970), ('sideways', 6120)]) {
    final name = 'BK-109_rotate_frame_${frame}_ar_iphone_portrait';
    testWidgets(
      name,
      (tester) => golden(
        tester,
        name: name,
        device: testDevices[1],
        languageCode: 'ar',
        at: Duration(milliseconds: ms),
      ),
    );
  }
}
