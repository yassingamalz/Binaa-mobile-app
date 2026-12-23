// Helpers of the BK-064 tests (skill world with its assigned activities).
import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/app/providers.dart';
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/child/skill_world.dart';
import 'package:binaa_app/src/child/world_activities.dart'
    show assignedActivityIdsProvider;
import 'package:binaa_app/src/child/world_topics.dart';
import 'package:binaa_app/src/data/local_results.dart';
import 'package:binaa_app/src/demo/demo_child_profile.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';

/// A plan of one shape game: the other worlds have none.
const onlyShapes = ['ACT-ODD_SHAPE-0001'];

/// VIS games that stay one row of cards: as many as a world may have before
/// it shows its topics (BK-143), in the order of the demo list.
const manyVisIds = [
  'ACT-ODD_SHAPE-0001',
  'ACT-MATCH_SHAPE-0001',
  'ACT-ODD_COLOR-0001',
  'ACT-MATCH_OBJECT-0001',
  'ACT-MISSING_PART-0001',
  'ACT-COLOR_FIND-0001',
  'ACT-REPEAT_SEQUENCE-0001',
  'ACT-WHAT_IS_MISSING-0001',
  'ACT-SPOT_DIFFERENCE-0001',
  'ACT-REPEAT_SEQUENCE-0002',
  'ACT-WHAT_IS_MISSING-0002',
  'ACT-SPOT_DIFFERENCE-0002',
];

/// The same for COG, the largest world.
const manyCogIds = [
  'ACT-SORT_COLOR-0001',
  'ACT-MEMORY_ANIMAL-0001',
  'ACT-ODD_OBJECT-0001',
  'ACT-SORT_FRUIT_ANIMAL-0001',
  'ACT-MEMORY_FRUIT-0001',
  'ACT-SORT_CLOTHES_HOME-0001',
  'ACT-ODD_OBJECT-0002',
  'ACT-SEQUENCE_COMPLETE-0001',
  'ACT-MATCH_RELATED-0001',
  'ACT-DRAG_PUZZLE-0001',
  'ACT-OBJECT_FUNCTION-0001',
  'ACT-MAZE-0001',
];

/// Scrolls the cards of a world until the widget with [key] is whole on the
/// screen; the cards are only built near it (BK-143).
Future<void> showCard(WidgetTester tester, String key) async {
  final list = find.byKey(const Key('worldActivitiesList'));
  final target = find.byKey(Key(key));
  await tester.scrollUntilVisible(
    target,
    100,
    scrollable: find.descendant(of: list, matching: find.byType(Scrollable)),
  );
  await tester.ensureVisible(target);
  await tester.pump(const Duration(milliseconds: 300));
}

/// Opens [topic] of the world on the screen and waits for its pictures.
Future<void> openTopic(WidgetTester tester, WorldTopic topic) async {
  await tester.tap(find.byKey(Key('topic_${topic.name}')));
  await settle(tester);
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element, onError: (_, _) {});
    }
  });
  await settle(tester);
}

/// C02 of a child whose plan holds [assigned] only.
Future<void> pumpWorldsOfPlan(
  WidgetTester tester,
  Locale locale,
  List<String> assigned,
) async {
  rootBundle.clear();
  await tester.pumpWidget(
    _app(locale, (_, _) async => const [], assigned: assigned),
  );
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}

/// Reads the bundled content from the files, without the asset bundle
/// (provider tests outside a widget tree).
final fileContentReader = contentReaderProvider.overrideWithValue(
  (path) async => File('$contentAssetRoot$path').readAsStringSync(),
);

/// Pumps the app on the skills world C02 in [locale], taps the tile of
/// [world] and waits until its activities and pictures are loaded.
Future<void> openWorld(
  WidgetTester tester,
  Locale locale,
  SkillWorld world, {
  BinaaThemeMode themeMode = BinaaThemeMode.standard,
  List<String>? assigned,
}) async {
  if (assigned != null) {
    return openWorldWithResults(
      tester,
      locale,
      const [],
      themeMode: themeMode,
      world: world,
      assigned: assigned,
    );
  }
  // Futures cached by an earlier test never complete in this one.
  rootBundle.clear();
  await pumpBinaaApp(
    tester,
    locale,
    startScreen: BinaaStartScreen.skillsWorld,
    themeMode: themeMode,
  );
  await tester.tap(find.byKey(Key('world_${world.name}')));
  await settle(tester);
  // The activities come from the asset bundle (real I/O).
  for (var i = 0; i < 50; i++) {
    final loading = find.byKey(const Key('worldActivitiesLoading'));
    if (loading.evaluate().isEmpty) break;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element, onError: (_, _) {});
    }
  });
  await settle(tester);
}

/// The router of the pumped app.
GoRouter appRouter(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).first));

/// True when the rail item [name] is selected (needs semantics on).
bool railSelected(WidgetTester tester, String name) {
  final semantics = tester.getSemantics(find.byKey(Key('nav_$name')));
  return semantics.flagsCollection.isSelected == Tristate.isTrue;
}

