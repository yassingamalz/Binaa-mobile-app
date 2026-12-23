// BK-148 – group D of the independent critique (docs/24-critica-indipendente
// .md): gestures, help and visible answers, seen in the player.
// - C76: the finished picture after the right piece
// - C78: help in the story, "what is missing" and "follow the line"
// - C86: the part of the colouring to look at again
// - C99: the two pictures with three differences
// Goldens: flutter test --update-goldens test/bk148_gestures_help_test.dart
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

Future<void> _help(WidgetTester tester, int times) async {
  for (var i = 0; i < times; i++) {
    await tester.tap(find.byKey(const Key('playerHint')));
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// Taps the right card and waits until the piece is in its place.
Future<void> _rightCard(WidgetTester tester) async {
  final board = tester.widget<ChoiceBoard>(find.byType(ChoiceBoard).first);
  final trial = board.props.trial as ChoiceBoardTrial;
  await tester.tap(answerCard(trial.answerOptionId));
  await tester.pump();
  for (var i = 0; i < 7; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Colours every part with the first pot, so that some are not like the
/// model.
Future<void> _oneColour(WidgetTester tester) async {
  final parts = find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith('coloringPart_'),
  );
  for (var i = 0; i < parts.evaluate().length; i++) {
    tester.widget<Semantics>(parts.at(i)).properties.onTap!();
    await tester.pump();
  }
  for (var i = 0; i < 45; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

typedef _Shot = ({
  String name,
  String activity,
  Future<void> Function(WidgetTester tester) steps,
});

final List<_Shot> _shots = [
  (
    name: 'piece_in_place',
    activity: 'ACT-MISSING_PART-0002',
    steps: _rightCard,
  ),
  (
    name: 'sequence_complete',
    activity: 'ACT-SEQUENCE_COMPLETE-0002',
    steps: _rightCard,
  ),
  (name: 'story_help', activity: 'ACT-STORY-0001', steps: (t) => _help(t, 2)),
  (
    name: 'missing_help',
    activity: 'ACT-WHAT_IS_MISSING-0001',
    steps: (t) => _help(t, 2),
  ),
  (name: 'trace_help', activity: 'ACT-TRACE-0001', steps: (t) => _help(t, 3)),
  (name: 'colouring_again', activity: 'ACT-COLORING-0001', steps: _oneColour),
  (
    name: 'differences',
    activity: 'ACT-SPOT_DIFFERENCE-0001',
    steps: (_) async {},
  ),
];

void main() {
  setUpAll(loadTestFonts);

  for (final shot in _shots) {
    for (final (code, device) in [
      ('ar', 'phone_small'),
      ('en', 'phone_small'),
      ('ar', 'ipad11'),
    ]) {
      final name = 'BK-148_${shot.name}_${code}_${device}_landscape';
      testWidgets(name, (tester) async {
        setDevice(tester, _device(device), Orientation.landscape);
        await pumpPlayer(tester, Locale(code), activityId: shot.activity);
        await shot.steps(tester);
        await precacheAll(tester);
        expect(tester.takeException(), isNull);
        // The praise has its sparks partly behind the badge, on purpose.
        if (shot.steps != _rightCard) {
          expect(layoutProblems(tester), isEmpty);
        }
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/$name.png'),
        );
      });
    }
  }
}
