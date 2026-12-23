// Golden screenshots of BK-030 (CLAUDE.md section 6), FICTIONAL content:
// the hub P06 and its pages, in ar and en, on phone_small in portrait and
// ipad11 in landscape. Regenerate:
//   flutter test --update-goldens test/bk030_golden_test.dart
import 'package:binaa_app/src/features/parent/fake_parent_repository.dart';
import 'package:binaa_app/src/features/parent/parent_providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk075_077_parent_test.dart' show pumpParent;
import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';
import 'helpers/test_fonts.dart';

const _pages = {
  'hub': '',
  'announcements': '/news',
  'messages': '/messages',
  // BK-144: no specialist, the administration of the center answers.
  'messages_administration': '/messages',
  'appointments': '/appointments',
  'documents': '/documents',
  'form': '/forms/f-demo-0001',
};

void main() {
  setUpAll(loadTestFonts);

  for (final code in ['ar', 'en']) {
    for (final (deviceId, orientation) in [
      ('phone_small', Orientation.portrait),
      ('ipad11', Orientation.landscape),
    ]) {
      for (final MapEntry(key: page, value: path) in _pages.entries) {
        final name = 'BK-030_${page}_${code}_${deviceId}_${orientation.name}';
        testWidgets(name, (tester) async {
          setDevice(
            tester,
            testDevices.firstWhere((d) => d.id == deviceId),
            orientation,
          );
          final h = await pumpParent(
            tester,
            location: '/parent/communication$path',
            locale: Locale(code),
          );
          if (page == 'messages_administration') {
            h.container
                .read(selectedParentChildRefProvider.notifier)
                .select(FakeParentRepository.youssef);
            await settle(tester);
          }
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
