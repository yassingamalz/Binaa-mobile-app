import 'dart:math';

import 'package:binaa_engine_scene/binaa_engine_scene.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'scene_test_utils.dart';

const _id = 'ACT-AUDIO_INSTRUCTIONS-0001';
const _set = 'CS-OBJECTS-01';

Matcher _errorAt(String path) =>
    throwsA(isA<ActivityDataException>().having((e) => e.path, 'path', path));

void main() {
  const preset = AudioInstructionsPreset();
  final objects = contentSet(_set);
  final demoParams = activity(_id).engineParams;

  group('preset', () {
    test('the demo activity resolves; its instruction is spoken', () {
      final registry = EngineRegistry();
      registerSceneFamily(registry);
      expect(registry.resolve(activity(_id), objects), same(preset));
      expect(preset.familyId, 'F4_SCENE');
      // Draft voices (BK-119).
      for (final i in activity(_id).instructions.values) {
        expect(i.audio, endsWith('/audio/instr/instr_audio_instructions.mp3'));
      }
    });

    test('every command text exists in both locales, per child in Arabic', () {
      final commands = AudioInstructionsPreset.params(activity(_id)).commands;
      expect(commands, hasLength(3));
      for (final locale in ['ar', 'en']) {
        final s = strings(locale, _id, _set);
        for (final c in commands) {
          expect(s.has(c.textKey), isTrue, reason: '$locale ${c.textKey}');
        }
      }
      final ar = contentJson('ar/activities/$_id.json')! as Map;
      for (final c in commands) {
        expect((ar[c.textKey] as Map).keys, containsAll(['boy', 'girl']));
      }
    });

    test('parameter errors', () {
      void bad(Map<String, Object?> params, String path, {int? qc}) => expect(
        () => preset.validate(
          activity(_id, engineParams: params, questionCount: qc),
          objects,
        ),
        _errorAt(path),
      );
      final commands = demoParams['commands']! as List;
      bad({
        'commands': [
          {'text': 'cmd_cup', 'target': 'household_cup', 'actionType': 'drag'},
        ],
        'distractorCount': 3,
      }, 'engineParams.commands[0].actionType');
      bad({
        'commands': [
          {'text': 'a', 'target': 'household_cup'},
          {'text': 'b', 'target': 'household_cup'},
        ],
        'distractorCount': 3,
      }, 'engineParams.commands[1].target');
      bad({
        'commands': [
          {'text': 'a', 'target': 'household_rocket'},
        ],
        'distractorCount': 3,
      }, 'engineParams.commands[0].target');
      bad({
        'commands': commands,
        'distractorCount': 0,
      }, 'engineParams.distractorCount');
      bad({
        'commands': commands,
        'distractorCount': 13,
      }, 'engineParams.distractorCount');
      bad({
        'commands': <Object>[],
        'distractorCount': 3,
      }, 'engineParams.commands');
      bad({'commands': commands, 'distractorCount': 3}, 'questionCount', qc: 4);
    });

    test('plan: each command once per round on one scene, targets present', () {
      for (var seed = 0; seed < 20; seed++) {
        final trials = preset.planTrials(
          activity(_id, questionCount: 6),
          objects,
          Random(seed),
        );
        expect(trials, hasLength(6));
        for (final round in [0, 1]) {
          final part = trials.sublist(round * 3, round * 3 + 3);
          expect(
            {for (final t in part) t.command.targetItemId},
            {'household_cup', 'vehicle_car', 'animal_cat'},
          );
          expect(
            part.every((t) => identical(t.placements, part.first.placements)),
            isTrue,
          );
          expect(part.first.placements, hasLength(8));
          for (final t in part) {
            expect(t.placement(t.targetPlacementId).itemId, t.itemId);
            expect(
              t.placements.where((p) => p.itemId == t.itemId),
              hasLength(1),
            );
          }
        }
      }
    });

    test('judging: the named object is right, another is wrong_object', () {
      final trial = preset.planTrials(activity(_id), objects, Random(2)).first;
      expect(preset.evaluate(trial, trial.targetPlacementId).correct, isTrue);
      final other = trial.placements.firstWhere(
        (p) => p.placementId != trial.targetPlacementId,
      );
      final r = preset.evaluate(trial, other.placementId);
      expect(r.correct, isFalse);
      expect(r.errorType, AudioInstructionsPreset.wrongObject);
      expect(r.errorDetail, other.itemId);
      expect(preset.answerOf(trial), trial.targetPlacementId);
    });
  });

  group('play area', () {
    final trials = preset.planTrials(activity(_id), objects, Random(5));

    testWidgets('the command is shown for the child; a tap reports the place', (
      tester,
    ) async {
      final taps = <String>[];
      final trial = trials.first;
      final ar = strings('ar', _id, _set);
      await pumpArea(
        tester,
        (context) => preset.buildPlayArea(
          context,
          props(trial, objects, ar, taps, addressee: Addressee.girl),
        ),
      );
      expect(
        find.text(ar.text(trial.command.textKey, addressee: Addressee.girl)),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(Key('scenePlace_${trial.targetPlacementId}')),
      );
      expect(taps, [trial.targetPlacementId]);
    });

    testWidgets('no taps during feedback; hints 2–4', (tester) async {
      final taps = <String>[];
      final trial = trials.first;
      final en = strings('en', _id, _set);
      Future<void> pumpWith(RunnerPhase phase, int hint) => pumpArea(
        tester,
        (context) => preset.buildPlayArea(
          context,
          props(trial, objects, en, taps, phase: phase, hintLevel: hint),
        ),
        locale: 'en',
      );
      await pumpWith(RunnerPhase.feedbackCorrect, 0);
      await tester.tap(
        find.byKey(Key('scenePlace_${trial.targetPlacementId}')),
        warnIfMissed: false,
      );
      expect(taps, isEmpty);
      expect(find.byKey(const Key('sceneMark_found')), findsOneWidget);
      await pumpWith(RunnerPhase.play, 2);
      expect(find.byKey(const Key('sceneSpotlight')), findsOneWidget);
      await pumpWith(RunnerPhase.play, 3);
      expect(find.byKey(const Key('sceneMark_ring')), findsOneWidget);
      await pumpWith(RunnerPhase.modelling, 4);
      expect(find.byKey(const Key('sceneMark_modelled')), findsOneWidget);
      await tester.tap(
        find.byKey(Key('scenePlace_${trial.targetPlacementId}')),
      );
      expect(taps, [trial.targetPlacementId]);
    });

    testWidgets('fits a narrow phone', (tester) async {
      await pumpArea(
        tester,
        (context) => preset.buildPlayArea(
          context,
          props(trials.first, objects, strings('ar', _id, _set), []),
        ),
        size: const Size(360, 520),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byKey(const Key('audioScene'))).width,
        lessThanOrEqualTo(360),
      );
    });
  });
}
