// UX U07, U17: the scene fills its space, touch areas never overlap, a
// touch means the nearest object, circles show the differences left.
import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_engine_scene/binaa_engine_scene.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'scene_test_utils.dart';

const _hidden = 'ACT-HIDDEN_OBJECTS-0001';
const _audio = 'ACT-AUDIO_INSTRUCTIONS-0001';
const _spot = 'ACT-SPOT_DIFFERENCE-0001';

/// Play areas of the player in landscape: with the character beside the
/// board, and over the full width when the player hides it.
const _areas = <String, Size>{
  '360x800 phone': Size(556, 141),
  '360x800 phone, full width': Size(730, 141),
  'iPhone': Size(527, 159),
  'iPhone, full width': Size(760, 159),
  'Android tablet': Size(927, 433),
  'Android tablet, full width': Size(1180, 433),
  'iPad 11': Size(862, 471),
  'iPad 13': Size(1000, 669),
};

/// Touch areas of all items under [panel].
Map<String, Rect> _touchAreas(WidgetTester tester, Finder panel) {
  final places = find.descendant(
    of: panel,
    matching: find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('scenePlace_'),
    ),
  );
  return {
    for (final e in places.evaluate())
      (e.widget.key! as ValueKey<String>).value: tester.getRect(
        find.descendant(of: panel, matching: find.byKey(e.widget.key!)),
      ),
  };
}

void _checkPanel(WidgetTester tester, String key, String reason) {
  final panel = find.byKey(Key(key));
  final frame = tester.getRect(panel).inflate(0.01);
  final areas = _touchAreas(tester, panel).values.toList();
  expect(areas, isNotEmpty);
  for (var i = 0; i < areas.length; i++) {
    expect(
      areas[i].shortestSide,
      greaterThanOrEqualTo(BinaaSizes.childTouchTarget),
      reason: '$reason: touch area too small',
    );
    expect(frame.contains(areas[i].topLeft), isTrue, reason: reason);
    expect(frame.contains(areas[i].bottomRight), isTrue, reason: reason);
    for (var k = i + 1; k < areas.length; k++) {
      expect(
        areas[i].deflate(0.01).overlaps(areas[k]),
        isFalse,
        reason: '$reason: touch areas overlap',
      );
    }
  }
}

