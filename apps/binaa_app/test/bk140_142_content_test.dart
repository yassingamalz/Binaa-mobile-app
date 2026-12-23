// BK-140, BK-141, BK-142: vehicles and where they move, where things come
// from and what belongs together, things of the home.
// - Every topic the user listed has its game; the six relations they named
//   are all there.
// - A child alone gets the games that need no new recording; the three that
//   ask with a word wait for it.
// - No question has a second right answer (over many seeds).
// - Every game opens without layout problems on the smallest phone in ar
//   and en and on a tablet.
// Goldens: every game (ar, phone_small and ipad11), two in the calm mode,
// and sheets of the new drawings (standard, calm, high contrast):
//   flutter test --update-goldens test/bk140_142_content_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_engine_pairing/binaa_engine_pairing.dart';
import 'package:binaa_engine_slots/binaa_engine_slots.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

const bk140Games = [
  'ACT-BUILD_STEPS-0201',
  'ACT-COUNTING-0201',
  'ACT-HIDDEN_OBJECTS-0201',
  'ACT-MATCH_RELATED-0202',
  'ACT-MATCH_RELATED-0203',
  'ACT-MATCH_RELATED-0204',
  'ACT-MATCH_RELATED-0205',
  'ACT-MATCH_RELATED-0206',
  'ACT-MEMORY_THINGS-0201',
  'ACT-MISSING_PART-0201',
  'ACT-OBJECT_FUNCTION-0201',
  'ACT-OBJECT_FUNCTION-0202',
  'ACT-SORT_ELECTRIC-0201',
  'ACT-SORT_PARTS-0201',
  'ACT-SORT_ROOMS-0201',
  'ACT-SORT_TRANSPORT-0201',
  'ACT-SORT_TRANSPORT-0202',
  'ACT-SORT_USES-0201',
  'ACT-SOUND_WORD-0201',
  'ACT-WHAT_IS_MISSING-0201',
];

/// Ask with a word that is not recorded yet.
const _waiting = {
  'ACT-OBJECT_FUNCTION-0201',
  'ACT-OBJECT_FUNCTION-0202',
  'ACT-SOUND_WORD-0201',
};

const _sets = [
  'CS-TRANSPORT-01',
  'CS-RELATIONS-01',
  'CS-HOME-01',
  'CS-HOME-02',
];

String _short(String id) => id.substring(4).toLowerCase().replaceAll('-', '_');

