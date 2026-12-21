import 'dart:math';

import 'package:benaa_engine_scene/benaa_engine_scene.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'scene_test_utils.dart';

const _id = 'ACT-HIDDEN_OBJECTS-0001';
const _set = 'CS-OBJECTS-01';

void main() {
  const preset = HiddenObjectsPreset();
  final objects = contentSet(_set);

  group('preset', () {
    test('the demo activity resolves; family F4, catalog skills', () {
      final registry = EngineRegistry();
      registerSceneFamily(registry);
      expect(registry.resolve(activity(_id), objects), same(preset));
      expect(preset.familyId, 'F4_SCENE');
      expect(HiddenObjectsPreset.id.value, 'ENG.HIDDEN_OBJECTS');
      expect(activity(_id).reviewStatus.wire, 'draft');
    });

    test('texts in both locales; the instruction is addressed per child', () {
      for (final locale in ['ar', 'en']) {
        final s = strings(locale, _id, _set);
        expect(s.has('title'), isTrue);
        expect(s.has('instruction'), isTrue);
      }
      final ar = contentJson('ar/activities/$_id.json')! as Map;
      expect((ar['instruction'] as Map).keys, containsAll(['boy', 'girl']));
    });

    test('parameter errors', () {
      void bad(Map<String, Object?> params, String field, {int? qc}) => expect(
        () => preset.validate(
          activity(_id, engineParams: params, questionCount: qc),
          objects,
        ),
        throwsA(
          isA<ActivityDataException>().having((e) => e.path, 'path', field),
        ),
      );
      bad({'targetCount': 6, 'distractorCount': 4}, 'engineParams.targetCount');
      bad({'targetCount': 0, 'distractorCount': 4}, 'engineParams.targetCount');
      bad({
        'targetCount': 2,
        'distractorCount': 17,
      }, 'engineParams.distractorCount');
      bad({'distractorCount': 4}, 'engineParams.targetCount');
      bad({'targetCount': 4, 'distractorCount': 4}, 'questionCount', qc: 6);
      expect(
        () => preset.validate(
          activity(
            _id,
            engineParams: {'targetCount': 3, 'distractorCount': 4},
            questionCount: 3,
            contentRef: {
              'contentSetId': _set,
              'selection': 'random',
              'itemTags': {'name': 'cup'},
            },
          ),
          objects,
        ),
        throwsA(isA<ActivityDataException>()),
      );
    });

    test('plan: one trial per target, scenes shared, items spread', () {
      for (var seed = 0; seed < 20; seed++) {
        final trials = preset.planTrials(activity(_id), objects, Random(seed));
        expect(trials, hasLength(6));
        for (final s in [0, 1]) {
          final scene = trials[s * 3].scene;
          expect(scene.sceneIndex, s);
          for (var k = 0; k < 3; k++) {
            expect(identical(trials[s * 3 + k].scene, scene), isTrue);
            expect(trials[s * 3 + k].targetIndex, k);
          }
          expect(scene.placements, hasLength(12));
          final targets = {
            for (final id in scene.targetPlacementIds)
              scene.placement(id).itemId,
          };
          expect(targets, hasLength(3));
          final others = scene.placements
              .where((p) => !scene.targetPlacementIds.contains(p.placementId))
              .map((p) => p.itemId);
          expect(others.where(targets.contains), isEmpty);
          for (final p in scene.placements) {
            expect(p.x, inInclusiveRange(0, 1));
            expect(p.y, inInclusiveRange(0, 1));
          }
        }
      }
      String plan(int seed) => [
        for (final t in preset.planTrials(activity(_id), objects, Random(seed)))
          t.itemId,
      ].join(',');
      expect(plan(4), plan(4));
    });

    test('judging: the target is right, another item is miss_tap', () {
      final trial = preset.planTrials(activity(_id), objects, Random(1)).first;
      expect(preset.evaluate(trial, trial.targetPlacementId).correct, isTrue);
      expect(preset.answerOf(trial), trial.targetPlacementId);
      final other = trial.scene.placements.last.placementId;
      final r = preset.evaluate(trial, other);
      expect(r.correct, isFalse);
      expect(r.errorType, HiddenObjectsPreset.missTap);
    });
  });

  group('play area', () {
    final trials = preset.planTrials(activity(_id), objects, Random(3));
    final ar = strings('ar', _id, _set);

    testWidgets('tapping an item reports its place; found targets stay '
        'marked and cannot be tapped again', (tester) async {
      final taps = <String>[];
      final trial = trials[1];
      await pumpArea(
        tester,
        (context) =>
            preset.buildPlayArea(context, props(trial, objects, ar, taps)),
      );
      expect(find.byKey(const Key('hiddenStrip')), findsOneWidget);
      expect(find.byKey(const Key('hiddenFound_0')), findsOneWidget);
      expect(find.byKey(const Key('hiddenFound_1')), findsNothing);
      await tester.tap(
        find.byKey(Key('scenePlace_${trial.targetPlacementId}')),
      );
      final found = trial.scene.targetPlacementIds.first;
      await tester.tap(
        find.byKey(Key('scenePlace_$found')),
        warnIfMissed: false,
      );
      expect(taps, [trial.targetPlacementId]);
      // Every place is at least 48 dp.
      for (final p in trial.scene.placements) {
        final size = tester.getSize(
          find.byKey(Key('scenePlace_${p.placementId}')),
        );
        expect(size.width, greaterThanOrEqualTo(48));
      }
      expect(find.byKey(const Key('sceneMark_found')), findsOneWidget);
    });

    testWidgets('the strip starts at the start edge (right in Arabic)', (
      tester,
    ) async {
      for (final locale in ['ar', 'en']) {
        await pumpArea(
          tester,
          (context) => preset.buildPlayArea(
            context,
            props(trials[0], objects, strings(locale, _id, _set), []),
          ),
          locale: locale,
        );
        final first = centreOf(tester, 'hiddenTarget_0').dx;
        final last = centreOf(tester, 'hiddenTarget_2').dx;
        expect(locale == 'ar' ? first > last : first < last, isTrue);
      }
    });

    testWidgets('the scene is not mirrored in Arabic', (tester) async {
      final place = trials[0].scene.placements.first.placementId;
      await pumpArea(
        tester,
        (context) => preset.buildPlayArea(
          context,
          props(trials[0], objects, strings('en', _id, _set), []),
        ),
        locale: 'en',
      );
      final en = centreOf(tester, 'scenePlace_$place');
      await pumpArea(
        tester,
        (context) =>
            preset.buildPlayArea(context, props(trials[0], objects, ar, [])),
      );
      expect(centreOf(tester, 'scenePlace_$place'), en);
    });

    testWidgets('hints: 2 frames a quarter, 3 rings the target, 4 models it; '
        'a wrong tap gets a calm ring', (tester) async {
      final trial = trials[0];
      Future<void> pumpWith({
        int hint = 0,
        RunnerPhase phase = RunnerPhase.play,
        String? wrong,
      }) => pumpArea(
        tester,
        (context) => preset.buildPlayArea(
          context,
          props(
            trial,
            objects,
            ar,
            [],
            hintLevel: hint,
            phase: phase,
            wrongOptionId: wrong,
          ),
        ),
      );
      await pumpWith();
      expect(find.byKey(const Key('sceneSpotlight')), findsNothing);
      await pumpWith(hint: 2);
      expect(find.byKey(const Key('sceneSpotlight')), findsOneWidget);
      expect(find.byKey(const Key('sceneMark_ring')), findsNothing);
      await pumpWith(hint: 3);
      expect(find.byKey(const Key('sceneMark_ring')), findsOneWidget);
      await pumpWith(hint: 4, phase: RunnerPhase.modelling);
      expect(find.byKey(const Key('sceneMark_modelled')), findsOneWidget);
      await pumpWith(
        phase: RunnerPhase.feedbackTryAgain,
        wrong: trial.scene.placements.last.placementId,
      );
      expect(find.byKey(const Key('sceneMark_tryAgain')), findsOneWidget);
    });

    testWidgets('switch access reaches the scene items', (tester) async {
      final taps = <String>[];
      await pumpArea(
        tester,
        (context) =>
            preset.buildPlayArea(context, props(trials[0], objects, ar, taps)),
        access: const MotorAccess(scan: SwitchScanMode.step),
      );
      await tester.pump();
      expect(find.byKey(const Key('scanFocusRing')), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(taps, hasLength(1));
    });
  });
}
