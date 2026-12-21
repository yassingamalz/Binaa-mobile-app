// Widget tests of the BK-064 "played today" check (user decision
// 2026-12-19, «Sì, spunta leggera»): an activity card of a skill world
// carries a small green check when the child finished that activity on
// the device's current local date. The card stays playable; no score.
// - No results / a result of yesterday / an unfinished game: no check.
// - A finished game today: the check, in the top end corner (RTL: left,
//   LTR: right), with its screen-reader label from ARB.
// - «العب» still opens the player; back in the world the check is read
//   anew.
import 'package:benaa_app/src/app/routing/app_router.dart';
import 'package:benaa_app/src/child/world_activities.dart';
import 'package:benaa_app/src/data/local_results.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk064_helpers.dart';
import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

const _match = 'ACT-MATCH_SHAPE-0001';
const _odd = 'ACT-ODD_SHAPE-0001';
const _colour = 'ACT-ODD_COLOR-0001';

/// Fictional UUID only (CLAUDE.md section 2).
const _otherChild = '11111111-1111-4111-8111-111111111111';

Finder _check(String id) => find.byKey(Key('playedToday_$id'));

void main() {
  setUpAll(loadTestFonts);

  testWidgets('no results: no check on any card', (tester) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    await openWorldWithResults(tester, const Locale('ar'), []);
    expect(find.byKey(Key('activityCard_$_match')), findsOneWidget);
    for (final id in [_match, _odd, _colour]) {
      expect(_check(id), findsNothing, reason: id);
    }
  });

  testWidgets('a game finished today: check on that card only (RTL, top '
      'left corner), with its label', (tester) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    final handle = tester.ensureSemantics();
    await openWorldWithResults(tester, const Locale('ar'), [
      finishedGame(_match, playedTodayNow.subtract(const Duration(hours: 1))),
      // Not finished, or another child: no check.
      finishedGame(_odd, playedTodayNow, completed: false),
      finishedGame(_colour, playedTodayNow, childRef: _otherChild),
    ]);
    expect(_check(_match), findsOneWidget);
    expect(_check(_odd), findsNothing);
    expect(_check(_colour), findsNothing);
    expect(find.bySemanticsLabel(RegExp('لعبتها اليوم')), findsOneWidget);

    final card = tester.getRect(find.byKey(Key('activityCard_$_match')));
    final check = tester.getRect(_check(_match));
    // End side in RTL = left; top corner, inside the card.
    expect(check.center.dx, lessThan(card.left + card.width * 0.25));
    expect(check.center.dy, lessThan(card.top + card.height * 0.2));
    expect(card.contains(check.topLeft), isTrue);
    expect(card.contains(check.bottomRight - const Offset(1, 1)), isTrue);
    // Small: about 24 – 28 dp.
    expect(check.width, inInclusiveRange(24, 28));
    // No score, no lock.
    expect(find.byIcon(Icons.lock_rounded), findsNothing);
    expect(tester.takeException(), isNull);
    expect(layoutProblems(tester), isEmpty);
    handle.dispose();
  });

  testWidgets('LTR: the check is in the top right corner, labelled in '
      'English', (tester) async {
    setDevice(tester, _device('iphone'), Orientation.landscape);
    final handle = tester.ensureSemantics();
    await openWorldWithResults(tester, const Locale('en'), [
      finishedGame(_odd, DateTime(2026, 12, 19, 0, 5)),
    ]);
    expect(_check(_odd), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Played today')), findsOneWidget);
    final card = tester.getRect(find.byKey(Key('activityCard_$_odd')));
    final check = tester.getRect(_check(_odd));
    expect(check.center.dx, greaterThan(card.right - card.width * 0.25));
    expect(check.center.dy, lessThan(card.top + card.height * 0.2));
    expect(tester.takeException(), isNull);
    expect(layoutProblems(tester), isEmpty);
    handle.dispose();
  });

  testWidgets('a game finished yesterday: no check', (tester) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    await openWorldWithResults(tester, const Locale('ar'), [
      finishedGame(_match, DateTime(2026, 12, 18, 23, 59)),
    ]);
    expect(find.byKey(Key('activityCard_$_match')), findsOneWidget);
    expect(_check(_match), findsNothing);
  });

  testWidgets('results that cannot be read: no check, the world still '
      'shows', (tester) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    await openWorldWithResults(
      tester,
      const Locale('ar'),
      const [],
      reader: (childRef, since) async => throw StateError('no store'),
    );
    expect(find.byKey(Key('activityCard_$_match')), findsOneWidget);
    expect(_check(_match), findsNothing);
  });

  testWidgets('a card with the check still opens its game; back in the '
      'world the check is read anew', (tester) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    final stored = [finishedGame(_match, playedTodayNow)];
    await openWorldWithResults(tester, const Locale('en'), stored);
    expect(_check(_match), findsOneWidget);
    expect(_check(_odd), findsNothing);

    await tester.tap(find.byKey(const Key('playActivity_$_match')));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('playerScreen')), findsOneWidget);
    expect(appRouter(tester).state.pathParameters['activityId'], _match);
    // Meanwhile the child finishes the other game too (stored results).
    stored.add(finishedGame(_odd, playedTodayNow));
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
    // Leaving mid-game goes through the adult gate (FR-CM-09, BK-065).
    expect(find.byKey(const Key('adultGateDialog')), findsOneWidget);
    await typeDigits(tester, gateAnswer(tester));
    await settle(tester);
    // Back in the world it came from (BK-064).
    expect(find.byKey(const Key('worldActivitiesScreen')), findsOneWidget);
    expect(appRouter(tester).state.topRoute?.name, AppRoute.skillWorld.id);
    expect(appRouter(tester).state.pathParameters['world'], 'shapesColours');
    for (var i = 0; i < 50; i++) {
      if (_check(_odd).evaluate().isNotEmpty) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(_check(_match), findsOneWidget);
    expect(_check(_odd), findsOneWidget);
  });

  for (final mode in [
    BenaaThemeMode.lowStimulation,
    BenaaThemeMode.highContrast,
  ]) {
    testWidgets('check in ${mode.name} mode', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      await openWorldWithResults(tester, const Locale('ar'), [
        finishedGame(_colour, playedTodayNow),
      ], themeMode: mode);
      expect(_check(_colour), findsOneWidget);
      // Static: no animation around the check.
      expect(
        find.descendant(
          of: _check(_colour),
          matching: find.byWidgetPredicate(
            (w) => w is ImplicitlyAnimatedWidget || w is AnimatedWidget,
          ),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
      expect(layoutProblems(tester), isEmpty);
    });
  }

  group('played today provider', () {
    Future<Set<String>> played(List<ResultEvent> stored) async {
      final container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(() => playedTodayNow),
          storedResultsReaderProvider.overrideWithValue(
            (childRef, since) async => stored,
          ),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(playedTodayProvider, (_, _) {});
      addTearDown(sub.close);
      return container.read(playedTodayProvider.future);
    }

    test('only finished games of the demo child on today\'s date', () async {
      expect(await played([]), isEmpty);
      expect(
        await played([
          finishedGame(_match, DateTime(2026, 12, 19)),
          finishedGame(_odd, DateTime(2026, 12, 18, 23, 59, 59)),
          finishedGame(_colour, playedTodayNow, completed: false),
          finishedGame(_colour, playedTodayNow, childRef: _otherChild),
        ]),
        {_match},
      );
    });
  });
}
