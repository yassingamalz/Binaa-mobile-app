// BK-133: a place for the stickers.
// - ChildReward: the first six unchanged, more after them, milestones that
//   only grow, pictures that exist.
// - StickerBoard: places, order, tray; stored per child on the device.
// - Garden: drag, tap then tap, back to the tray, screen reader, kept
//   after leaving; nothing outside the scene; layouts on every device.
// - C08: pages of six, the garden's button; a kind title at the end.
// - C06: the way to the garden with a new sticker and with all of them.
// Goldens: flutter test --update-goldens test/bk133_stickers_test.dart
import 'dart:io';

import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/app/providers.dart';
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/choice/child_gender.dart';
import 'package:binaa_app/src/common/game_sounds.dart';
import 'package:binaa_app/src/demo/demo_child_profile.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_app/src/features/child/child_data.dart';
import 'package:binaa_app/src/features/child/child_progress.dart';
import 'package:binaa_app/src/features/child/sticker_board.dart';
import 'package:binaa_app/src/features/settings/device_data.dart';
import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_data/testing.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk063_helpers.dart' show loadChild;
import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

Finder _key(String k) => find.byKey(Key(k));

final _all = ChildReward.values.last.stars;

ChildProgress _with(int stars) =>
    ChildProgress(stars: stars, completed: stars ~/ 3);

class _Sounds implements GameSounds {
  final List<GameSound> played = [];

  @override
  Duration play(GameSound sound, {double volume = 1}) {
    played.add(sound);
    return Duration.zero;
  }

  @override
  void dispose() {}
}

class _Harness {
  _Harness(this.container, this.sounds);
  final ProviderContainer container;
  final _Sounds sounds;

  StickerBoard get board => container.read(stickerBoardProvider).value!;
}

/// The app at [route] for a demo child with [stars] stars and [board].
Future<_Harness> _pump(
  WidgetTester tester, {
  String device = 'phone_small',
  String code = 'ar',
  int stars = 320,
  StickerBoard board = const StickerBoard(),
  AppRoute route = AppRoute.stickers,
  BinaaThemeMode mode = BinaaThemeMode.standard,
}) async {
  setDevice(
    tester,
    testDevices.firstWhere((d) => d.id == device),
    Orientation.landscape,
  );
  final sounds = _Sounds();
  final container = ProviderContainer(
    overrides: [
      initialLocaleProvider.overrideWithValue(Locale(code)),
      initialComfortSettingsProvider.overrideWithValue(
        ComfortSettings.forMode(mode),
      ),
      childGenderStoreProvider.overrideWithValue(
        MemoryChildGenderStore(ChildGender.boy),
      ),
      currentChildProvider.overrideWithValue(demoChildProfile),
      initialLocationProvider.overrideWithValue(
        route.location(childRef: demoChildProfile.childRef),
      ),
      optionalCacheProvider.overrideWithValue(null),
      gameSoundsProvider.overrideWithValue(sounds),
    ],
  );
  addTearDown(container.dispose);
  await container
      .read(childProgressStoreProvider)
      .save(demoChildRefUuid, _with(stars));
  await container.read(stickerBoardStoreProvider).save(demoChildRefUuid, board);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const BinaaRouterApp(),
    ),
  );
  await loadChild(tester);
  expect(tester.takeException(), isNull);
  return _Harness(container, sounds);
}

/// A garden with the first five stickers placed.
const _some = StickerBoard([
  (sticker: ChildReward.books, at: Offset(0.2, 0.72)),
  (sticker: ChildReward.rocket, at: Offset(0.45, 0.3)),
  (sticker: ChildReward.headphones, at: Offset(0.75, 0.75)),
]);