void main() {
  final objects = contentSet('CS-OBJECTS-01');
  final shapes = contentSet('CS-SHAPES-01');

  Future<List<String>> show(
    WidgetTester tester,
    EnginePreset<Trial> preset,
    Trial trial,
    String activityId,
    Size area, {
    String locale = 'ar',
  }) async {
    final taps = <String>[];
    final isSpot = activityId == _spot;
    final setId = isSpot ? 'CS-SHAPES-01' : 'CS-OBJECTS-01';
    await pumpArea(
      tester,
      (context) => preset.buildPlayArea(
        context,
        props(
          trial,
          isSpot ? shapes : objects,
          strings(locale, activityId, setId),
          taps,
        ),
      ),
      locale: locale,
      size: area,
    );
    expect(tester.takeException(), isNull);
    return taps;
  }

  for (final MapEntry(key: name, value: area) in _areas.entries) {
    testWidgets('$name: touch areas are large and never overlap', (
      tester,
    ) async {
      for (var seed = 0; seed < 6; seed++) {
        const hidden = HiddenObjectsPreset();
        final h = hidden.planTrials(activity(_hidden), objects, Random(seed));
        await show(tester, hidden, h.first, _hidden, area);
        _checkPanel(tester, 'hiddenScene', '$name hidden $seed');
        for (final id in h.first.scene.targetPlacementIds) {
          expect(find.byKey(Key('scenePlace_$id')), findsOneWidget);
        }

        const audio = AudioInstructionsPreset();
        final a = audio.planTrials(activity(_audio), objects, Random(seed));
        await show(tester, audio, a.first, _audio, area);
        _checkPanel(tester, 'audioScene', '$name audio $seed');
        for (final t in a) {
          expect(
            find.byKey(Key('scenePlace_${t.targetPlacementId}')),
            findsOneWidget,
          );
        }

        const spot = SpotDifferencePreset();
        final s = spot.planTrials(activity(_spot), shapes, Random(seed));
        await show(tester, spot, s.first, _spot, area);
        _checkPanel(tester, 'differenceOriginal', '$name spot $seed');
        _checkPanel(tester, 'differenceChanged', '$name spot $seed');
      }
    });

    testWidgets('$name: the scene uses the space it gets', (tester) async {
      const preset = HiddenObjectsPreset();
      final trial = preset
          .planTrials(activity(_hidden), objects, Random(1))
          .first;
      await show(tester, preset, trial, _hidden, area);
      final scene = tester.getSize(find.byKey(const Key('hiddenScene')));
      expect(
        scene.width * scene.height,
        greaterThan(area.width * area.height * 0.7),
      );
    });
  }

  testWidgets('phones show fewer things than tablets', (tester) async {
    const preset = HiddenObjectsPreset();
    final trial = preset
        .planTrials(activity(_hidden), objects, Random(1))
        .first;
    Future<int> shown(String area) async {
      await show(tester, preset, trial, _hidden, _areas[area]!);
      return _touchAreas(tester, find.byKey(const Key('hiddenScene'))).length;
    }

    expect(await shown('iPad 11'), 12);
    final phone = await shown('360x800 phone');
    expect(phone, lessThan(12));
    expect(phone, greaterThanOrEqualTo(5));
  });

  testWidgets('a touch beside an object goes to the nearest one', (
    tester,
  ) async {
    const preset = HiddenObjectsPreset();
    final trial = preset
        .planTrials(activity(_hidden), objects, Random(1))
        .first;
    final taps = await show(
      tester,
      preset,
      trial,
      _hidden,
      _areas['360x800 phone']!,
    );
    final panel = find.byKey(const Key('hiddenScene'));
    final frame = tester.getRect(panel);
    final areas = _touchAreas(tester, panel);
    final random = Random(7);
    for (var i = 0; i < 40; i++) {
      final at =
          frame.topLeft +
          Offset(
            1 + random.nextDouble() * (frame.width - 2),
            1 + random.nextDouble() * (frame.height - 2),
          );
      double far(Rect r) => (r.center - at).distance;
      final nearest = areas.entries.reduce(
        (a, b) => far(a.value) <= far(b.value) ? a : b,
      );
      taps.clear();
      await tester.tapAt(at);
      expect(
        taps,
        far(nearest.value) <= nearest.value.width
            ? [nearest.key.substring('scenePlace_'.length)]
            : isEmpty,
      );
    }
  });

  testWidgets('three empty circles fill as differences are found', (
    tester,
  ) async {
    const preset = SpotDifferencePreset();
    final trials = preset.planTrials(activity(_spot), shapes, Random(2));
    final board = trials.first.board;
    Finder dots(String state) => find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('counterDot_') &&
          (w.key! as ValueKey<String>).value.endsWith(state),
    );
    final handle = tester.ensureSemantics();
    for (var found = 0; found < 3; found++) {
      await show(
        tester,
        preset,
        trials[found],
        _spot,
        _areas['iPhone']!,
        locale: 'en',
      );
      expect(dots('todo'), findsNWidgets(3 - found));
      expect(dots('done'), findsNWidgets(found));
      expect(
        find.bySemanticsLabel('Differences found: $found of 3'),
        findsOneWidget,
      );
      preset.evaluate(trials[found], board.unfound.first);
    }
    handle.dispose();
  });

  test('the sentence asks for all differences in both pictures', () {
    for (final locale in ['ar', 'en']) {
      final s = strings(locale, _spot, 'CS-SHAPES-01');
      for (final child in Addressee.values) {
        final text = s.text('instruction', addressee: child);
        expect(
          text,
          contains(locale == 'ar' ? 'بين الصورتين' : 'two pictures'),
        );
        expect(text, contains(locale == 'ar' ? 'ثلاثة' : '3'));
      }
    }
  });
}
