// Widget and unit tests of the child side (wave B2):
// - BK-063 C03 today's activities: «ابدأ التدريب» opens today's list, a
//   card opens C04, done for today shows «خلّصت!» with only a way home.
// - BK-065 C04 details → C05; the player writes the active child, the
//   assignment and the context; leaving goes through the adult gate; the
//   last activity of today shows the "day completed" end (no new one).
// - BK-066 comfort settings: the child scope applies low stimulation and
//   animation off; P05 shows the specialist's accommodations read-only.
// - BK-067 C07/C08/C09 open from the rail; no percentage anywhere (D23);
//   rewards are milestones, never bought (D24); progress rules.
// - BK-078 a center session tags a question as adult-assisted.

import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/demo/demo_child_profile.dart';
import 'package:binaa_app/src/features/auth/auth_models.dart';
import 'package:binaa_app/src/features/child/child_comfort.dart';
import 'package:binaa_app/src/features/child/child_data.dart';
import 'package:binaa_app/src/features/child/child_progress.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_app/src/play/activity_player_screen.dart';
import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk063_helpers.dart';
import 'bk064_helpers.dart';
import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

Finder _key(String key) => find.byKey(Key(key));

bool _anyPercent(WidgetTester tester) => find
    .byWidgetPredicate((w) => w is Text && (w.data ?? '').contains('%'))
    .evaluate()
    .isNotEmpty;