void main() {
  setUpAll(loadTestFonts);

  group('stickers', () {
    test('the first six are as before; more follow, further on', () {
      expect(
        [for (final r in ChildReward.values.take(6)) (r.name, r.stars)],
        [
          ('headphones', 30),
          ('books', 60),
          ('puzzle', 90),
          ('trophy', 150),
          ('rocket', 240),
          ('kite', 360),
        ],
      );
      expect(ChildReward.values, hasLength(24));
      for (final (i, r) in ChildReward.values.indexed.skip(1)) {
        expect(r.stars, greaterThan(ChildReward.values[i - 1].stars));
      }
      for (final r in ChildReward.values) {
        expect(File(r.assetPath).existsSync(), isTrue, reason: r.assetPath);
      }
    });

    test('board: one place each, the last on top, back to the tray', () {
      final b = _some.place(ChildReward.books, const Offset(1.4, -2));
      expect(b.placed, hasLength(3));
      expect(b.placed.last, (
        sticker: ChildReward.books,
        at: const Offset(1, 0),
      ));
      final back = b.takeBack(ChildReward.rocket);
      expect(back.holds(ChildReward.rocket), isFalse);
      expect(StickerBoard.fromJson(back.toJson()), back);
      expect(
        StickerBoard.fromJson([
          {'sticker': 'unknown', 'x': 0.1, 'y': 0.1},
          {'sticker': 'books', 'x': 'a', 'y': 0.1},
          {'sticker': 'kite', 'x': 0.5, 'y': 3},
          7,
        ]).placed,
        [(sticker: ChildReward.kite, at: const Offset(0.5, 1))],
      );
      expect(StickerBoard.fromJson('?'), const StickerBoard());
    });

    test('kept per child on the device; gone with the child data', () async {
      final db = inMemoryDatabase();
      addTearDown(db.close);
      final cache = LocalCache(db);
      ProviderContainer open(String uuid) {
        final c = ProviderContainer(
          overrides: [
            optionalCacheProvider.overrideWithValue(cache),
            localCacheProvider.overrideWithValue(cache),
            childResultRefProvider.overrideWithValue(uuid),
          ],
        );
        addTearDown(c.dispose);
        return c;
      }

      const one = '33333333-3333-4333-8333-333333333333';
      const two = '44444444-4444-4444-8444-444444444444';
      final c = open(one);
      await c.read(stickerBoardProvider.future);
      c
          .read(stickerBoardProvider.notifier)
          .place(ChildReward.kite, const Offset(0.3, 0.4));
      await pumpEventQueue();
      final kept = await open(one).read(stickerBoardProvider.future);
      expect(kept.placed.single.at, const Offset(0.3, 0.4));
      expect(
        (await open(two).read(stickerBoardProvider.future)).placed,
        isEmpty,
      );
      // Sign-out: the purge empties the cache, the app forgets its copy.
      await cache.clear();
      forgetChildDataInMemory(c);
      expect((await c.read(stickerBoardProvider.future)).placed, isEmpty);
    });
  });

  group('garden', () {
    testWidgets('drag from the tray, move, and back to the tray', (
      tester,
    ) async {
      final h = await _pump(tester);
      final scene = tester.getRect(_key('stickersScene'));
      Future<void> drag(Finder what, Offset to) async {
        final g = await tester.startGesture(tester.getCenter(what));
        await g.moveBy(const Offset(0, 30));
        await tester.pump();
        await g.moveTo(to);
        await tester.pump();
        await g.up();
        await tester.pump(const Duration(milliseconds: 300));
      }

      final to = scene.topLeft + Offset(scene.width * 0.4, scene.height * 0.5);
      await drag(_key('tray_rocket'), to);
      expect(_key('tray_rocket'), findsNothing);
      expect(
        (tester.getCenter(_key('placed_rocket')) - to).distance,
        lessThan(1),
      );
      expect(h.sounds.played, [GameSound.match]);
      // To the very corner: the whole sticker stays in the garden.
      await drag(_key('placed_rocket'), scene.topLeft + const Offset(2, 2));
      final placed = tester.getRect(_key('placed_rocket'));
      expect(placed.left, greaterThanOrEqualTo(scene.left - 0.5));
      expect(placed.top, greaterThanOrEqualTo(scene.top - 0.5));
      await drag(_key('placed_rocket'), tester.getCenter(_key('stickersTray')));
      expect(_key('placed_rocket'), findsNothing);
      expect(_key('tray_rocket'), findsOneWidget);
      expect(h.board.placed, isEmpty);
    });

    testWidgets('a drop outside changes nothing', (tester) async {
      final h = await _pump(tester, board: _some);
      await tester.dragFrom(
        tester.getCenter(_key('placed_rocket')),
        const Offset(0, -400),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(h.board, _some);
    });

    testWidgets('tap to pick, tap to place, also on another sticker', (
      tester,
    ) async {
      final h = await _pump(tester, board: _some);
      // A tap on the garden with empty hands does nothing.
      final scene = tester.getRect(_key('stickersScene'));
      await tester.tapAt(scene.center);
      expect(h.board, _some);
      await tester.tap(_key('tray_trophy'));
      await tester.pump();
      final on = tester.getCenter(_key('placed_books'));
      await tester.tapAt(on);
      await tester.pump();
      expect(h.board.placed.last.sticker, ChildReward.trophy);
      expect(
        (tester.getCenter(_key('placed_trophy')) - on).distance,
        lessThan(1),
      );
      expect(h.sounds.played, [GameSound.touch, GameSound.match]);
      // Picked in the garden, then the tray: back, still the child's own.
      await tester.tap(_key('placed_rocket'));
      await tester.pump();
      await tester.tap(_key('stickersTray'));
      await tester.pump();
      expect(_key('tray_rocket'), findsOneWidget);
    });

    testWidgets('screen reader: names, pick and place without pointing', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final h = await _pump(tester, code: 'en');
      tester.semantics.tap(find.semantics.byLabel('Rocket'));
      await tester.pump();
      tester.semantics.tap(find.semantics.byLabel('The garden'));
      await tester.pump();
      expect(h.board.placed.single.sticker, ChildReward.rocket);
      semantics.dispose();
    });

    testWidgets('still there after leaving; reached from C08 and back', (
      tester,
    ) async {
      final h = await _pump(tester, route: AppRoute.rewards, board: _some);
      await tester.tap(_key('openStickers'));
      await loadChild(tester);
      expect(_key('placed_books'), findsOneWidget);
      await tester.tap(_key('stickersBack'));
      await loadChild(tester);
      expect(_key('rewardsScreen'), findsOneWidget);
      await tester.tap(_key('openStickers'));
      await loadChild(tester);
      // The rail goes back to the rewards too.
      await tester.tap(_key('nav_rewards'));
      await loadChild(tester);
      expect(_key('rewardsScreen'), findsOneWidget);
      expect(h.board, _some);
    });

    testWidgets('no sticker yet: a kind word', (tester) async {
      await _pump(tester, stars: 0);
      expect(find.text('ملصقك الأول قريب!'), findsOneWidget);
    });

    for (final device in ['phone_small', 'iphone', 'ipad11', 'ipad13']) {
      for (final code in ['ar', 'en']) {
        testWidgets('layout $device $code: everything fits, 64 dp', (
          tester,
        ) async {
          await _pump(tester, device: device, code: code, stars: _all);
          expect(layoutProblems(tester), isEmpty);
          final tray = tester.getRect(_key('stickersTray'));
          final seen = <String>{};
          for (var page = 0; page < 12; page++) {
            for (final r in ChildReward.values) {
              final tile = _key('tray_${r.name}');
              if (tile.evaluate().isEmpty) continue;
              seen.add(r.name);
              final rect = tester.getRect(tile);
              expect(rect.shortestSide, greaterThanOrEqualTo(64));
              expect(tray.contains(rect.topLeft), isTrue);
              expect(tray.contains(rect.bottomRight), isTrue);
            }
            final more = _key('stickersMore');
            if (more.evaluate().isEmpty) break;
            expect(tester.getSize(more).shortestSide, greaterThanOrEqualTo(64));
            await tester.tap(more);
            await tester.pump();
          }
          expect(seen, hasLength(ChildReward.values.length));
          expect(
            tester.getSize(_key('stickersBack')).shortestSide,
            greaterThanOrEqualTo(64),
          );
          final scene = tester.getRect(_key('stickersScene'));
          expect(scene.overlaps(tester.getRect(_key('stickersBack'))), isFalse);
          expect(scene.width, greaterThan(tray.width));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('C08', () {
    testWidgets('opens at the next sticker; arrows turn the pages', (
      tester,
    ) async {
      await _pump(tester, route: AppRoute.rewards, stars: 500);
      expect(_key('reward_car_unlocked'), findsOneWidget);
      expect(_key('nextRewardBar'), findsOneWidget);
      await tester.tap(_key('rewardsPrevious'));
      await tester.pump();
      expect(_key('reward_headphones_unlocked'), findsOneWidget);
      expect(_key('rewardsDot_0_on'), findsOneWidget);
      for (var i = 0; i < 5; i++) {
        await tester.tap(_key('rewardsNext'));
        await tester.pump();
      }
      expect(_key('reward_lion_locked'), findsOneWidget);
    });

    testWidgets('all stickers: kind words, no bar', (tester) async {
      await _pump(tester, route: AppRoute.rewards, stars: _all + 30);
      expect(find.text('كل الملصقات لك!'), findsOneWidget);
      expect(_key('nextRewardBar'), findsNothing);
      expect(_key('reward_lion_unlocked'), findsOneWidget);
    });

    for (final device in ['phone_small', 'ipad11']) {
      for (final code in ['ar', 'en']) {
        for (final stars in [320, _all]) {
          testWidgets('layout $device $code $stars', (tester) async {
            await _pump(
              tester,
              device: device,
              code: code,
              route: AppRoute.rewards,
              stars: stars,
            );
            expect(layoutProblems(tester), isEmpty);
            for (final k in [
              'openStickers',
              'rewardsNext',
              'rewardsPrevious',
            ]) {
              expect(
                tester.getSize(_key(k)).height,
                greaterThanOrEqualTo(64),
                reason: k,
              );
            }
            final button = tester.getRect(_key('openStickers'));
            for (final k in ['rewardsStars', 'rewardsNext', 'childPageTitle']) {
              expect(
                button.overlaps(tester.getRect(_key(k))),
                isFalse,
                reason: k,
              );
            }
          });
        }
      }
    }
  });

  group('C06', () {
    Future<int> end(
      WidgetTester tester, {
      required int stars,
      String device = 'phone_small',
      String code = 'ar',
    }) async {
      setDevice(
        tester,
        testDevices.firstWhere((d) => d.id == device),
        Orientation.landscape,
      );
      final store = ChildProgressStore(null);
      await store.save(demoChildRefUuid, _with(stars));
      var opened = 0;
      await pumpPlayer(
        tester,
        Locale(code),
        onStickers: () => opened++,
        progress: store,
      );
      for (var i = 0; i < 12; i++) {
        if (_key('completedView').evaluate().isNotEmpty) break;
        await tester.tap(answerCard(currentOptions(tester).odd));
        await waitFeedback(tester);
      }
      await precacheAll(tester);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
      expect(layoutProblems(tester), isEmpty);
      if (_key('completedStickers').evaluate().isNotEmpty) {
        expect(
          tester.getSize(_key('completedStickers')).shortestSide,
          greaterThanOrEqualTo(64),
        );
        await tester.tap(_key('completedStickers'));
      }
      return opened;
    }

    testWidgets('no new sticker: the bar only', (tester) async {
      expect(await end(tester, stars: 3), 0);
      expect(_key('completedRewardBar'), findsOneWidget);
      expect(_key('completedStickers'), findsNothing);
    });

    for (final (state, stars) in [('new', 27), ('all', _all)]) {
      for (final code in ['ar', 'en']) {
        for (final device in ['phone_small', 'ipad11']) {
          final name = 'BK-133_completed_${state}_${code}_${device}_landscape';
          testWidgets(name, (tester) async {
            expect(
              await end(tester, stars: stars, device: device, code: code),
              1,
            );
            expect(
              _key(
                state == 'new' ? 'completedNewSticker' : 'completedAllStickers',
              ),
              findsOneWidget,
            );
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile('goldens/$name.png'),
            );
          });
        }
      }
    }
  });

  group('goldens', () {
    for (final code in ['ar', 'en']) {
      for (final device in ['phone_small', 'iphone', 'ipad11']) {
        final name = 'BK-133_garden_${code}_${device}_landscape';
        testWidgets(name, (tester) async {
          await _pump(
            tester,
            code: code,
            device: device,
            stars: 700,
            board: _some,
          );
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/$name.png'),
          );
        });
      }
    }
    testWidgets('BK-133_garden_empty', (tester) async {
      await _pump(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          'goldens/BK-133_garden_empty_ar_phone_small_landscape.png',
        ),
      );
    });
    testWidgets('BK-133_garden_picked', (tester) async {
      await _pump(tester, board: _some);
      await tester.tap(_key('tray_trophy'));
      await tester.pump(const Duration(milliseconds: 300));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          'goldens/BK-133_garden_picked_ar_phone_small_landscape.png',
        ),
      );
    });
    for (final (label, mode) in [
      ('lowstim', BinaaThemeMode.lowStimulation),
      ('highcontrast', BinaaThemeMode.highContrast),
    ]) {
      for (final (code, device) in [('ar', 'phone_small'), ('en', 'ipad11')]) {
        final name = 'BK-133_garden_${label}_${code}_${device}_landscape';
        testWidgets(name, (tester) async {
          await _pump(
            tester,
            code: code,
            device: device,
            mode: mode,
            board: _some,
          );
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/$name.png'),
          );
        });
      }
    }
    for (final (state, stars) in [('page2', 500), ('all', _all)]) {
      for (final (code, device) in [('ar', 'phone_small'), ('en', 'ipad11')]) {
        final name = 'BK-133_rewards_${state}_${code}_${device}_landscape';
        testWidgets(name, (tester) async {
          await _pump(
            tester,
            code: code,
            device: device,
            stars: stars,
            route: AppRoute.rewards,
          );
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/$name.png'),
          );
        });
      }
    }
  });
}
