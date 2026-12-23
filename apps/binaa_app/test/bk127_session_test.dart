// BK-127: more games, a daily session and the way to the next game.
// - dailySession: five games of five worlds, the same all day, other games
//   the next days, every game in turn, easier first.
// - nextInWorldProvider: the next game of the same world, round again.
// - RewardStep: the way to the next sticker before and after a game.
// - End screen: dots of the session, sticker, picture of the next game;
//   on the last game only the way back (NFR-SAFE-04).
// - The -0002 games fit on the smallest phone and on a tablet.
// Goldens: end screen (next game, new sticker) and five of the new games:
//   flutter test --update-goldens test/bk127_session_test.dart
import 'dart:io';

import 'package:binaa_app/src/child/skill_world.dart';
import 'package:binaa_app/src/child/world_activities.dart';
import 'package:binaa_app/src/choice/child_gender.dart';
import 'package:binaa_app/src/features/child/child_progress.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_app/src/play/activity_player_screen.dart' show PlaySizes;
import 'package:binaa_app/src/play/completed_view.dart';
import 'package:binaa_app/src/play/play_background.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk131_content_test.dart' show bk131Games;
import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

ProviderContainer _container() {
  final c = ProviderContainer(
    overrides: [
      contentReaderProvider.overrideWithValue(
        (path) async => File('$contentAssetRoot$path').readAsStringSync(),
      ),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Future<List<LoadedActivity>> _all(ProviderContainer c) async => [
  for (final id in demoActivityIds)
    if (await c.read(activityProvider(id).future) case final a
        when c.read(offeredHereProvider)(a))
      a,
];

String _id(LoadedActivity a) => a.config.activityId.value;

void main() {
  setUpAll(loadTestFonts);

  group('daily session', () {
    test('five games of five worlds, the same all day, easier first', () async {
      final all = await _all(_container());
      expect(all.length, greaterThan(40));
      for (var d = 0; d < 60; d++) {
        final day = DateTime(2026, 12, 22 + d);
        final s = dailySession(all, day);
        expect(s, hasLength(dailySessionSize), reason: '$day');
        expect({for (final a in s) a.config.domain}, hasLength(5));
        expect(
          dailySession(all, day.add(const Duration(hours: 9))).map(_id),
          s.map(_id),
        );
        final levels = [for (final a in s) a.config.difficulty ?? ''];
        expect(levels, [...levels]..sort());
      }
    });

    test('other games the next day; every game has its turn', () async {
      final all = await _all(_container());
      Set<String> on(int d) => {
        for (final a in dailySession(all, DateTime(2026, 12, 22 + d))) _id(a),
      };
      expect(on(0).intersection(on(1)).length, lessThanOrEqualTo(1));
      // One whole round: the worlds take turns, so the largest world needs
      // its number of games times the number of worlds, five turns a day.
      final perWorld = <String, int>{};
      for (final a in all) {
        perWorld.update(a.config.domain.value, (n) => n + 1, ifAbsent: () => 1);
      }
      final turns =
          perWorld.values.reduce((a, b) => a > b ? a : b) * perWorld.length;
      final days = (turns / dailySessionSize).ceil() + 1;
      final seen = {for (var d = 0; d < days; d++) ...on(d)};
      expect(seen, {for (final a in all) _id(a)});
    });

    test('a short list is given whole', () async {
      final few = (await _all(_container())).take(3).toList();
      expect(dailySession(few, DateTime(2026, 12, 22)), few);
    });
  });

  test('the next game stays in the same world, round again', () async {
    final c = _container();
    final world = SkillWorld.focus;
    c.listen(worldActivitiesProvider(world), (_, _) {});
    final ids = [
      for (final a in await c.read(worldActivitiesProvider(world).future))
        _id(a),
    ];
    expect(ids.length, greaterThan(1));
    for (final (i, id) in ids.indexed) {
      expect(
        await c.read(
          nextInWorldProvider((world: world, activityId: id)).future,
        ),
        ids[(i + 1) % ids.length],
      );
    }
  });

  test('the step to the next sticker', () {
    const before = ChildProgress(stars: 27, completed: 9);
    final step = RewardStep.between(before, before.withCompletion('COG'))!;
    expect(step.reward, before.nextReward);
    expect(step.from, before.towardsNextReward);
    if (!step.unlocked) expect(step.to, greaterThan(step.from));
    // The game that reaches the threshold opens the sticker.
    var p = const ChildProgress();
    RewardStep? s;
    do {
      final after = p.withCompletion('COG');
      s = RewardStep.between(p, after);
      p = after;
    } while (!s!.unlocked);
    expect(s.to, 1);
    expect(p.rewards, contains(s.reward));
    const all = ChildProgress(stars: 100000, completed: 1000);
    expect(RewardStep.between(all, all.withCompletion('COG')), isNull);
  });

  group('end screen', () {
    Future<void> pump(
      WidgetTester tester, {
      required String device,
      required Locale locale,
      required RewardStep reward,
      bool last = false,
      VoidCallback? onNext,
    }) async {
      setDevice(
        tester,
        testDevices.firstWhere((d) => d.id == device),
        Orientation.landscape,
      );
      final next = await tester.runAsync(
        () => _container().read(activityProvider('ACT-COUNTING-0002').future),
      );
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: BinaaTheme.forMode(BinaaThemeMode.standard),
            locale: locale,
            supportedLocales: binaaSupportedLocales,
            localizationsDelegates: binaaLocalizationsDelegates,
            home: Scaffold(
              body: Stack(
                fit: StackFit.expand,
                children: [
                  const PlayBackground(),
                  SafeArea(
                    child: CompletedView(
                      praise: locale.languageCode == 'ar'
                          ? 'أحسنت!'
                          : 'Well done!',
                      gender: ChildGender.boy,
                      sizes: PlaySizes(device == 'ipad11' ? 1.5 : 1),
                      showNewActivity: !last,
                      session: (done: last ? 5 : 2, total: 5),
                      reward: reward,
                      next: last ? null : next,
                      onNewActivity: onNext ?? () {},
                      onBack: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await precacheAll(tester);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
      expect(layoutProblems(tester), isEmpty);
    }

    const near = RewardStep(
      reward: ChildReward.headphones,
      from: 0.4,
      to: 0.6,
      unlocked: false,
    );
    const open = RewardStep(
      reward: ChildReward.headphones,
      from: 0.8,
      to: 1,
      unlocked: true,
    );

    testWidgets('next game in one tap', (tester) async {
      var opened = 0;
      await pump(
        tester,
        device: 'phone_small',
        locale: const Locale('ar'),
        reward: near,
        onNext: () => opened++,
      );
      expect(find.byKey(const Key('completedSession')), findsOneWidget);
      expect(find.byKey(const Key('completedNextPicture')), findsOneWidget);
      await tester.tap(find.text('اللعبة التالية'));
      expect(opened, 1);
    });

    testWidgets('the last game offers only the way back', (tester) async {
      await pump(
        tester,
        device: 'phone_small',
        locale: const Locale('ar'),
        reward: open,
        last: true,
      );
      expect(find.text('اللعبة التالية'), findsNothing);
      expect(find.byKey(const Key('completedNextPicture')), findsNothing);
    });

    for (final code in ['ar', 'en']) {
      for (final device in ['phone_small', 'iphone', 'ipad11']) {
        for (final (state, reward) in [('next', near), ('sticker', open)]) {
          final name = 'BK-127_completed_${state}_${code}_${device}_landscape';
          testWidgets(name, (tester) async {
            await pump(
              tester,
              device: device,
              locale: Locale(code),
              reward: reward,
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

  group('new games', () {
    final news = [
      for (final id in demoActivityIds)
        if (id.endsWith('-0002') &&
            // BK-131 has its own goldens (bk131_content_test.dart).
            !bk131Games.contains(id) &&
            !id.contains('EMOTION') &&
            !id.contains('SOUND_WORD') &&
            !id.contains('ODD_OBJECT') &&
            // BK-130 has its own goldens (bk130_golden_test.dart).
            !id.contains('BUBBLES') &&
            !id.contains('COLORING') &&
            !id.contains('BUILD_STEPS'))
          id,
    ];
    test('fifteen', () => expect(news, hasLength(15)));
    for (final id in news) {
      final short = id.substring(4, id.length - 5).toLowerCase();
      for (final (code, device) in [
        ('ar', 'phone_small'),
        ('en', 'phone_small'),
        ('ar', 'ipad11'),
      ]) {
        final name = 'BK-127_${short}_${code}_${device}_landscape';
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
  });
}
