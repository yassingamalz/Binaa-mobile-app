// Golden screenshots of wave C1 in the app (CLAUDE.md section 6),
// FICTIONAL data: A08 guardian notifications (BK-087) and the parent
// summary to keep or share (BK-088, FR-RP-03). Each in ar and en on
// phone_small and iphone in portrait and ipad11 in landscape and portrait.
// Files in test/goldens/; made on Linux CI (update-goldens.yml). Regenerate:
//   flutter test --update-goldens test/c1_parent_golden_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk075_077_parent_test.dart' show pumpParent;
import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

final Map<String, (String, Future<void> Function(WidgetTester))> _screens = {
  'BK-087_notifications': ('/parent/notifications', (tester) async {}),
  'BK-088_parent_export': ('/parent/progress/export', (tester) async {}),
};

void main() {
  setUpAll(loadTestFonts);

  for (final code in ['ar', 'en']) {
    for (final (deviceId, orientation) in [
      ('phone_small', Orientation.portrait),
      ('iphone', Orientation.portrait),
      ('ipad11', Orientation.landscape),
      ('ipad11', Orientation.portrait),
    ]) {
      final o = orientation.name;
      for (final MapEntry(key: screen, value: (location, open))
          in _screens.entries) {
        final name = '${screen}_${code}_${deviceId}_$o';
        testWidgets(name, (tester) async {
          setDevice(tester, _device(deviceId), orientation);
          await pumpParent(tester, location: location, locale: Locale(code));
          await open(tester);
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
}
