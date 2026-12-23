// First MVP content slice (BK-061): the activities on the shared picture
// bank CS-OBJECTS-01 (pictures generated with Codex CLI, D73) and the second
// emotions activity, in the app player. Behaviour and golden screenshots
// (CLAUDE.md section 6), landscape (D8), trials fixed (seed 3).
// - start of every BK-061 activity: 2 languages x iphone and ipad11 = 24
// - the thinking world (COG) with its cards: 2 languages, iphone = 2
// Files in test/goldens/. The goldens are generated on CI (Linux):
//   flutter test --update-goldens test/bk061_content_test.dart
// Behaviour only (no goldens):
//   flutter test test/bk061_content_test.dart --plain-name "BK-061 behaviour"
import 'dart:io';

import 'package:binaa_app/src/child/skill_world.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_engine_pairing/binaa_engine_pairing.dart';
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

const _bk = 'BK-061';

/// The BK-061 activities whose trials are answered with one card.
const _oneTap = [
  'ACT-ODD_OBJECT-0001',
  'ACT-MATCH_OBJECT-0001',
  'ACT-SORT_FRUIT_ANIMAL-0001',
  'ACT-SORT_CLOTHES_HOME-0001',
  'ACT-EMOTION_FACE-0002',
];
const _memory = 'ACT-MEMORY_FRUIT-0001';
const _all = [..._oneTap, _memory];

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

Future<void> _shot(WidgetTester tester, String name) async {
  expect(tester.takeException(), isNull);
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );
}

/// The name of [id] in golden files, e.g. `odd_object`.
String _short(String id) =>
    id.substring(4, id.length - 5).toLowerCase().replaceAll('-', '_');

void main() {
  setUpAll(loadTestFonts);

  group('$_bk behaviour', () {
    test('every BK-061 activity loads on CS-OBJECTS-01 or the faces', () async {
      final container = ProviderContainer(
        overrides: [
          contentReaderProvider.overrideWithValue(
            (path) async => File('$contentAssetRoot$path').readAsStringSync(),
          ),
        ],
      );
      addTearDown(container.dispose);
      for (final id in _all) {
        final a = await container.read(activityProvider(id).future);
        expect(demoActivityIds, contains(id));
        expect(a.config.reviewStatus, ReviewStatus.draft, reason: id);
        final set = a.content.contentSetId.value;
        expect(
          set,
          id.startsWith('ACT-EMOTION') ? 'CS-EMOTIONS-01' : 'CS-OBJECTS-01',
        );
        // Real pictures only: no drawn shapes in this content slice.
        for (final item in a.content.items) {
          expect(item.visual, isA<ImageVisual>(), reason: '$id ${item.itemId}');
        }
      }
    });

    test(
      'the picture bank has six groups of six, each named per locale',
      () async {
        final container = ProviderContainer(
          overrides: [
            contentReaderProvider.overrideWithValue(
              (path) async => File('$contentAssetRoot$path').readAsStringSync(),
            ),
          ],
        );
        addTearDown(container.dispose);
        final a = await container.read(
          activityProvider('ACT-ODD_OBJECT-0001').future,
        );
        final groups = <String, int>{};
        for (final item in a.content.items) {
          final g = item.tags['group']!;
          groups[g] = (groups[g] ?? 0) + 1;
          for (final s in a.strings.values) {
            expect(s.has(item.itemId), isTrue, reason: item.itemId);
          }
        }
        expect(groups, {
          'fruit': 6,
          'animal': 6,
          'clothes': 6,
          'household': 6,
          'food': 6,
          'vehicle': 6,
        });
      },
    );

    for (final id in _oneTap) {
      for (final lang in ['ar', 'en']) {
        testWidgets('$id plays to the end with right answers ($lang)', (
          tester,
        ) async {
          setDevice(tester, _device('iphone'), Orientation.landscape);
          final h = await pumpPlayer(tester, Locale(lang), activityId: id);
          expect(tester.takeException(), isNull);
          expect(layoutProblems(tester), isEmpty);
          expect(find.byKey(const Key('itemPlaceholder')), findsNothing);
          for (var i = 0; i < 6; i++) {
            await tester.tap(answerCard(currentAnswer(tester).right));
            await waitFeedback(tester);
          }
          await precacheAll(tester);
          await tester.pump(const Duration(seconds: 1));
          expect(find.byKey(const Key('completedView')), findsOneWidget);
          expect(h.sink.events.last.eventType, ResultEventType.activityEnded);
          expect(h.sink.events.last.payload['correct'], 6);
        });
      }
    }

    testWidgets('$_memory: four fruit pairs to the end', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      final h = await pumpPlayer(
        tester,
        const Locale('ar'),
        activityId: _memory,
      );
      expect(find.byType(MemoryCardBack), findsNWidgets(8));
      final board =
          (tester
                      .widget<MemoryCardsPlayArea>(
                        find.byType(MemoryCardsPlayArea),
                      )
                      .props
                      .trial
                  as MemoryCardsTrial)
              .board;
      for (final item in board.unfoundItems.toList()) {
        expect(item, startsWith('fruit_'));
        for (final c in board.pairOf(item)) {
          await tester.tap(find.byKey(Key('memoryCard_${c.cardId}')));
          await tester.pump();
        }
        await waitFeedback(tester);
      }
      await precacheAll(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('completedView')), findsOneWidget);
      expect(h.sink.events.last.payload['correct'], 4);
    });

    for (final device in testDevices) {
      for (final lang in ['ar', 'en']) {
        testWidgets(
          'the start of every activity fits on ${device.id} ($lang)',
          (tester) async {
            setDevice(tester, device, Orientation.landscape);
            for (final id in _all) {
              await pumpPlayer(tester, Locale(lang), activityId: id);
              expect(tester.takeException(), isNull, reason: id);
              expect(layoutProblems(tester), isEmpty, reason: id);
            }
          },
        );
      }
    }
  });

  group('$_bk goldens', () {
    for (final lang in ['ar', 'en']) {
      for (final id in _all) {
        for (final device in ['iphone', 'ipad11']) {
          final name = '${_bk}_${_short(id)}_start_${lang}_${device}_landscape';
          testWidgets(name, (tester) async {
            setDevice(tester, _device(device), Orientation.landscape);
            await pumpPlayer(tester, Locale(lang), activityId: id);
            await _shot(tester, name);
          });
        }
      }
      final world = '${_bk}_world_thinking_${lang}_iphone_landscape';
      testWidgets(world, (tester) async {
        setDevice(tester, _device('iphone'), Orientation.landscape);
        await openWorld(
          tester,
          Locale(lang),
          SkillWorld.thinking,
          assigned: manyCogIds,
        );
        await precacheAll(tester);
        await _shot(tester, world);
      });
    }
  });
}
