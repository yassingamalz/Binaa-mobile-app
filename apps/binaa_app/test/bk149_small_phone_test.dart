// BK-149 – group E of the independent critique (docs/24-critica-indipendente
// .md): readable on a small phone, seen in the player.
// - C77: story and "what is missing" use the room of the screen
// - C84: the pieces of a picture fill their card
// - C85: small pictures of hidden objects, maze, matching and counting
// - C91: names of the baskets inside the card
// Goldens: flutter test --update-goldens test/bk149_small_phone_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

Future<void> _toQuestion(WidgetTester tester) async {
  while (find.byKey(const Key('storyQuestion')).evaluate().isEmpty) {
    await tester.tap(find.byKey(const Key('storyNext')));
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _none(WidgetTester _) async {}

typedef _Shot = ({
  String name,
  String activity,
  Future<void> Function(WidgetTester tester) steps,
});

const List<_Shot> _shots = [
  (name: 'story_page', activity: 'ACT-STORY-0001', steps: _none),
  (name: 'story_question', activity: 'ACT-STORY-0001', steps: _toQuestion),
  (name: 'missing', activity: 'ACT-WHAT_IS_MISSING-0001', steps: _none),
  (name: 'parts', activity: 'ACT-MISSING_PART-0201', steps: _none),
  (name: 'puzzle', activity: 'ACT-DRAG_PUZZLE-0001', steps: _none),
  (name: 'hidden', activity: 'ACT-HIDDEN_OBJECTS-0002', steps: _none),
  (name: 'maze', activity: 'ACT-MAZE-0001', steps: _none),
  (name: 'maze_wide', activity: 'ACT-MAZE-0002', steps: _none),
  (name: 'match', activity: 'ACT-MATCH_RELATED-0202', steps: _none),
  (name: 'match_object', activity: 'ACT-MATCH_OBJECT-0002', steps: _none),
  (name: 'count', activity: 'ACT-COUNTING-0201', steps: _none),
  (name: 'baskets', activity: 'ACT-SORT_ROOMS-0201', steps: _none),
];

void main() {
  setUpAll(loadTestFonts);

  for (final shot in _shots) {
    for (final (code, device) in [
      ('ar', 'phone_small'),
      ('en', 'phone_small'),
      ('ar', 'ipad11'),
    ]) {
      final name = 'BK-149_${shot.name}_${code}_${device}_landscape';
      testWidgets(name, (tester) async {
        setDevice(tester, _device(device), Orientation.landscape);
        await pumpPlayer(tester, Locale(code), activityId: shot.activity);
        await shot.steps(tester);
        await precacheAll(tester);
        expect(tester.takeException(), isNull);
        expect(layoutProblems(tester), isEmpty);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/$name.png'),
        );
      });
    }
  }
}
