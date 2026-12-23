import 'dart:math';

import 'package:binaa_engine_coloring/binaa_engine_coloring.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const _preset = ColoringPreset();
const _easy = 'ACT-COLORING-0001';
const _medium = 'ACT-COLORING-0002';
const _free = 'ACT-COLORING-0003';

Future<void> _paint(WidgetTester tester, String colour, String part) async {
  await tester.tap(find.byKey(Key('coloringPot_$colour')));
  await tester.pump();
  await _tapPart(tester, part);
}

/// Taps a point of the picture that shows [part].
Future<void> _tapPart(WidgetTester tester, String part) async {
  final view = find.descendant(
    of: find.byKey(const Key('coloringPicture')),
    matching: find.byType(DrawingView),
  );
  final drawing = tester.widget<DrawingView>(view).drawing;
  final fit = drawingFit(drawing, tester.getSize(view));
  for (var y = 1.0; y < drawing.height; y += 3) {
    for (var x = 1.0; x < drawing.width; x += 3) {
      final at = Offset(x, y);
      if (!drawingPartPath(drawing.part(part)).contains(at) ||
          ColoringPlayArea.partAt(drawing, at) != part) {
        continue;
      }
      await tester.tapAt(tester.getTopLeft(view) + fit.offset + at * fit.scale);
      return tester.pump();
    }
  }
  fail('no point shows $part');
}

