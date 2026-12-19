// Golden screenshots of the parent area (CLAUDE.md section 6), FICTIONAL
// data: P01 parent home, P02 home activities (guidance open), P03
// progress, P04 notes. Each in ar and en on phone_small and iphone in
// portrait and ipad11 in landscape and portrait (D8, D53).
// Files in test/goldens/; made on Linux CI (update-goldens.yml). Regenerate:
//   flutter test --update-goldens test/bk075_077_golden_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk075_077_parent_test.dart' show pumpParent;
import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

final Map<String, (String, Future<void> Function(WidgetTester))> _screens = {
  'BK-075_home': ('/parent', (tester) async {}),
  'BK-076_activities': (
    '/parent/activities',
    (tester) async {
      await tapVisible(
        tester,
        find.byKey(const Key('parentGuidance_a-demo-0001')),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('parentAssignment_a-demo-0001')),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await settle(tester);
    },
  ),
  'BK-077_progress': ('/parent/progress', (tester) async {}),
  'BK-077_notes': ('/parent/notes', (tester) async {}),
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