/// Fixed "now" of the device (local time) for the "played today"
/// check (BK-064).
final playedTodayNow = DateTime(2026, 12, 19, 10, 30);

/// Fictional UUID only (CLAUDE.md section 2).
const _session = '33333333-3333-4333-8333-333333333333';
var _n = 0;

/// An `activity_ended` event of [activityId] at the local [time]
/// (finished unless [completed] is false).
ResultEvent finishedGame(
  String activityId,
  DateTime time, {
  bool completed = true,
  String childRef = demoChildRefUuid,
}) => ResultEvent(
  eventId:
      'aaaaaaaa-aaaa-4aaa-8aaa-${(++_n).toRadixString(16).padLeft(12, '0')}',
  eventType: ResultEventType.activityEnded,
  childRef: childRef,
  sessionId: _session,
  activityId: ActivityId(activityId),
  activityVersion: 1,
  engineId: EngineId('ENG.MATCH_IDENTICAL'),
  skillIds: TargetSkills(primary: SkillId('VIS.DIS')),
  context: PlayContext.home,
  isFreePractice: true,
  deviceTime: time,
  deviceTzOffsetMin: time.timeZoneOffset.inMinutes,
  appVersion: '0.1.0',
  payload: {'completed': completed, 'trialsDone': 4, 'trialsTotal': 4},
);

/// The app on the skills world C02, as [BinaaApp] builds it, with the
/// clock fixed at [playedTodayNow] and the stored results read by [reader] (one
/// scope: overrides in a nested scope would not reach the router).
Widget _app(
  Locale locale,
  StoredResultsReader reader, {
  BinaaThemeMode themeMode = BinaaThemeMode.standard,
  List<String>? assigned,
}) => ProviderScope(
  overrides: [
    initialLocaleProvider.overrideWithValue(locale),
    initialComfortSettingsProvider.overrideWithValue(
      ComfortSettings.forMode(themeMode),
    ),
    currentChildProvider.overrideWithValue(demoChildProfile),
    initialLocationProvider.overrideWithValue(
      AppRoute.skillsWorld.location(childRef: demoChildProfile.childRef),
    ),
    clockProvider.overrideWithValue(() => playedTodayNow),
    storedResultsReaderProvider.overrideWithValue(reader),
    if (assigned != null)
      assignedActivityIdsProvider.overrideWithValue(assigned),
  ],
  child: const BinaaRouterApp(),
);

/// Like [openWorld], on [_app] with the stored results [stored] (or
/// [reader]) and the clock at [playedTodayNow]. Without [assigned] the
/// world of shapes and colours has [manyVisIds] and shows its cards.
Future<void> openWorldWithResults(
  WidgetTester tester,
  Locale locale,
  List<ResultEvent> stored, {
  BinaaThemeMode themeMode = BinaaThemeMode.standard,
  StoredResultsReader? reader,
  SkillWorld world = SkillWorld.shapesColours,
  List<String>? assigned,
}) async {
  rootBundle.clear();
  await tester.pumpWidget(
    _app(
      locale,
      reader ??
          (childRef, since) async => [
            for (final e in stored)
              if (e.childRef == childRef) e,
          ],
      themeMode: themeMode,
      assigned:
          assigned ?? (world == SkillWorld.shapesColours ? manyVisIds : null),
    ),
  );
  await waitForWorlds(tester);
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element, onError: (_, _) {});
    }
  });
  await settle(tester);
  await tester.tap(find.byKey(Key('world_${world.name}')));
  await settle(tester);
  for (var i = 0; i < 50; i++) {
    final loading = find.byKey(const Key('worldActivitiesLoading'));
    if (loading.evaluate().isEmpty) break;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element, onError: (_, _) {});
    }
  });
  await settle(tester);
}

/// [layoutProblems] of a world with more games than fit: the next card
/// shows only its edge on purpose (BK-127, BK-131), so the title and the
/// button of a card at the edge of the row may be cut (the caller scrolls
/// to every button and checks it whole). Everything else counts.
List<String> worldLayoutProblems(WidgetTester tester) {
  final list = find.byKey(const Key('worldActivitiesList'));
  if (list.evaluate().isEmpty) return layoutProblems(tester);
  final row = tester.getRect(list);
  final cut = <String>{};
  for (final e
      in find
          .byWidgetPredicate((w) => '${w.key}'.contains("activityCard_"))
          .evaluate()) {
    final card = find.byKey(e.widget.key!);
    final r = tester.getRect(card);
    if (r.left >= row.left - 0.5 && r.right <= row.right + 0.5) continue;
    for (final t in tester.widgetList<Text>(
      find.descendant(of: card, matching: find.byType(Text)),
    )) {
      if (t.data case final text?) cut.add(text);
    }
  }
  return [
    for (final p in layoutProblems(tester))
      if (!(p.startsWith('cut or outside the screen: "') &&
          cut.any((t) => p.contains(t))))
        p,
  ];
}
