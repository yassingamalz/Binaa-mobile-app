// U07: a picture search gets the full width of the screen; no character
// stands beside the scene.
import 'package:binaa_engine_scene/binaa_engine_scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump_player.dart';

void main() {
  for (final id in ['ACT-HIDDEN_OBJECTS-0001', 'ACT-SPOT_DIFFERENCE-0001']) {
    for (final locale in const [Locale('ar'), Locale('en')]) {
      testWidgets('$id ${locale.languageCode}: no character, full width', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(852, 393);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pumpPlayer(tester, locale, activityId: id);
        expect(find.byKey(const Key('playerCharacter_boy')), findsNothing);
        final area = id.contains('HIDDEN')
            ? find.byType(HiddenObjectsPlayArea)
            : find.byType(SpotDifferencePlayArea);
        final box = tester.getRect(area);
        expect(box.width, greaterThan(852 * 0.9));
        // The same room on both sides.
        expect(box.left, closeTo(852 - box.right, 0.1));
      });
    }
  }
}