/// The app's loader on the bundled content and its real files.
ProviderContainer _container() {
  final c = ProviderContainer(
    overrides: [
      contentReaderProvider.overrideWithValue(readBundledContent),
      bundledContentFilesProvider.overrideWith(
        (ref) async => {
          for (final f in Directory(
            contentAssetRoot,
          ).listSync(recursive: true).whereType<File>())
            f.path.substring(contentAssetRoot.length),
        },
      ),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Future<LoadedActivity> _load(String id) =>
    _container().read(activityProvider(id).future);

/// The trials of [a] over many plans.
Iterable<Trial> _trials(LoadedActivity a) => [
  for (var seed = 0; seed < 40; seed++)
    ...a.preset.planTrials(a.config, a.content, Random(seed)),
];

void main() {
  setUpAll(loadTestFonts);

  test('all in the catalogue; three wait for their recordings', () async {
    expect(demoActivityIds, containsAll(bk140Games));
    for (final id in bk140Games) {
      final a = await _load(id);
      expect(a.config.difficulty, isIn(['D1', 'D2', 'D3']), reason: id);
      for (final (locale, child) in [
        (ContentLocale.ar, Addressee.boy),
        (ContentLocale.ar, Addressee.girl),
        (ContentLocale.en, Addressee.boy),
      ]) {
        // The others come by themselves when their words are recorded.
        if (!_waiting.contains(id)) {
          expect(a.needsReader(locale, child), isFalse, reason: id);
        }
      }
    }
  });

  test('the relations the user named: three games, both ways', () async {
    Future<Set<(String, String)>> pairs(String id) async {
      final a = await _load(id);
      // Every pair of the game is asked each time it is played.
      final once = a.preset.planTrials(a.config, a.content, Random(1));
      final asked = {
        for (final t in once.cast<MatchRelatedTrial>()) t.targetItemId,
      };
      expect(asked, hasLength(a.config.questionCount), reason: id);
      return {
        for (final t in _trials(a).cast<MatchRelatedTrial>())
          (
            t.targetItemId,
            t.options.firstWhere((o) => o.optionId == t.matchOptionId).itemId,
          ),
      };
    }

    const sources = {
      ('food_egg', 'bird_hen'),
      ('food_milk', 'animal_cow'),
      ('food_honey', 'source_bee'),
      ('fruit_apple', 'source_tree'),
    };
    const together = {
      ('thing_charger', 'thing_mobile'),
      ('thing_remote', 'thing_tv'),
      ('thing_pen', 'thing_notebook'),
      ('household_toothbrush', 'thing_toothpaste'),
    };
    expect(await pairs('ACT-MATCH_RELATED-0202'), sources);
    expect(await pairs('ACT-MATCH_RELATED-0203'), {
      ...together,
      ('thing_pillow', 'household_bed'),
      ('thing_broom', 'thing_dustpan'),
    });
    expect(await pairs('ACT-MATCH_RELATED-0204'), {
      for (final (a, b) in {...sources, ...together}) (b, a),
    });
  });

  test('one hen in all picture sets', () {
    String hen(String set) {
      final json = jsonDecode(
        File('${contentAssetRoot}shared/content-sets/$set.json')
            .readAsStringSync(),
      ) as Map<String, Object?>;
      return jsonEncode(
        (json['items']! as List<Object?>)
            .cast<Map<String, Object?>>()
            .firstWhere((i) => i['itemId'] == 'bird_hen')['visual'],
      );
    }

    for (final set in ['CS-NATURE_HOMES-01', 'CS-RELATIONS-01']) {
      expect(hen(set), hen('CS-NATURE_BIRDS-01'), reason: set);
    }
  });

  test('every place, part, room and use; electric or not', () async {
    Future<Map<String, Set<String>>> sorted(String id) async {
      final out = <String, Set<String>>{};
      for (final t in _trials(await _load(id)).cast<CategorySortTrial>()) {
        final bin = t.bins.firstWhere((b) => b.optionId == t.rightOptionId);
        out.putIfAbsent(bin.value, () => {}).add(t.sortItemId);
      }
      return out;
    }

    final places = await sorted('ACT-SORT_TRANSPORT-0202');
    expect(places.keys, unorderedEquals(['road', 'rails', 'water', 'air']));
    expect(places['rails'], {'vehicle_train', 'vehicle_metro'});
    final rooms = await sorted('ACT-SORT_ROOMS-0201');
    expect(rooms.keys, unorderedEquals(['kitchen', 'bathroom', 'bedroom']));
    // Things found in several rooms are not asked.
    for (final things in rooms.values) {
      expect(things, isNot(contains('home_towel')));
      expect(things, isNot(contains('home_soap')));
      expect(things, isNot(contains('home_washbasin')));
      expect(things, isNot(contains('household_lamp')));
      expect(things, isNot(contains('household_chair')));
      expect(things, isNot(contains('thing_tv')));
    }
    final power = await sorted('ACT-SORT_ELECTRIC-0201');
    expect(power['electric'], {
      'home_fridge',
      'home_washing_machine',
      'home_fan',
      'home_iron',
      'thing_tv',
      'household_lamp',
    });
    final parts = await sorted('ACT-SORT_PARTS-0201');
    expect(parts, {
      'car': {'part_steering_wheel', 'part_car_door'},
      'airplane': {'part_wing', 'part_plane_tail'},
      'sailboat': {'part_sail', 'part_anchor'},
    });
    final uses = await sorted('ACT-SORT_USES-0201');
    expect(uses.keys, unorderedEquals(['food', 'washing', 'rest']));
    // The pictures on the baskets are never the thing to sort.
    for (final s in [places, rooms, power, uses]) {
      for (final item in s.values.expand((v) => v)) {
        expect(item, isNot(startsWith('place_')));
        expect(item, isNot(startsWith('room_')));
        expect(item, isNot(startsWith('sign_')));
        expect(item, isNot(startsWith('for_')));
      }
    }
  });

  test('every function has one thing among the answers', () async {
    for (final id in ['ACT-OBJECT_FUNCTION-0201', 'ACT-OBJECT_FUNCTION-0202']) {
      final a = await _load(id);
      for (final t in _trials(a).cast<ChoiceBoardTrial>()) {
        final functions = [
          for (final o in t.options)
            a.content.item((o.face as ItemFace).itemId).tags['function'],
        ];
        expect(functions.toSet(), hasLength(functions.length), reason: id);
      }
    }
  });

  for (final id in bk140Games) {
    for (final (code, device) in [
      ('ar', 'phone_small'),
      ('en', 'phone_small'),
      ('ar', 'ipad11'),
    ]) {
      final name = 'BK-140_${_short(id)}_${code}_${device}_landscape';
      testWidgets(name, (tester) async {
        setDevice(
          tester,
          testDevices.firstWhere((d) => d.id == device),
          Orientation.landscape,
        );
        await pumpPlayer(tester, Locale(code), activityId: id);
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('playerScreen')), findsOneWidget);
        expect(layoutProblems(tester), isEmpty);
        if (code == 'ar') {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/$name.png'),
          );
        }
      });
    }
  }

  for (final id in ['ACT-MATCH_RELATED-0204', 'ACT-SORT_ROOMS-0201']) {
    testWidgets('$id calm mode', (tester) async {
      setDevice(
        tester,
        testDevices.firstWhere((d) => d.id == 'phone_small'),
        Orientation.landscape,
      );
      await pumpPlayer(
        tester,
        const Locale('ar'),
        activityId: id,
        mode: BinaaThemeMode.lowStimulation,
      );
      expect(layoutProblems(tester), isEmpty);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          'goldens/BK-140_${_short(id)}_calm_ar_phone_small_landscape.png',
        ),
      );
    });
  }

  testWidgets('a vehicle is built from its parts, in any order', (
    tester,
  ) async {
    setDevice(
      tester,
      testDevices.firstWhere((d) => d.id == 'phone_small'),
      Orientation.landscape,
    );
    await pumpPlayer(
      tester,
      const Locale('ar'),
      activityId: 'ACT-BUILD_STEPS-0201',
    );
    Future<void> take(String part) async {
      await tester.tap(find.byKey(Key('buildPart_$part')));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await take('wheel_front');
    await take('wheel_back');
    await take('door');
    await take('windows');
    expect(find.byKey(const Key('buildPlaced_wheel_front')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        'goldens/BK-140_build_steps_0201_play_ar_phone_small_landscape.png',
      ),
    );
    await take('light');
    expect(find.text('أحسنت!'), findsOneWidget);
  });

  test('content sets under 50 KB (larger ones load in another isolate)', () {
    for (final set in _sets) {
      final file = File('${contentAssetRoot}shared/content-sets/$set.json');
      expect(file.lengthSync(), lessThan(50 * 1024), reason: set);
    }
  });

  // Every new drawing, as large as on a card.
  for (final set in _sets) {
    for (final mode in BinaaThemeMode.values) {
      testWidgets('drawings of $set (${mode.name})', (tester) async {
        final content = ContentSet.fromJson(
          jsonDecode(
            File('${contentAssetRoot}shared/content-sets/$set.json')
                .readAsStringSync(),
          ),
        );
        final drawings = [
          for (final i in content.items)
            if (i.visual is DrawingVisual) i,
        ];
        tester.view.physicalSize = const Size(1000, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: BinaaTheme.forMode(mode),
            home: Scaffold(
              body: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final i in drawings) ItemPicture(item: i, size: 96),
                ],
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'goldens/BK-140_drawings_${set.toLowerCase()}_${mode.name}.png',
          ),
        );
      });
    }
  }
}
