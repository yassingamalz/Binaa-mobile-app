import 'dart:math';

import 'package:binaa_engine_bubbles/binaa_engine_bubbles.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const _preset = BubblesPreset();
const _colours = 'ACT-BUBBLES-0001';
const _animals = 'ACT-BUBBLES-0002';

Finder _bubble(String id) => find.byKey(Key('bubble_$id'));

void main() {
  final shapes = demoSet('CS-C3A_SHAPES-01');
  final objects = demoSet('CS-OBJECTS-01');

  List<BubblesTrial> plan(String id, ContentSet set, [int seed = 1]) =>
      _preset.planTrials(demoActivity(id), set, Random(seed));

  group('BubbleField', () {
    for (final (name, area) in [
      ('phone_small', const Size(450, 187)),
      ('ipad11', const Size(560, 400)),
    ]) {
      test('$name: 64 dp or more, inside, never touching', () {
        for (var count = 2; count <= BubblesPreset.maxBubbles; count++) {
          final f = BubbleField.fit(area, count, preferred: 96);
          expect(f.diameter, greaterThanOrEqualTo(64), reason: '$count');
          for (var d = 0.0; d < area.width * 3; d += 3) {
            final at = [for (var i = 0; i < count; i++) f.at(i, d).center];
            for (var i = 0; i < count; i++) {
              final r = Rect.fromCircle(center: at[i], radius: f.diameter / 2);
              expect(r.left, greaterThanOrEqualTo(-0.01));
              expect(r.top, greaterThanOrEqualTo(-0.01));
              expect(r.right, lessThanOrEqualTo(area.width + 0.01));
              expect(r.bottom, lessThanOrEqualTo(area.height + 0.01));
              for (var k = 0; k < i; k++) {
                expect(
                  (at[i] - at[k]).distance,
                  greaterThanOrEqualTo(f.diameter),
                  reason: '$count bubbles, $k and $i after $d',
                );
              }
            }
          }
        }
      });
    }
  });

  group('preset', () {
    // BK-146 (C87): a colour is shown as a colour, a thing as a thing.
    test('a colour is asked with a patch of it', () {
      for (final t in plan(_colours, shapes)) {
        expect(t.askColor, t.ask);
      }
      for (final t in plan(_animals, objects)) {
        expect(t.askColor, isNull);
      }
    });

    test('params are checked', () {
      void bad(Map<String, Object?> params, String path) => expect(
        () => _preset.validate(demoActivity(_colours, params: params), shapes),
        dataError(path),
      );
      _preset.validate(demoActivity(_colours), shapes);
      _preset.validate(demoActivity(_animals), objects);
      bad({'asks': <String>[]}, 'engineParams.asks');
      bad({'askLabels': <String, String>{}}, 'engineParams.askLabels.green');
      bad({'targetCount': 5, 'otherCount': 4}, 'engineParams.otherCount');
      bad({'pace': 3}, 'engineParams.pace');
    });

    test('every sky has the asked number of targets and only those', () {
      for (var seed = 0; seed < 20; seed++) {
        for (final t in plan(_colours, shapes, seed)) {
          expect(t.bubbles, hasLength(5));
          expect(t.targetIds, hasLength(2));
          for (final b in t.bubbles) {
            expect(
              shapes.item(b.itemId).tags['color'] == t.ask,
              t.targetIds.contains(b.bubbleId),
            );
          }
        }
      }
    });

    test('evaluate', () {
      final t = plan(_colours, shapes).first;
      expect(_preset.evaluate(t, _preset.answerOf(t)).correct, isTrue);
      final other = t.bubbles.firstWhere(
        (b) => !t.targetIds.contains(b.bubbleId),
      );
      expect(
        _preset.evaluate(t, other.bubbleId).errorType,
        BubblesPreset.poppedOther,
      );
    });
  });

  group('play area', () {
    testWidgets('popping all targets answers once; another is told', (
      tester,
    ) async {
      final t = plan(_colours, shapes).first;
      final chosen = await pumpArea(tester, _preset, t, content: shapes);
      final other = t.bubbles
          .firstWhere((b) => !t.targetIds.contains(b.bubbleId))
          .bubbleId;
      await tester.tap(_bubble(other));
      expect(chosen, [other]);
      for (final id in t.targetIds) {
        expect(chosen, [other]);
        await tester.tap(_bubble(id));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(chosen, [other, _preset.answerOf(t)]);
    });

    testWidgets('bubbles float, and stand still in the calm mode', (
      tester,
    ) async {
      final t = plan(_animals, objects).first;
      final id = t.targetIds.first;
      await pumpArea(tester, _preset, t, content: objects);
      final before = tester.getCenter(_bubble(id));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect((tester.getCenter(_bubble(id)) - before).distance, greaterThan(4));

      await tester.pumpWidget(const SizedBox());
      await pumpArea(tester, _preset, t, content: objects, calm: true);
      final still = tester.getCenter(_bubble(id));
      // Nothing keeps ticking.
      await tester.pumpAndSettle();
      expect(tester.getCenter(_bubble(id)), still);
    });

    testWidgets('a floating bubble can be tapped at any moment', (
      tester,
    ) async {
      final t = plan(_animals, objects).first;
      final chosen = await pumpArea(tester, _preset, t, content: objects);
      for (final id in t.targetIds) {
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(tester.getSize(_bubble(id)).shortestSide, greaterThan(63.9));
        await tester.tap(_bubble(id));
      }
      expect(chosen, [_preset.answerOf(t)]);
    });

    testWidgets('modelling: only the targets can be popped', (tester) async {
      final t = plan(_colours, shapes).first;
      final chosen = await pumpArea(
        tester,
        _preset,
        t,
        content: shapes,
        phase: RunnerPhase.modelling,
        hint: 4,
      );
      for (final id in t.targetIds) {
        await tester.tap(_bubble(id));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(chosen, [_preset.answerOf(t)]);
    });

    testWidgets('a switch pops the bubbles, which stand still', (tester) async {
      final t = plan(_colours, shapes).first;
      final chosen = await pumpArea(
        tester,
        _preset,
        t,
        content: shapes,
        hint: 3,
        access: const MotorAccess(scan: SwitchScanMode.step),
      );
      await tester.pumpAndSettle();
      await _scanUntil(tester, () => chosen.isNotEmpty);
      expect(chosen.last, _preset.answerOf(t));
    });
  });
}

/// Presses the two switch keys (next, choose) until [done].
Future<void> _scanUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 40 && !done(); i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump(const Duration(seconds: 1));
    if (done()) break;
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(seconds: 1));
  }
}
