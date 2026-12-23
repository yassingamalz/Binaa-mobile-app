// BK-143: a world with many games shows its topics first.
// - Every offered game of a large world has a topic (in the content), every
//   topic a few games and its own pictures.
// - Tile -> cards of the topic; back one step at a time; the player goes
//   back to the topic; the next game stays in the topic first, then the
//   world goes on, and the difficulty rule (BK-129) is never overruled.
// - Small worlds and a specialist's plan: one row of cards, as before.
// - Fits without scrolling on every device, ar and en, system text 200 %,
//   calm and high-contrast mode.
// Goldens: topics of COG and VIS and one opened topic (2 languages x
// phone_small and ipad11), topics of COG in the two modes:
//   flutter test --update-goldens test/bk143_topics_test.dart
import 'dart:io';

import 'package:binaa_app/src/app/providers.dart';
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/child/fitting_games.dart';
import 'package:binaa_app/src/child/skill_world.dart';
import 'package:binaa_app/src/child/topic_tiles.dart';
import 'package:binaa_app/src/child/world_activities.dart';
import 'package:binaa_app/src/child/world_topics.dart';
import 'package:binaa_app/src/data/local_results.dart';
import 'package:binaa_app/src/demo/demo_child_profile.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_app/src/features/child/child_data.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk064_helpers.dart';
import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

String _id(LoadedActivity a) => a.config.activityId.value;

