// BK-138, BK-139: animals and birds – food, homes, differences, parts of
// the body.
// - Contract: every question has one right answer (checked against a list
//   of facts, over many seeds); the drawn and the painted pictures are not
//   mixed where the look would give the answer away.
// - Every game opens without layout problems on the smallest phone in ar
//   and en and on a tablet; the listening games stay hidden from a child
//   alone while their words are not recorded.
// Goldens: every game (ar, phone_small and ipad11):
//   flutter test --update-goldens test/bk138_nature_test.dart
import 'dart:io';
import 'dart:math';

import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_engine_bubbles/binaa_engine_bubbles.dart';
import 'package:binaa_engine_build_steps/binaa_engine_build_steps.dart';
import 'package:binaa_engine_choice/binaa_engine_choice.dart';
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

const natureGames = [
  'ACT-AUDIO_INSTRUCTIONS-0101',
  'ACT-BUBBLES-0101',
  'ACT-BUILD_STEPS-0101',
  'ACT-BUILD_STEPS-0102',
  'ACT-CATEGORY_SORT-0101',
  'ACT-CATEGORY_SORT-0102',
  'ACT-CATEGORY_SORT-0103',
  'ACT-CATEGORY_SORT-0104',
  'ACT-CATEGORY_SORT-0105',
  'ACT-MATCH_RELATED-0101',
  'ACT-MATCH_RELATED-0102',
  'ACT-MATCH_RELATED-0103',
  'ACT-MATCH_RELATED-0104',
  'ACT-MATCH_RELATED-0105',
  'ACT-MATCH_RELATED-0106',
  'ACT-MISSING_PART-0101',
  'ACT-ODD_OBJECT-0101',
  'ACT-SOUND_WORD-0101',
];

/// Games that need words nobody has recorded yet.
const _listening = {'ACT-AUDIO_INSTRUCTIONS-0101', 'ACT-SOUND_WORD-0101'};

/// Everything in these games that a food, a home or a part may belong to:
/// wider than the answers, so that a second right card is found.
const _fits = <String, Set<String>>{
  'food_fish': {
    'animal_cat',
    'animal_dog',
    'animal_wolf',
    'bird_penguin',
    'bird_pelican',
  },
  'food_carrot': {'animal_rabbit', 'animal_cow', 'animal_sheep'},
  'food_seeds': {'animal_bird', 'bird_pigeon', 'bird_hen'},
  'food_bone': {'animal_dog', 'animal_wolf'},
  'food_grass': {'animal_cow', 'animal_sheep', 'animal_rabbit'},
  'home_kennel': {'animal_dog'},
  'home_nest': {'animal_bird', 'bird_pigeon', 'bird_falcon'},
  'home_fishbowl': {'animal_fish'},
  'home_barn': {'animal_cow', 'animal_sheep', 'bird_hen'},
  'home_jungle': {'animal_tiger', 'animal_wolf', 'animal_elephant'},
  'home_sea': {'animal_shark', 'animal_fish'},
  'home_ice': {'animal_polar_bear', 'bird_penguin'},
  'home_mountain': {'bird_falcon', 'animal_wolf'},
  'part_trunk': {'animal_elephant'},
  'part_long_ears': {'animal_rabbit'},
  'part_shell': {'animal_turtle'},
  'part_fins': {'animal_fish', 'animal_shark'},
  'part_wings': {'animal_butterfly'},
  'beak_falcon': {'bird_falcon', 'bird_owl', 'bird_parrot'},
  'beak_duck': {'bird_duck', 'bird_goose'},
  'beak_pelican': {'bird_pelican'},
  'beak_hoopoe': {'bird_hoopoe'},
};

bool _belong(String a, String b) =>
    (_fits[a]?.contains(b) ?? false) || (_fits[b]?.contains(a) ?? false);

String _short(String id) => id.substring(4).toLowerCase().replaceAll('-', '_');

