// BK-131: at least five games in every world.
// - Every world has five games a child can play alone, in Arabic (boy and
//   girl) and in English, from more than one engine and more than one
//   level of difficulty.
// - Every new game opens without layout problems on the smallest phone in
//   ar and en and on a tablet.
// Goldens: every new game (ar, phone_small and ipad11), the worlds with
// the new games and the card pictures of the path games (C29):
//   flutter test --update-goldens test/bk131_content_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:binaa_app/src/child/skill_world.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk064_helpers.dart';
import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

const bk131Games = [
  'ACT-AUDIO_INSTRUCTIONS-0002',
  'ACT-AUDIO_INSTRUCTIONS-0003',
  'ACT-AUDIO_INSTRUCTIONS-0004',
  'ACT-BUBBLES-0003',
  'ACT-BUILD_STEPS-0004',
  'ACT-BUILD_STEPS-0005',
  'ACT-COLORING-0004',
  'ACT-COMPARE_SIZE-0002',
  'ACT-COUNTING-0003',
  'ACT-EMOTION_FACE-0003',
  'ACT-EMOTION_FACE-0004',
  'ACT-OBJECT_FUNCTION-0002',
  'ACT-ROUTINE_ORDER-0002',
  'ACT-ROUTINE_ORDER-0003',
  'ACT-SENTENCE_BUILDER-0002',
  'ACT-SOUND_WORD-0003',
  'ACT-SOUND_WORD-0004',
  'ACT-SOUND_WORD-0005',
  'ACT-SPOT_DIFFERENCE-0003',
  'ACT-TRACE-0003',
  'ACT-TRACE-0004',
  'ACT-TRACE-0005',
];

String _short(String id) => id.substring(4).toLowerCase().replaceAll('-', '_');

void main() {
  setUpAll(loadTestFonts);

  test('five games in every world for a child alone', () async {
    final c = ProviderContainer(
      overrides: [
        contentReaderProvider.overrideWithValue(
          (path) async => File('$contentAssetRoot$path').readAsStringSync(),
        ),
      ],
    );
    addTearDown(c.dispose);
    final all = [
      for (final id in demoActivityIds)
        await c.read(activityProvider(id).future),
    ];
    for (final (locale, child) in [
      (ContentLocale.ar, Addressee.boy),
      (ContentLocale.ar, Addressee.girl),
      (ContentLocale.en, Addressee.boy),
    ]) {
      for (final world in SkillWorld.values) {
        final games = [
          for (final a in all)
            if (a.config.domain.value == world.domainCode &&
                !a.needsReader(locale, child))
              a.config,
        ];
        final why = '${world.name} ${locale.wire} ${child.name}';
        expect(games.length, greaterThanOrEqualTo(5), reason: why);
        // Feelings has one engine that plays without new recordings.
        expect(
          {for (final g in games) g.engineId}.length,
          greaterThanOrEqualTo(2),
          reason: why,
        );
        expect(
          {for (final g in games) g.difficulty}.length,
          greaterThanOrEqualTo(2),
          reason: why,
        );
      }
    }
    expect(demoActivityIds, containsAll(bk131Games));
  });

  for (final id in bk131Games) {
    for (final (code, device) in [
      ('ar', 'phone_small'),
      ('en', 'phone_small'),
      ('ar', 'ipad11'),
    ]) {
      final name = 'BK-131_${_short(id)}_${code}_${device}_landscape';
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

  // Free colouring shows its pictures in turn: each new one once.
  for (final picture in ['butterfly', 'rocket', 'ice_cream']) {
    testWidgets('free colouring: $picture', (tester) async {
      setDevice(
        tester,
        testDevices.firstWhere((d) => d.id == 'phone_small'),
        Orientation.landscape,
      );
      await pumpPlayer(
        tester,
        const Locale('ar'),
        activityId: 'ACT-COLORING-0004',
        reader: (path) async {
          final text = await readBundledContent(path);
          if (!path.endsWith('activities/ACT-COLORING-0004.json') ||
              !path.startsWith('shared')) {
            return text;
          }
          final json = jsonDecode(text) as Map<String, Object?>;
          (json['engineParams']! as Map)['pictures'] = ['picture_$picture'];
          json['questionCount'] = 1;
          return jsonEncode(json);
        },
      );
      final pots = find.byWidgetPredicate(
        (w) => '${w.key}'.contains('coloringPot_'),
      );
      final parts = find.byWidgetPredicate(
        (w) => '${w.key}'.contains('coloringPart_'),
      );
      for (var i = 0; i < parts.evaluate().length; i++) {
        await tester.tap(pots.at(i));
        await tester.pump();
        await tester.tap(parts.at(i), warnIfMissed: false);
        for (var k = 0; k < 4; k++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          'goldens/BK-131_coloring_${picture}_ar_phone_small_landscape.png',
        ),
      );
    });
  }

  group('worlds', () {
    for (final (world, code, device) in [
      for (final w in [
        SkillWorld.sounds,
        SkillWorld.independence,
        SkillWorld.movement,
      ])
        for (final d in ['phone_small', 'ipad11']) (w, 'ar', d),
      (SkillWorld.movement, 'en', 'phone_small'),
      // The row of cards; all games of this world have topics (BK-143).
      (SkillWorld.thinking, 'ar', 'phone_small'),
      (SkillWorld.thinking, 'ar', 'ipad11'),
    ]) {
      final name = 'BK-131_world_${world.name}_${code}_${device}_landscape';
      testWidgets(name, (tester) async {
        setDevice(
          tester,
          testDevices.firstWhere((d) => d.id == device),
          Orientation.landscape,
        );
        await openWorld(
          tester,
          Locale(code),
          world,
          assigned: world == SkillWorld.thinking ? manyCogIds : null,
        );
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/$name.png'),
        );
      });
    }

    testWidgets('a path game shows its path, not shapes', (tester) async {
      setDevice(
        tester,
        testDevices.firstWhere((d) => d.id == 'phone_small'),
        Orientation.landscape,
      );
      await openWorld(tester, const Locale('ar'), SkillWorld.movement);
      final card = find.byKey(const Key('activityCard_ACT-TRACE-0001'));
      expect(
        find.descendant(of: card, matching: find.byKey(const Key('cardPath'))),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.byKey(const Key('cardItem_0')),
        ),
        findsNothing,
      );
    });
  });
}