void main() {
  setUpAll(loadTestFonts);

  group('BK-067 progress rules', () {
    test('badges, rewards and frames come from effort, never accuracy', () {
      const none = ChildProgress();
      expect(none.badges, isEmpty);
      expect(none.rewards, isEmpty);
      final one = none.withCompletion('COG');
      expect(one.stars, starsPerActivity);
      expect(one.badges, contains(ChildBadge.firstStar));
      expect(one.worldsVisited, isNotEmpty);
      // Thresholds go up; a reward never goes away (no spending, D24).
      var p = none;
      for (var i = 0; i < 20; i++) {
        p = p.withCompletion(i.isEven ? 'VIS' : 'COG');
      }
      expect(p.stars, 20 * starsPerActivity);
      expect(p.rewards, contains(ChildReward.headphones));
      expect(p.badges, containsAll([ChildBadge.puzzle, ChildBadge.thinking]));
      expect(AvatarFrame.sky.unlockedBy(p), isTrue);
      final again = p.withCompletion('VIS');
      expect(again.rewards.containsAll(p.rewards), isTrue);
    });

    test('the next reward and the way to it (U19)', () {
      const none = ChildProgress();
      expect(none.nextReward, ChildReward.values.first);
      expect(none.towardsNextReward, 0);
      expect(const ChildProgress(stars: 45).nextReward, ChildReward.values[1]);
      expect(const ChildProgress(stars: 45).towardsNextReward, 0.5);
      // BK-133: more stickers after the first six.
      final all = ChildProgress(stars: ChildReward.values.last.stars);
      expect(all.nextReward, isNull);
      expect(all.towardsNextReward, 1);
    });

    test('progress survives a JSON round trip', () {
      final p = demoChildProgress.withCompletion('AUD');
      expect(ChildProgress.fromJson(p.toJson()).stars, p.stars);
      expect(
        ChildProgress.fromJson(p.toJson()).badges,
        contains(ChildBadge.listening),
      );
    });
  });

  group('BK-063 C03 today', () {
    testWidgets('start training opens today with the session of the day, '
        'a card opens C04 and its start opens C05', (tester) async {
      setDevice(tester, _device('ipad11'), Orientation.landscape);
      await pumpChildApp(tester);
      await tester.tap(_key('startTrainingButton'));
      await loadChild(tester);
      expect(_key('todayActivitiesScreen'), findsOneWidget);
      for (final id in todayIds) {
        expect(_key('todayPlay_$id'), findsOneWidget, reason: id);
      }
      expect(_anyPercent(tester), isFalse);
      await tester.tap(_key('todayPlay_${todayIds.first}'));
      await loadChild(tester);
      expect(_key('activityDetailsScreen'), findsOneWidget);
      expect(_key('detailsGoal'), findsOneWidget);
      expect(
        find.text('ضع إصبعك على النقطة الخضراء واتبع الخط'),
        findsOneWidget,
      );
      await tester.tap(_key('detailsStart'));
      await loadChild(tester);
      expect(find.byType(ActivityPlayerScreen), findsOneWidget);
    });

    testWidgets('a played card shows the check; all played: done for '
        'today with only the way home', (tester) async {
      setDevice(tester, _device('ipad11'), Orientation.landscape);
      await pumpChildApp(
        tester,
        location: AppRoute.todayActivities.location(
          childRef: demoChildProfile.childRef,
        ),
        stored: [finishedGame(todayIds.first, playedTodayNow)],
      );
      expect(_key('todayDone_${todayIds.first}'), findsOneWidget);
      expect(_key('todayPlay_${todayIds[1]}'), findsOneWidget);

      await pumpChildApp(
        tester,
        location: AppRoute.todayActivities.location(
          childRef: demoChildProfile.childRef,
        ),
        stored: [for (final id in todayIds) finishedGame(id, playedTodayNow)],
      );
      expect(_key('todayAllDone'), findsOneWidget);
      expect(find.text('أنهيت!'), findsOneWidget);
      expect(_key('todayPlay_${todayIds.first}'), findsNothing);
      await tester.tap(_key('todayGoHome'));
      await loadChild(tester);
      expect(_key('childHomeScreen'), findsOneWidget);
    });
  });

  group('BK-067 C07 C08 C09', () {
    for (final (nav, screen) in [
      ('achievements', 'achievementsScreen'),
      ('rewards', 'rewardsScreen'),
      ('progress', 'progressScreen'),
    ]) {
      testWidgets('the rail opens $screen; no percentage', (tester) async {
        setDevice(tester, _device('ipad11'), Orientation.landscape);
        await pumpChildApp(tester);
        await tester.tap(_key('nav_$nav'));
        await loadChild(tester);
        expect(_key(screen), findsOneWidget);
        expect(_key('childNavRail'), findsOneWidget);
        expect(_anyPercent(tester), isFalse);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('C07: demo badges earned, the others locked', (tester) async {
      setDevice(tester, _device('ipad11'), Orientation.landscape);
      await pumpChildApp(
        tester,
        location: AppRoute.achievements.location(
          childRef: demoChildProfile.childRef,
        ),
      );
      final earned = demoChildProgress.badges;
      for (final b in ChildBadge.values) {
        expect(
          _key('badge_${b.name}_${earned.contains(b) ? 'earned' : 'locked'}'),
          findsOneWidget,
          reason: b.name,
        );
      }
    });

    testWidgets('C08: rewards open at star milestones, no buy button; '
        'the avatar choice changes the home avatar', (tester) async {
      setDevice(tester, _device('ipad11'), Orientation.landscape);
      await pumpChildApp(
        tester,
        location: AppRoute.rewards.location(
          childRef: demoChildProfile.childRef,
        ),
      );
      // The page of the next sticker (BK-133: six on a page).
      for (final r in ChildReward.values.take(6)) {
        final open = demoChildProgress.stars >= r.stars;
        expect(
          _key('reward_${r.name}_${open ? 'unlocked' : 'locked'}'),
          findsOneWidget,
          reason: r.name,
        );
      }
      // Two rows of three; only the next reward has the filling bar (U19).
      Rect tile(int i) =>
          tester.getRect(_key('reward_${ChildReward.values[i].name}'));
      expect(tile(2).top, tile(0).top);
      expect(tile(3).top, greaterThan(tile(0).bottom));
      expect(tile(5).top, tile(3).top);
      expect(_key('nextRewardBar'), findsOneWidget);
      expect(
        find.descendant(
          of: _key('reward_${demoChildProgress.nextReward!.name}'),
          matching: _key('nextRewardFrame'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('شراء'), findsNothing);
      await tester.tap(_key('avatarCharacter_girl'));
      await loadChild(tester);
      await tester.tap(_key('nav_home'));
      await loadChild(tester);
      expect(_key('childHomeScreen'), findsOneWidget);
    });
  });

  group('BK-065 / BK-078 player', () {
    testWidgets('home: results carry the child, the assignment and home', (
      tester,
    ) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      final h = await pumpPlayer(
        tester,
        const Locale('ar'),
        assignmentId: '44444444-4444-4444-8444-444444444444',
      );
      final first = h.sink.events.first;
      expect(first.context, PlayContext.home);
      expect(first.childRef, demoChildRefUuid);
      expect(first.assignmentId, '44444444-4444-4444-8444-444444444444');
      expect(first.isFreePractice, isFalse);
      expect(_key('centerSessionBar'), findsNothing);
    });

    testWidgets('leaving is one tap: earlier questions are kept, the game '
        'ends early (U05)', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      final h = await pumpPlayer(tester, const Locale('ar'));
      await tester.tap(answerCard(currentOptions(tester).odd));
      await waitFeedback(tester);
      await tester.tap(_key('playerPause'));
      await tester.pump();
      for (final (key, icon) in [
        ('playerContinue', Icons.play_arrow_rounded),
        ('playerLeave', Icons.home_rounded),
      ]) {
        expect(
          find.descendant(of: _key(key), matching: find.byIcon(icon)),
          findsOneWidget,
        );
      }
      await tester.tap(_key('playerLeave'));
      await tester.pump();
      expect(h.exits, hasLength(1));
      expect(
        h.sink.events.where((e) => e.eventType == ResultEventType.trialResult),
        hasLength(1),
      );
      final end = h.sink.events.last;
      expect(end.eventType, ResultEventType.activityEnded);
      expect(end.payload['completed'], isFalse);
    });

    testWidgets('last of today: the day-completed end without a new '
        'activity', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      final h = await pumpPlayer(tester, const Locale('ar'), lastOfToday: true);
      for (var i = 0; i < 12; i++) {
        if (_key('completedView').evaluate().isNotEmpty) break;
        await tester.tap(answerCard(currentOptions(tester).odd));
        await waitFeedback(tester);
      }
      expect(h.sink.events.last.eventType, ResultEventType.activityEnded);
      await precacheAll(tester);
      expect(_key('completedView'), findsOneWidget);
      expect(_key('completedNewActivity'), findsNothing);
      expect(_key('completedBack'), findsOneWidget);
      expect(find.text('أنهيت كل ألعاب اليوم!'), findsOneWidget);
    });

    testWidgets('center session: tag and one tap marks the question as '
        'adult-assisted', (tester) async {
      setDevice(tester, _device('ipad11'), Orientation.landscape);
      final h = await pumpPlayer(
        tester,
        const Locale('ar'),
        overrides: [
          playContextProvider.overrideWithValue(PlayContext.centerSession),
        ],
      );
      expect(_key('centerSessionTag'), findsOneWidget);
      await tester.tap(_key('adultAssistButton'));
      await tester.pump();
      expect(find.text('سُجّلت المساعدة'), findsOneWidget);
      await tester.tap(answerCard(currentOptions(tester).odd));
      await waitFeedback(tester);
      final assist = h.sink.events.where(
        (e) => e.eventType == ResultEventType.adultAssist,
      );
      expect(assist, hasLength(1));
      expect(assist.single.payload['trialIndex'], 0);
      final trials = [
        for (final e in h.sink.events)
          if (e.eventType == ResultEventType.trialResult) e,
      ];
      expect(trials.first.payload['adultAssisted'], isTrue);
      expect(trials.first.payload['independent'], isFalse);
      expect(trials.first.payload['assisted'], isTrue);
      for (final e in h.sink.events) {
        expect(e.context, PlayContext.centerSession);
      }
      // The next question is not tagged.
      await tester.tap(answerCard(currentOptions(tester).odd));
      await waitFeedback(tester);
      final second = h.sink.events
          .where((e) => e.eventType == ResultEventType.trialResult)
          .elementAt(1);
      expect(second.payload['adultAssisted'], isNull);
    });

    test('eastern numerals only when asked (D16)', () {
      expect(applyNumerals('3 تفاحات', eastern: false), '3 تفاحات');
      expect(applyNumerals('3 تفاحات و 10', eastern: true), '٣ تفاحات و ١٠');
    });
  });

  group('BK-066 comfort', () {
    testWidgets('the child scope applies low stimulation and no animation', (
      tester,
    ) async {
      late BinaaTokens tokens;
      late bool noAnimation;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            childComfortProvider.overrideWithValue(
              const PlanComfortSettings(
                lowStimulation: true,
                animationOn: false,
              ),
            ),
          ],
          child: MaterialApp(
            theme: BinaaTheme.forMode(BinaaThemeMode.standard),
            home: ChildComfortScope(
              child: Builder(
                builder: (context) {
                  tokens = BinaaTokens.of(context);
                  noAnimation = MediaQuery.of(context).disableAnimations;
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
      expect(tokens.mode, BinaaThemeMode.lowStimulation);
      expect(noAnimation, isTrue);
    });

    testWidgets('P05: guardian toggles; accommodations only shown', (
      tester,
    ) async {
      setDevice(tester, _device('iphone'), Orientation.portrait);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: BinaaTheme.forMode(BinaaThemeMode.standard),
            locale: const Locale('en'),
            supportedLocales: binaaSupportedLocales,
            localizationsDelegates: binaaLocalizationsDelegates,
            home: ChildComfortScreen(
              child: const LinkedChild(
                childRef: 'demo',
                displayName: 'Sami',
                consentGiven: true,
              ),
              onBack: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_key('childComfortScreen'), findsOneWidget);
      expect(_key('comfortAccommodations'), findsOneWidget);
      expect(find.text('Tap instead of drag'), findsOneWidget);
      // Read-only: no switch inside the specialist's section.
      expect(
        find.descendant(
          of: _key('comfortAccommodations'),
          matching: find.byType(Switch),
        ),
        findsNothing,
      );
      await tester.tap(_key('comfortLowStimulation'));
      await tester.pumpAndSettle();
      expect(_key('comfortSaved'), findsOneWidget);
      final tile = tester.widget<SwitchListTile>(_key('comfortLowStimulation'));
      expect(tile.value, isTrue);
    });
  });
}