void main() {
  setUpAll(loadTestFonts);

  late ProviderContainer c;
  setUp(() {
    c = ProviderContainer(
      overrides: [
        contentReaderProvider.overrideWithValue(
          (path) async => File('$contentAssetRoot$path').readAsStringSync(),
        ),
      ],
    );
  });
  tearDown(() => c.dispose());

  Future<LoadedActivity> load(String id) => c.read(activityProvider(id).future);

  Future<void> eachTrial<T extends Trial>(
    String id,
    void Function(T trial, LoadedActivity game) check,
  ) async {
    final a = await load(id);
    for (var seed = 0; seed < 60; seed++) {
      for (final t in a.preset.planTrials(a.config, a.content, Random(seed))) {
        check(t as T, a);
      }
    }
  }

  test('all are offered, over three levels; two wait for words', () async {
    expect(demoActivityIds, containsAll(natureGames));
    final levels = <String?>{};
    for (final id in natureGames) {
      final a = await load(id);
      levels.add(a.config.difficulty);
      for (final (locale, child) in [
        (ContentLocale.ar, Addressee.boy),
        (ContentLocale.ar, Addressee.girl),
        (ContentLocale.en, Addressee.boy),
      ]) {
        // Read from the files, so this turns when the words are there.
        final waits = a.preset
            .allPromptWords(a.config, a.content)
            .any((w) => a.voiceOf(w, locale, child) == null);
        expect(a.needsReader(locale, child), waits);
        if (!_listening.contains(id)) expect(waits, isFalse, reason: id);
        // Every name a screen reader says exists.
        for (final i in a.content.items) {
          expect(a.strings[locale]!.has(i.labelKey), isTrue, reason: i.itemId);
        }
      }
    }
    expect(levels, {'D1', 'D2', 'D3'});
  });

  for (final id in natureGames.where((id) => id.contains('MATCH_RELATED'))) {
    test('$id: one card belongs, the others do not', () async {
      await eachTrial<MatchRelatedTrial>(id, (t, _) {
        for (final o in t.options) {
          expect(
            _belong(t.targetItemId, o.itemId),
            o.optionId == t.matchOptionId,
            reason: '${t.targetItemId} – ${o.itemId}',
          );
        }
      });
    });
  }

  test('sorting: a place or a food as sample is never the question', () async {
    for (final id in natureGames.where((id) => id.contains('SORT'))) {
      await eachTrial<CategorySortTrial>(id, (t, _) {
        expect(t.sortItemId, isNot(startsWith('home_')), reason: id);
        expect(t.sortItemId, isNot(startsWith('food_')), reason: id);
        for (final b in t.bins) {
          expect(b.sampleItemId, isNot(t.sortItemId), reason: id);
        }
      });
    }
  });

  // Flutter decodes a text file of 50 KB or more in another isolate: the
  // worlds would open more slowly.
  test('no content set is too big to open at once', () {
    final sets = Directory('${contentAssetRoot}shared/content-sets')
        .listSync()
        .whereType<File>();
    expect(sets, isNotEmpty);
    for (final f in sets) {
      expect(f.lengthSync(), lessThan(50 * 1024), reason: f.path);
    }
  });

  test('birds or animals: only drawings, the look is no hint', () async {
    bool drawn(LoadedActivity a, String item) =>
        a.content.item(item).visual is DrawingVisual;
    await eachTrial<OddOneOutTrial>('ACT-ODD_OBJECT-0101', (t, a) {
      expect(t.options.every((o) => drawn(a, o.itemId)), isTrue);
    });
    await eachTrial<BubblesTrial>('ACT-BUBBLES-0101', (t, a) {
      expect(t.bubbles.every((b) => drawn(a, b.itemId)), isTrue);
      expect(t.targetIds, hasLength(3));
    });
  });

  test('building: every part has its name, the extras do not belong', () async {
    for (final id in ['ACT-BUILD_STEPS-0101', 'ACT-BUILD_STEPS-0102']) {
      await eachTrial<BuildStepsTrial>(id, (t, a) {
        expect(t.anyOrder, isTrue);
        expect(t.extras, isNotEmpty);
        for (final s in t.steps) {
          final key = t.drawing.part(s).labelKey!;
          for (final strings in a.strings.values) {
            expect(strings.has(key), isTrue, reason: key);
          }
        }
      });
    }
  });

  for (final id in natureGames) {
    for (final (code, device) in [
      ('ar', 'phone_small'),
      ('en', 'phone_small'),
      ('ar', 'ipad11'),
    ]) {
      final bk =
          const {
            'ACT-AUDIO_INSTRUCTIONS-0101',
            'ACT-BUILD_STEPS-0101',
            'ACT-BUILD_STEPS-0102',
            'ACT-MATCH_RELATED-0105',
            'ACT-MATCH_RELATED-0106',
            'ACT-MISSING_PART-0101',
            'ACT-SOUND_WORD-0101',
          }.contains(id)
          ? 'BK-139'
          : 'BK-138';
      final name = '${bk}_${_short(id)}_${code}_${device}_landscape';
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
}