void main() {
  final pictures = demoSet('CS-PICTURES-01');
  ColoringTrial first(String id) =>
      _preset.planTrials(demoActivity(id), pictures, Random(1)).first;

  group('preset', () {
    test('params are checked', () {
      void bad(
        String id,
        Map<String, Object?> params,
        String path, [
        Map<String, Object?> fields = const {},
      ]) => expect(
        () => _preset.validate(
          demoActivity(id, params: params, fields: fields),
          pictures,
        ),
        dataError(path),
      );
      for (final id in [_easy, _medium, _free]) {
        _preset.validate(demoActivity(id), pictures);
      }
      bad(_easy, {'mode': 'copy'}, 'engineParams.mode');
      bad(_easy, {'pictures': <String>[]}, 'engineParams.pictures');
      bad(_easy, {
        'pictures': ['picture_moon'],
      }, 'engineParams.pictures[0]');
      bad(_medium, {'pots': 3}, 'engineParams.pictures[0]');
      bad(_free, {'pots': 6}, 'engineParams.pots');
      bad(_free, {}, 'attemptsBeforeModel', {'attemptsBeforeModel': 3});
      bad(_free, {}, 'hints.levels', {
        'hints': {
          'levels': [1, 2],
          'trigger': {'button': true},
        },
      });
    });

    test('model: the colours of the model are always there', () {
      for (var seed = 0; seed < 20; seed++) {
        for (final t in _preset.planTrials(
          demoActivity(_medium),
          pictures,
          Random(seed),
        )) {
          expect(t.colors.toSet(), hasLength(6));
          expect(
            t.colors,
            containsAll([for (final p in t.drawing.active) p.color]),
          );
        }
      }
    });

    test('free: every finished picture is right', () {
      final t = first(_free);
      final part = t.drawing.active.first.partId;
      final option = ColoringPreset.optionOf(t, {part: DrawingColor.purple});
      expect(_preset.evaluate(t, option).correct, isTrue);
    });
  });

  test('every part to colour gives a finger 64 dp on a small phone', () {
    // The paper is about 187 dp high there, 175 without its frame.
    const scale = 175 / 100;
    for (final item in pictures.items) {
      final drawing = (item.visual as DrawingVisual).drawing;
      final hit = <String, Rect>{};
      for (var x = -10.0; x <= 110; x += 1) {
        for (var y = 0.0; y <= 100; y += 1) {
          final part = ColoringPlayArea.partAt(drawing, Offset(x, y));
          if (part == null) continue;
          final dot = Rect.fromLTWH(x, y, 1, 1);
          hit[part] = hit[part]?.expandToInclude(dot) ?? dot;
        }
      }
      for (final part in drawing.active) {
        final r = hit[part.partId]!;
        expect(
          r.shortestSide * scale,
          greaterThanOrEqualTo(64),
          reason: '${item.itemId} ${part.partId}',
        );
      }
    }
  });

  group('play area', () {
    testWidgets('colouring like the model answers once', (tester) async {
      final t = first(_easy);
      final chosen = await pumpArea(tester, _preset, t, content: pictures);
      for (final p in t.drawing.active) {
        expect(chosen, isEmpty);
        await _paint(tester, p.color.name, p.partId);
      }
      expect(chosen, [_preset.answerOf(t)]);
    });

    testWidgets('a full picture that differs is one calm wrong attempt', (
      tester,
    ) async {
      final t = first(_easy);
      final chosen = await pumpArea(tester, _preset, t, content: pictures);
      final parts = t.drawing.active;
      // Every part in the colour of the next one.
      for (var i = 0; i < parts.length; i++) {
        await _paint(
          tester,
          parts[(i + 1) % parts.length].color.name,
          parts[i].partId,
        );
      }
      expect(chosen, hasLength(1));
      expect(
        _preset.evaluate(t, chosen.single).errorType,
        ColoringPreset.partDiffers,
      );
      // Putting it right part by part is not another wrong attempt.
      for (final p in parts) {
        await _paint(tester, p.color.name, p.partId);
      }
      expect(chosen, hasLength(2));
      expect(chosen.last, _preset.answerOf(t));
    });

    testWidgets('a full picture that differs shows one part to look at again '
        '(C86)', (tester) async {
      final t = first(_easy);
      await pumpArea(tester, _preset, t, content: pictures);
      Set<String> lit() => tester
          .widget<DrawingView>(
            find.descendant(
              of: find.byKey(const Key('coloringPicture')),
              matching: find.byType(DrawingView),
            ),
          )
          .highlight;
      final parts = t.drawing.active;
      for (var i = 0; i < parts.length; i++) {
        expect(lit(), isEmpty);
        await _paint(
          tester,
          parts[(i + 1) % parts.length].color.name,
          parts[i].partId,
        );
      }
      expect(lit(), {parts.first.partId});
      // The pulse ends by itself.
      await tester.pumpAndSettle();
      for (final p in parts) {
        expect(lit(), {p.partId});
        await _paint(tester, p.color.name, p.partId);
      }
      expect(lit(), isEmpty);
    });

    testWidgets('free: the tick ends it, once something is coloured', (
      tester,
    ) async {
      final t = first(_free);
      final chosen = await pumpArea(tester, _preset, t, content: pictures);
      expect(find.byKey(const Key('coloringModel')), findsNothing);
      await tester.tap(
        find.byKey(const Key('coloringFinish')),
        warnIfMissed: false,
      );
      expect(chosen, isEmpty);
      final part = t.drawing.active.first.partId;
      await _paint(tester, 'purple', part);
      await _paint(tester, 'blue', part);
      expect(chosen, isEmpty);
      await tester.tap(find.byKey(const Key('coloringFinish')));
      expect(chosen, ['finished+$part=blue']);
    });

    testWidgets('modelling: each part gets its colour with one tap', (
      tester,
    ) async {
      final t = first(_medium);
      final chosen = await pumpArea(
        tester,
        _preset,
        t,
        content: pictures,
        phase: RunnerPhase.modelling,
        hint: 4,
      );
      for (final p in t.drawing.active) {
        await _tapPart(tester, p.partId);
      }
      expect(chosen, [_preset.answerOf(t)]);
    });

    testWidgets('a screen reader hears the part and its colour', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final t = first(_medium);
      await pumpArea(tester, _preset, t, content: pictures);
      final part = t.drawing.active.first;
      final blank = tester
          .getSemantics(find.byKey(Key('coloringPart_${part.partId}')))
          .label;
      await _paint(tester, part.color.name, part.partId);
      final coloured = tester
          .getSemantics(find.byKey(Key('coloringPart_${part.partId}')))
          .label;
      expect(blank, isNotEmpty);
      expect(coloured, isNot(blank));
      expect(coloured, contains('pink'));
      semantics.dispose();
    });

    testWidgets('a switch reaches the pots, the parts and the tick', (
      tester,
    ) async {
      final chosen = await pumpArea(
        tester,
        _preset,
        first(_free),
        content: pictures,
        access: const MotorAccess(scan: SwitchScanMode.step),
      );
      await _scanUntil(tester, () => chosen.isNotEmpty);
      expect(chosen.single, startsWith('finished+'));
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
