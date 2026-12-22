import 'dart:math';

import 'package:binaa_engine_build_steps/binaa_engine_build_steps.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const _preset = BuildStepsPreset();
const _easy = 'ACT-BUILD_STEPS-0001';
const _extras = 'ACT-BUILD_STEPS-0002';
const _dress = 'ACT-BUILD_STEPS-0003';

Finder _part(String id) => find.byKey(Key('buildPart_$id'));
Finder _placed(String id) => find.byKey(Key('buildPlaced_$id'));

void main() {
  final builds = demoSet('CS-BUILDS-01');
  BuildStepsTrial first(String id) =>
      _preset.planTrials(demoActivity(id), builds, Random(1)).first;

  group('preset', () {
    test('params are checked', () {
      void bad(Object? builds_, String path) => expect(
        () => _preset.validate(
          demoActivity(_easy, params: {'builds': builds_}),
          builds,
        ),
        dataError(path),
      );
      for (final id in [_easy, _extras, _dress]) {
        _preset.validate(demoActivity(id), builds);
      }
      const at = 'engineParams.builds[0]';
      bad(<Object?>[], 'engineParams.builds');
      bad([
        {'item': 'household_spoon'},
      ], '$at.item');
      bad([
        {
          'item': 'build_tower',
          'extras': ['moon'],
        },
      ], '$at.extras[0]');
      bad([
        {
          'item': 'build_sandwich',
          'extras': ['household_spoon', 'clothes_hat'],
        },
      ], at);
    });

    test('evaluate: the order counts, or only the choice', () {
      final plant = first(_extras);
      final right = plant.steps;
      String error(BuildStepsTrial t, List<String> parts) =>
          _preset.evaluate(t, BuildStepsTrial.optionOf(parts)).errorType!;
      expect(_preset.evaluate(plant, _preset.answerOf(plant)).correct, isTrue);
      expect(error(plant, right.reversed.toList()), BuildStepsPreset.tooEarly);
      expect(error(plant, ['household_spoon']), BuildStepsPreset.notNeeded);

      final clothes = first(_dress);
      expect(
        _preset
            .evaluate(clothes, BuildStepsTrial.optionOf(clothes.steps.reversed))
            .correct,
        isTrue,
      );
      expect(error(clothes, ['clothes_jacket']), BuildStepsPreset.notNeeded);
      // Not finished, or a part twice.
      expect(_preset.evaluate(clothes, clothes.steps.first).correct, isFalse);
      expect(
        _preset
            .evaluate(
              clothes,
              BuildStepsTrial.optionOf([...clothes.steps, clothes.steps.first]),
            )
            .correct,
        isFalse,
      );
    });
  });

  group('play area', () {
    testWidgets('parts add up on the stage; a wrong one stays out', (
      tester,
    ) async {
      final t = first(_extras);
      final chosen = await pumpArea(tester, _preset, t, content: builds);
      for (final id in t.tray) {
        expect(tester.getSize(_part(id)).shortestSide, greaterThan(63.9));
      }
      await tester.tap(_part('household_spoon'));
      expect(chosen, ['household_spoon']);
      await tester.tap(_part(t.steps.last));
      expect(chosen, ['household_spoon', t.steps.last]);
      expect(_placed(t.steps.last), findsNothing);
      for (final id in t.steps) {
        await tester.tap(_part(id));
        await tester.pumpAndSettle();
        expect(_placed(id), findsOneWidget);
      }
      expect(chosen.last, _preset.answerOf(t));
      expect(chosen, hasLength(3));
    });

    testWidgets('a part can be dragged to the stage (ar)', (tester) async {
      final t = first(_easy);
      final chosen = await pumpArea(
        tester,
        _preset,
        t,
        content: builds,
        rtl: true,
      );
      final stage = tester.getCenter(find.byKey(const Key('buildStage')));
      for (final id in t.steps) {
        await tester.dragFrom(
          tester.getCenter(_part(id)),
          stage - tester.getCenter(_part(id)),
        );
        await tester.pumpAndSettle();
      }
      expect(chosen, [_preset.answerOf(t)]);
    });

    testWidgets('clothes go on in any order', (tester) async {
      final t = first(_dress);
      final chosen = await pumpArea(tester, _preset, t, content: builds);
      for (final id in t.steps.reversed) {
        await tester.tap(_part(id));
        await tester.pumpAndSettle();
      }
      expect(chosen, [BuildStepsTrial.optionOf(t.steps.reversed)]);
    });

    testWidgets('the place shows from the config or hint 2', (tester) async {
      final place = find.byKey(const Key('buildPlace'));
      await pumpArea(tester, _preset, first(_easy), content: builds);
      expect(place, findsOneWidget);
      await pumpArea(tester, _preset, first(_extras), content: builds);
      expect(place, findsNothing);
      await pumpArea(tester, _preset, first(_extras), content: builds, hint: 2);
      expect(place, findsOneWidget);
    });

    testWidgets('modelling: only the next part can be taken', (tester) async {
      final t = first(_extras);
      final chosen = await pumpArea(
        tester,
        _preset,
        t,
        content: builds,
        phase: RunnerPhase.modelling,
        hint: 4,
      );
      await tester.tap(_part('household_spoon'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 400));
      expect(chosen, isEmpty);
      for (final id in t.steps) {
        await tester.tap(_part(id));
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(chosen, [_preset.answerOf(t)]);
    });

    testWidgets('a screen reader hears what is built', (tester) async {
      final semantics = tester.ensureSemantics();
      final t = first(_easy);
      await pumpArea(tester, _preset, t, content: builds);
      expect(find.bySemanticsLabel('long block'), findsOneWidget);
      await tester.tap(_part('block_long'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.byKey(const Key('buildStage'))).label,
        contains('long block'),
      );
      semantics.dispose();
    });

    testWidgets('a switch builds it', (tester) async {
      final t = first(_dress);
      final chosen = await pumpArea(
        tester,
        _preset,
        t,
        content: builds,
        access: const MotorAccess(scan: SwitchScanMode.step),
      );
      await _scanUntil(tester, () => chosen.any((o) => o.contains('>')));
      expect(_preset.evaluate(t, chosen.last).correct, isTrue);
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