ProviderContainer _container({
  List<ResultEvent> stored = const [],
  String childRef = 'demo',
  PlayContext play = PlayContext.home,
}) {
  final c = ProviderContainer(
    overrides: [
      fileContentReader,
      bundledContentFilesProvider.overrideWith((ref) async => _files),
      playContextProvider.overrideWithValue(play),
      clockProvider.overrideWithValue(() => playedTodayNow),
      storedResultsReaderProvider.overrideWithValue(
        (childRef, since) async => [
          for (final e in stored)
            if (!e.deviceTime.isBefore(since)) e,
        ],
      ),
      currentChildProvider.overrideWithValue(
        DemoChildProfile(
          childRef: childRef,
          nameAr: 'طفل',
          nameEn: 'Child',
          gender: 'other',
          journeyStage: 1,
          stageProgress: 0,
          activitiesCompleted: 0,
          stars: 0,
          badges: 0,
          todayActivityCount: 5,
        ),
      ),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

/// The recordings on disk, so games are offered as on a device.
final Set<String> _files = {
  for (final f in Directory(contentAssetRoot).listSync(recursive: true))
    if (f is File)
      f.path.replaceAll(r'\', '/').substring(contentAssetRoot.length),
};

void main() {
  setUpAll(loadTestFonts);

  Future<List<LoadedActivity>> games(ProviderContainer c, SkillWorld w) =>
      c.read(worldActivitiesProvider(w).future);

  group('topics of the content', () {
    for (final play in PlayContext.values) {
      test(
        'every offered game of a large world has one (${play.wire})',
        () async {
          final c = _container(play: play);
          final large = <SkillWorld>{};
          for (final world in SkillWorld.values) {
            final list = await games(c, world);
            final topics = topicsOf(list);
            if (list.length <= topicsAbove) {
              expect(topics, isEmpty, reason: world.name);
              continue;
            }
            large.add(world);
            expect(
              [
                for (final a in list)
                  if (a.config.topic == null) _id(a),
              ],
              isEmpty,
              reason:
                  '${world.name} has more than $topicsAbove games: '
                  'these need a "topic"',
            );
            expect(topics.length, inInclusiveRange(2, 8), reason: world.name);
            expect(topics.expand((t) => t.games).toSet(), list.toSet());
            for (final t in topics) {
              final why = '${world.name} ${t.topic.name}';
              expect(t.games.length, inInclusiveRange(3, 8), reason: why);
              expect(
                [for (final i in topicPictures(t)) i.itemId],
                t.topic.pictures,
                reason: why,
              );
            }
          }
          expect(large, {SkillWorld.thinking, SkillWorld.shapesColours});
        },
      );
    }

    test('one topic per value of the content, and "more" for none', () {
      expect(WorldTopic.values.map((t) => t.topic), [
        ...ActivityTopic.values,
        null,
      ]);
      for (final code in ['ar', 'en']) {
        final l10n = lookupAppLocalizations(Locale(code));
        final names = {for (final t in WorldTopic.values) t.title(l10n)};
        expect(names, hasLength(WorldTopic.values.length));
      }
    });

    test('a game without a topic goes to "more games", last', () async {
      final c = _container();
      final cog = await games(c, SkillWorld.thinking);
      // A listening game of another world has none.
      final none = await c.read(
        activityProvider('ACT-AUDIO_INSTRUCTIONS-0001').future,
      );
      final groups = topicsOf([none, ...cog]);
      expect(groups.last.topic, WorldTopic.more);
      expect(groups.last.games, [none]);
      expect(topicPictures(groups.last), hasLength(2));
    });
  });

  group('the next game', () {
    const world = SkillWorld.thinking;

    Future<({String activityId, WorldTopic topic})> next(
      ProviderContainer c,
      WorldTopic topic,
      String id,
    ) => c.read(
      nextInTopicProvider((world: world, topic: topic, activityId: id)).future,
    );

    /// Played today, neither very well nor badly: no other level asked for.
    ResultEvent played(String id, {int assisted = 2, int minutesAgo = 1}) {
      final e = finishedGame(
        id,
        playedTodayNow.subtract(Duration(minutes: minutesAgo)),
      );
      return ResultEvent(
        eventId: e.eventId,
        eventType: e.eventType,
        childRef: e.childRef,
        sessionId: e.sessionId,
        activityId: e.activityId,
        activityVersion: e.activityVersion,
        engineId: e.engineId,
        skillIds: e.skillIds,
        context: e.context,
        isFreePractice: true,
        deviceTime: e.deviceTime,
        deviceTzOffsetMin: e.deviceTzOffsetMin,
        appVersion: e.appVersion,
        payload: {
          'completed': true,
          'trialsDone': 4,
          'trialsTotal': 4,
          'assisted': assisted,
        },
      );
    }

    test('all games of the topic once, from any of them, then the world '
        'goes on in another topic', () async {
      final stored = <ResultEvent>[];
      final c = _container(stored: stored);
      final list = await games(c, world);
      for (final t in topicsOf(list)) {
        stored.clear();
        final own = {for (final a in t.games) _id(a)};
        var id = _id(t.games[1]);
        final seen = {id};
        stored.add(played(id));
        for (var i = 1; i < own.length; i++) {
          final n = await next(c, t.topic, id);
          expect(n.topic, t.topic, reason: id);
          expect(seen.add(n.activityId), isTrue, reason: n.activityId);
          id = n.activityId;
          stored.add(played(id));
        }
        expect(seen, own);
        final on = await next(c, t.topic, id);
        expect(on.topic, isNot(t.topic));
        expect(own, isNot(contains(on.activityId)));
      }
    });

    test(
      'without readable results: to the end of the topic, then on',
      () async {
        final c = _container();
        final birds = topicsOf(await games(c, world))
            .firstWhere((t) => t.topic == WorldTopic.birds);
        final first = await next(c, WorldTopic.birds, _id(birds.games.first));
        expect(first, (
          activityId: _id(birds.games[1]),
          topic: WorldTopic.birds,
        ));
        final after = await next(c, WorldTopic.birds, _id(birds.games.last));
        expect(after.topic, isNot(WorldTopic.birds));
      },
    );

    test('the difficulty rule still decides', () async {
      final c = _container(
        stored: [
          for (var i = 1; i <= 2; i++)
            played('ACT-SORT_COLOR-0001', assisted: 0, minutesAgo: i),
        ],
      );
      final list = await games(c, world);
      final fit = GameFit(list, [
        for (var i = 0; i < 2; i++)
          const PlayRun(
            activityId: 'ACT-SORT_COLOR-0001',
            completed: true,
            trials: 4,
            independent: 4,
          ),
      ]);
      final asked = fit.after(
        list.firstWhere((a) => _id(a) == 'ACT-SORT_COLOR-0001'),
      )!;
      // The rule asks for a harder sorting game of the world. Not of this
      // topic: the other games of the topic come first.
      final n = await next(c, WorldTopic.coloursShapes, 'ACT-SORT_COLOR-0001');
      expect(asked.config.difficulty, 'D2');
      if (WorldTopic.of(asked) == WorldTopic.coloursShapes) {
        expect(n.activityId, _id(asked));
      } else {
        expect(n.topic, WorldTopic.coloursShapes);
      }

      // Hard: nothing harder of the same kind comes from the topic.
      final hard = _container(
        stored: [played('ACT-SORT_TRANSPORT-0201', assisted: 4)],
      );
      final all = await games(hard, world);
      final after = await next(
        hard,
        WorldTopic.transport,
        'ACT-SORT_TRANSPORT-0201',
      );
      final game = all.firstWhere((a) => _id(a) == after.activityId);
      expect(
        game.config.engineId.value == 'ENG.CATEGORY_SORT' &&
            game.config.difficulty != 'D1',
        isFalse,
        reason: after.activityId,
      );
    });
  });

  test('a specialist\'s plan never shows topics', () {
    expect(_container().read(topicsAllowedProvider), isTrue);
    expect(
      _container(childRef: '11111111-1111-4111-8111-111111111111')
          .read(topicsAllowedProvider),
      isFalse,
    );
  });

  test('tiles: all in the room, as large as possible', () {
    for (var n = 2; n <= 10; n++) {
      for (final (room, f) in [
        (const Size(640, 240), 1.0),
        (const Size(1040, 620), 1.5),
      ]) {
        final l = TopicTilesLayout(n, room, f);
        expect(l.rows * l.perRow, greaterThanOrEqualTo(n));
        expect(l.height, lessThanOrEqualTo(room.height + 0.01));
        expect(
          l.perRow * l.tile.width + (l.perRow - 1) * l.gap,
          lessThanOrEqualTo(room.width + 0.01),
        );
        expect(
          l.tile.shortestSide,
          greaterThanOrEqualTo(BinaaSizes.childTouchTarget),
        );
      }
    }
  });

  testWidgets('two steps to a game, and back one step at a time', (
    tester,
  ) async {
    setDevice(tester, _device('phone_small'), Orientation.landscape);
    final handle = tester.ensureSemantics();
    await openWorld(tester, const Locale('ar'), SkillWorld.thinking);
    expect(find.byKey(const Key('worldTopics')), findsOneWidget);
    expect(find.byKey(const Key('worldActivitiesList')), findsNothing);
    expect(find.text('عالم التفكير'), findsOneWidget);
    expect(find.bySemanticsLabel('الطيور'), findsOneWidget);

    await openTopic(tester, WorldTopic.birds);
    expect(find.byKey(const Key('worldTopics')), findsNothing);
    expect(find.text('الطيور'), findsOneWidget);
    expect(
      find.byKey(const Key('activityCard_ACT-BUILD_STEPS-0102')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('activityCard_ACT-SORT_COLOR-0001')),
      findsNothing,
    );
    expect(railSelected(tester, 'skills'), isTrue);

    // Into a game and out of it: the topic again.
    await tester.tap(
      find.byKey(const Key('playActivity_ACT-CATEGORY_SORT-0105')),
    );
    await tester.pump();
    await tester.pump();
    var query = appRouter(tester).state.uri.queryParameters;
    expect(query[playerWorldParameter], 'thinking');
    expect(query[topicParameter], 'birds');
    for (var i = 0; i < 50; i++) {
      if (find.byKey(const Key('playerPause')).evaluate().isNotEmpty) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('playerPause')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('playerLeave')));
    await settle(tester);
    query = appRouter(tester).state.uri.queryParameters;
    expect(query[topicParameter], 'birds');
    expect(find.text('الطيور'), findsOneWidget);
    expect(find.byKey(const Key('worldActivitiesList')), findsOneWidget);

    // Topic -> topics -> worlds.
    await tester.tap(find.byKey(const Key('worldBackButton')));
    await settle(tester);
    expect(find.byKey(const Key('worldTopics')), findsOneWidget);
    await tester.tap(find.byKey(const Key('worldBackButton')));
    await settle(tester);
    expect(find.byKey(const Key('skillsWorldScreen')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('an unknown topic shows the topics; in a small world a topic '
      'changes nothing', (tester) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    await openWorld(tester, const Locale('en'), SkillWorld.thinking);
    appRouter(tester).go('/child/demo/skills/thinking?topic=nothing');
    await settle(tester);
    expect(find.byKey(const Key('worldTopics')), findsOneWidget);
    appRouter(tester).go('/child/demo/skills/sounds?topic=birds');
    await settle(tester);
    expect(find.byKey(const Key('worldTopics')), findsNothing);
    expect(find.byKey(const Key('worldActivitiesList')), findsOneWidget);
    await tester.tap(find.byKey(const Key('worldBackButton')));
    await settle(tester);
    expect(find.byKey(const Key('skillsWorldScreen')), findsOneWidget);
  });

  testWidgets('only cards near the screen are built', (tester) async {
    setDevice(tester, _device('phone_small'), Orientation.landscape);
    await openWorld(tester, const Locale('en'), SkillWorld.thinking);
    await openTopic(tester, WorldTopic.animals);
    final cards = find.byWidgetPredicate(
      (w) => '${w.key}'.contains('activityCard_'),
    );
    expect(cards.evaluate().length, inInclusiveRange(3, 6));
    await showCard(tester, 'playActivity_ACT-MATCH_RELATED-0105');
  });

  group('fits', () {
    for (final device in testDevices) {
      for (final code in ['ar', 'en']) {
        for (final world in [SkillWorld.thinking, SkillWorld.shapesColours]) {
          testWidgets('${world.name} ${device.id} $code, system text 200 %', (
            tester,
          ) async {
            setDevice(tester, device, Orientation.landscape);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            tester.platformDispatcher.textScaleFactorTestValue = 2;
            await openWorld(tester, Locale(code), world);
            expect(tester.takeException(), isNull);
            expect(layoutProblems(tester), isEmpty);
            expect(find.byKey(const Key('itemPlaceholder')), findsNothing);
            final screen =
                Offset.zero &
                tester.view.physicalSize / tester.view.devicePixelRatio;
            final tiles = find.byWidgetPredicate(
              (w) => w is InkWell && '${w.key}'.contains('topic_'),
            );
            expect(tiles, findsNWidgets(world == SkillWorld.thinking ? 8 : 4));
            for (final e in tiles.evaluate()) {
              final rect = tester.getRect(find.byWidget(e.widget));
              expect(
                rect.shortestSide,
                greaterThanOrEqualTo(BinaaSizes.childTouchTarget),
              );
              expect(screen.intersect(rect), rect, reason: '${e.widget.key}');
            }
            // First on the start side.
            final x = [
              for (final e in tiles.evaluate().take(2))
                tester.getCenter(find.byWidget(e.widget)).dx,
            ];
            expect(code == 'ar' ? x[0] > x[1] : x[0] < x[1], isTrue);
            await openTopic(tester, WorldTopic.coloursShapes);
            expect(tester.takeException(), isNull);
            expect(worldLayoutProblems(tester), isEmpty);
          });
        }
      }
    }
  });

  group('goldens', () {
    void golden(
      String name,
      String code,
      String device,
      SkillWorld world, {
      WorldTopic? topic,
      BinaaThemeMode mode = BinaaThemeMode.standard,
    }) {
      final file = 'BK-143_${name}_${code}_${device}_landscape';
      testWidgets(file, (tester) async {
        setDevice(tester, _device(device), Orientation.landscape);
        await openWorld(tester, Locale(code), world, themeMode: mode);
        if (topic != null) await openTopic(tester, topic);
        expect(tester.takeException(), isNull);
        expect(worldLayoutProblems(tester), isEmpty);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/$file.png'),
        );
      });
    }

    for (final code in ['ar', 'en']) {
      for (final device in ['phone_small', 'ipad11']) {
        golden('topics_thinking', code, device, SkillWorld.thinking);
        golden('topics_shapes', code, device, SkillWorld.shapesColours);
        golden(
          'topic_birds',
          code,
          device,
          SkillWorld.thinking,
          topic: WorldTopic.birds,
        );
      }
    }
    for (final device in ['phone_small', 'ipad11']) {
      golden(
        'topics_thinking_lowstim',
        'ar',
        device,
        SkillWorld.thinking,
        mode: BinaaThemeMode.lowStimulation,
      );
      golden(
        'topics_thinking_highcontrast',
        'ar',
        device,
        SkillWorld.thinking,
        mode: BinaaThemeMode.highContrast,
      );
    }
  });
}
