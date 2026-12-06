import 'package:benaa_app/src/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

void main() {
  setUpAll(loadTestFonts);
  for (final start in BenaaStartScreen.values) {
    for (final code in ['ar', 'en']) {
      for (final device in testDevices) {
        for (final o
            in start == BenaaStartScreen.welcome
                ? Orientation.values
                : [Orientation.landscape]) {
          testWidgets('${start.name} $code ${device.id} ${o.name}', (
            tester,
          ) async {
            setDevice(tester, device, o);
            await pumpBenaaApp(tester, Locale(code), startScreen: start);
            final p = layoutProblems(tester);
            // ignore: avoid_print
            print(
              '### ${start.name} $code ${device.id} ${o.name}: ${p.length}\n  ${p.join('\n  ')}',
            );
          });
        }
      }
    }
  }
}
