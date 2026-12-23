import 'dart:math';

import 'package:binaa_engine_scene/binaa_engine_scene.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'scene_test_utils.dart';

const _id = 'ACT-SPOT_DIFFERENCE-0001';
const _set = 'CS-SHAPES-01';

Matcher _errorAt(String path) =>
    throwsA(isA<ActivityDataException>().having((e) => e.path, 'path', path));

void main() {
  const preset = SpotDifferencePreset();
  final shapes = contentSet(_set);

  group('preset', () {
    test('the demo activity resolves; texts in both locales', () {
      final registry = EngineRegistry();
      registerSceneFamily(registry);
      expect(registry.resolve(activity(_id), shapes), same(preset));
      expect(preset.familyId, 'F4_SCENE');
      for (final locale in ['ar', 'en']) {
        expect(strings(locale, _id, _set).has('instruction'), isTrue);
      }
    });

    test('parameter errors', () {
      void bad(Map<String, Object?> params, String path, {int? qc}) => expect(
        () => preset.validate(
          activity(_id, engineParams: params, questionCount: qc),
          shapes,
        ),
        _errorAt(path),
      );
      bad({'itemCount': 3, 'differenceCount': 1}, 'engineParams.itemCount');
      bad({
        'itemCount': 6,
        'differenceCount': 6,
      }, 'engineParams.differenceCount');
      bad({
        'itemCount': 6,
        'differenceCount': 0,
      }, 'engineParams.differenceCount');
      bad({
        'itemCount': 6,
        'differenceCount': 2,
        'changes': ['flip'],
      }, 'engineParams.changes[0]');
      bad({
        'itemCount': 6,
        'differenceCount': 2,
        'changes': ['swap', 'swap'],
      }, 'engineParams.changes[1]');
      bad({'itemCount': 6, 'differenceCount': 4}, 'questionCount', qc: 6);
      expect(
        () => preset.validate(
          activity(
            _id,
            engineParams: {'itemCount': 4, 'differenceCount': 2},
            questionCount: 2,
            contentRef: {
              'contentSetId': _set,
              'selection': 'random',
              'itemTags': {'shape': 'circle'},
            },
          ),
          shapes,
        ),
        _errorAt('engineParams.itemCount'),
      );
    });

    test('recolorOf: same shape, other colour', () {
      final circle = shapes.item('shape_circle_purple');
      final other = SpotDifferencePreset.recolorOf(circle, shapes.items)!;
      expect(other.tags['shape'], 'circle');
      expect(other.tags['color'], isNot('purple'));
    });

    test('plan: boards with the asked differences; changes really differ', () {
      for (var seed = 0; seed < 30; seed++) {
        final trials = preset.planTrials(activity(_id), shapes, Random(seed));
        expect(trials, hasLength(6));
        final boards = {for (final t in trials) t.board};
        expect(boards, hasLength(2));
        for (final board in boards) {
          expect(board.original, hasLength(6));
          expect(board.changes, hasLength(3));
          final ids = {for (final p in board.original) p.itemId};
          expect(ids, hasLength(6));
          for (final MapEntry(:key, :value) in board.changes.entries) {
            final before = board.placement(key).itemId;
            expect(value, isNot(before));
            switch (board.kinds[key]!) {
              case DifferenceKind.missing:
                expect(value, isNull);
              case DifferenceKind.swap:
                expect(ids.contains(value), isFalse);
              case DifferenceKind.recolor:
                expect(
                  shapes.item(value!).tags['shape'],
                  shapes.item(before).tags['shape'],
                );
            }
          }
        }
      }
    });

    test('two differences never look like one thing that moved (C99)', () {
      bool alike(ContentItem a, ContentItem b) =>
          a.tags['shape'] == b.tags['shape'] ||
          a.tags['color'] == b.tags['color'];
      for (final id in [_id, 'ACT-SPOT_DIFFERENCE-0002']) {
        for (var seed = 0; seed < 200; seed++) {
          final boards = {
            for (final t in preset.planTrials(
              activity(id),
              shapes,
              Random(seed),
            ))
              t.board,
          };
          for (final b in boards) {
            expect(b.changes, hasLength(3));
            final first = {for (final p in b.original) p.itemId};
            final gone = [
              for (final e in b.changes.entries)
                if (e.value == null) shapes.item(b.placement(e.key).itemId),
            ];
            final came = [
              for (final v in b.changes.values)
                if (v != null) shapes.item(v),
            ];
            expect(came.toSet(), hasLength(came.length), reason: '$id $seed');
            for (final c in came) {
              expect(first, isNot(contains(c.itemId)), reason: '$id $seed');
              for (final g in gone) {
                expect(alike(c, g), isFalse, reason: '$id $seed');
              }
            }
          }
        }
      }
    });

    test('only recolour: every difference is a colour change', () {
      final config = activity(
        _id,
        engineParams: {
          'itemCount': 6,
          'differenceCount': 3,
          'changes': ['recolor'],
        },
      );
      preset.validate(config, shapes);
      for (var seed = 0; seed < 20; seed++) {
        final trials = preset.planTrials(config, shapes, Random(seed));
        expect(trials, hasLength(6));
        expect(
          trials.first.board.kinds.values,
          everyElement(DifferenceKind.recolor),
        );
      }
    });

    test('judging: differences in any order; found or same = miss_tap', () {
      final trials = preset.planTrials(activity(_id), shapes, Random(4));
      final board = trials.first.board;
      final diffs = board.changes.keys.toList();
      // The last difference first.
      expect(preset.answerOf(trials[0]), diffs.first);
      expect(preset.evaluate(trials[0], diffs.last).correct, isTrue);
      expect(trials[0].placementId, diffs.last);
      expect(board.isFound(diffs.last), isTrue);
      final again = preset.evaluate(trials[1], diffs.last);
      expect(again.errorType, SpotDifferencePreset.missTap);
      final same = board.original.firstWhere(
        (p) => !board.isDifference(p.placementId),
      );
      expect(
        preset.evaluate(trials[1], same.placementId).errorType,
        SpotDifferencePreset.missTap,
      );
      expect(preset.evaluate(trials[1], diffs.first).correct, isTrue);
      expect(board.unfound, [diffs[1]]);
      expect(preset.answerOf(trials[2]), diffs[1]);
    });
  });

  group('play area', () {
    testWidgets('side by side on a tablet, original at the start edge; '
        'stacked on a narrow phone', (tester) async {
      final trial = preset.planTrials(activity(_id), shapes, Random(1)).first;
      for (final locale in ['ar', 'en']) {
        await pumpArea(
          tester,
          (context) => preset.buildPlayArea(
            context,
            props(trial, shapes, strings(locale, _id, _set), []),
          ),
          locale: locale,
        );
        final original = centreOf(tester, 'differenceOriginal');
        final changed = centreOf(tester, 'differenceChanged');
        expect(original.dy, changed.dy);
        expect(
          locale == 'ar' ? original.dx > changed.dx : original.dx < changed.dx,
          isTrue,
        );
      }
      await pumpArea(
        tester,
        (context) => preset.buildPlayArea(
          context,
          props(trial, shapes, strings('ar', _id, _set), []),
        ),
        size: const Size(360, 640),
      );
      expect(
        centreOf(tester, 'differenceOriginal').dy,
        lessThan(centreOf(tester, 'differenceChanged').dy),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tap on either picture reports the place; found ones are '
        'marked in both and no longer tappable', (tester) async {
      final trials = preset.planTrials(activity(_id), shapes, Random(2));
      final board = trials.first.board;
      final diff = board.changes.keys.first;
      preset.evaluate(trials[0], diff);
      final taps = <String>[];
      await pumpArea(
        tester,
        (context) => preset.buildPlayArea(
          context,
          props(trials[1], shapes, strings('en', _id, _set), taps),
        ),
        locale: 'en',
      );
      expect(find.byKey(const Key('sceneMark_found')), findsNWidgets(2));
      final places = find.byKey(Key('scenePlace_$diff'));
      expect(places, findsNWidgets(2));
      await tester.tap(places.first, warnIfMissed: false);
      expect(taps, isEmpty);
      final next = board.unfound.first;
      await tester.tap(find.byKey(Key('scenePlace_$next')).last);
      await tester.tap(find.byKey(Key('scenePlace_$next')).first);
      expect(taps, [next, next]);
    });

    testWidgets('hints: 2 frames a quarter in both, 3 and 4 mark the place '
        'in both pictures', (tester) async {
      final trial = preset.planTrials(activity(_id), shapes, Random(3)).first;
      Future<void> pumpWith(RunnerPhase phase, int hint) => pumpArea(
        tester,
        (context) => preset.buildPlayArea(
          context,
          props(
            trial,
            shapes,
            strings('ar', _id, _set),
            [],
            phase: phase,
            hintLevel: hint,
          ),
        ),
      );
      await pumpWith(RunnerPhase.play, 2);
      expect(find.byKey(const Key('sceneSpotlight')), findsNWidgets(2));
      await pumpWith(RunnerPhase.play, 3);
      expect(find.byKey(const Key('sceneMark_ring')), findsNWidgets(2));
      await pumpWith(RunnerPhase.modelling, 4);
      expect(find.byKey(const Key('sceneMark_modelled')), findsNWidgets(2));
    });
  });
}
