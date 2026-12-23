// Widget tests of BK-064: a skill world opened from C02 lists the child's
// assigned activities of its domain (FR-CM-03).
// - Assigned = demoActivityIds [Assumption – pending D27]; the domain comes
//   from each activity's config; activities that cannot load are left out.
// - A tile of C02 opens its world; back (button or rail) returns to C02.
// - «العب» opens the player C05 with the right activityId; leaving the
//   player returns to the world.
// - A world with no assigned activity shows the calm empty state (no lock).
// - Fits without overflow on every device, ar and en, text scale 1.15,
//   low-stimulation and high-contrast mode.
import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/child/skill_world.dart';
import 'package:binaa_app/src/child/world_activities.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk064_helpers.dart';
import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

/// The VIS activities of the demo list, in assignment order.
const _visIds = [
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
  'ACT-MISSING_PART-0002',
  'ACT-COLOR_FIND-0002',
  'ACT-MATCH_OBJECT-0002',
  'ACT-COLORING-0001',
  'ACT-COLORING-0002',
  'ACT-SORT_TRANSPORT-0201',
  'ACT-MISSING_PART-0201',
  'ACT-SORT_ROOMS-0201',
  'ACT-WHAT_IS_MISSING-0201',
  'ACT-SORT_PARTS-0201',
  'ACT-SORT_ELECTRIC-0201',
  'ACT-MEMORY_THINGS-0201',
  'ACT-SORT_USES-0201',
  'ACT-SORT_TRANSPORT-0202',
];

/// The VIS activities among the shape and colour activities.
const _shapeVisIds = [
  'ACT-ODD_SHAPE-0001',
  'ACT-MATCH_SHAPE-0001',
  'ACT-ODD_COLOR-0001',
];

void main() {
  setUpAll(loadTestFonts);

  testWidgets('a C02 tile opens its world with the assigned activities of '
      'that domain', (tester) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    final handle = tester.ensureSemantics();
    await openWorld(tester, const Locale('ar'), SkillWorld.shapesColours);
    expect(find.byKey(const Key('worldActivitiesScreen')), findsOneWidget);
    expect(appRouter(tester).state.topRoute?.name, AppRoute.skillWorld.id);
    expect(find.text('عالم الأشكال والألوان'), findsOneWidget);
    // The VIS activities of the demo list, in assignment order.
    final xs = <double>[];
    for (final id in _visIds) {
      expect(find.byKey(Key('activityCard_$id')), findsOneWidget, reason: id);
      xs.add(tester.getCenter(find.byKey(Key('activityCard_$id'))).dx);
    }
    // RTL: the first card is on the right.
    expect(xs, [...xs]..sort((a, b) => b.compareTo(a)));
    // The COG activity is not in this world.
    expect(
      find.byKey(const Key('activityCard_ACT-SORT_COLOR-0001')),
      findsNothing,
    );
    // Titles from the activities' own content strings.
    expect(find.text('الشكل المختلف'), findsOneWidget);
    expect(find.text('الشكل المطابق'), findsOneWidget);
    expect(find.text('اللون المختلف'), findsOneWidget);
    expect(find.text('الصورة المطابقة'), findsOneWidget);
    expect(find.text('العب'), findsNWidgets(_visIds.length));
    // Pictures drawn from the content set, never placeholders.
    expect(find.byKey(const Key('cardItem_0')), findsNWidgets(_visIds.length));
    expect(find.byKey(const Key('itemPlaceholder')), findsNothing);
    // No lock, no score on the cards.
    expect(find.byIcon(Icons.lock_rounded), findsNothing);
    expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
    expect(find.byKey(const Key('worldEmptyState')), findsNothing);
    // Skills stays highlighted in the rail.
    expect(railSelected(tester, 'skills'), isTrue);
    expect(railSelected(tester, 'home'), isFalse);
    handle.dispose();
  });

  testWidgets('the thinking world lists the sort activity, in English', (
    tester,
  ) async {
    setDevice(tester, _device('iphone'), Orientation.landscape);
    await openWorld(tester, const Locale('en'), SkillWorld.thinking);
    expect(
      find.byKey(const Key('activityCard_ACT-SORT_COLOR-0001')),
      findsOneWidget,
    );
    expect(find.text('Sort the colours'), findsOneWidget);
    expect(find.text('Play'), findsWidgets);
    expect(find.byKey(const Key('worldEmptyState')), findsNothing);
  });

  testWidgets('a world with no assigned activity shows the calm empty state', (
    tester,
  ) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    await openWorld(
      tester,
      const Locale('ar'),
      SkillWorld.focus,
      assigned: onlyShapes,
    );
    expect(find.byKey(const Key('worldEmptyState')), findsOneWidget);
    expect(find.text('لا توجد ألعاب هنا الآن'), findsOneWidget);
    expect(find.text('اختر عالمًا آخر لتلعب فيه'), findsOneWidget);
    expect(find.byKey(const Key('worldActivitiesList')), findsNothing);
    expect(find.byKey(const Key('comingSoonScreen')), findsNothing);
    expect(find.byIcon(Icons.lock_rounded), findsNothing);
    // Its button goes back to the worlds.
    await tester.tap(find.byKey(const Key('worldEmptyBack')));
    await settle(tester);
    expect(find.byKey(const Key('skillsWorldScreen')), findsOneWidget);
  });

  testWidgets('«العب» opens the player with that activity; leaving it goes '
      'back to the world', (tester) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    await openWorld(tester, const Locale('ar'), SkillWorld.shapesColours);
    await tester.tap(
      find.byKey(const Key('playActivity_ACT-MATCH_SHAPE-0001')),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('playerScreen')), findsOneWidget);
    final state = appRouter(tester).state;
    expect(state.topRoute?.name, AppRoute.activityPlayer.id);
    expect(state.pathParameters['activityId'], 'ACT-MATCH_SHAPE-0001');
    expect(
      state.uri.queryParameters[playerWorldParameter],
      SkillWorld.shapesColours.name,
    );
  });

  testWidgets('leaving a player opened from a world returns to the world', (
    tester,
  ) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    await openWorld(tester, const Locale('en'), SkillWorld.shapesColours);
    await tester.tap(find.byKey(const Key('playActivity_ACT-ODD_SHAPE-0001')));
    await tester.pump();
    await tester.pump();
    // Wait for the player's content, then pause and leave.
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
    // No adult gate: the child stays in child mode (FR-CM-09, U05).
    expect(find.byKey(const Key('adultGateDialog')), findsNothing);
    expect(find.byKey(const Key('worldActivitiesScreen')), findsOneWidget);
    expect(appRouter(tester).state.pathParameters['world'], 'shapesColours');
    // Out of child mode still needs an adult.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byKey(const Key('adultGateDialog')), findsOneWidget);
  });

  testWidgets('the back button and Skills in the rail return to C02', (
    tester,
  ) async {
    setDevice(tester, _device('iphone'), Orientation.landscape);
    final handle = tester.ensureSemantics();
    await openWorld(tester, const Locale('ar'), SkillWorld.shapesColours);
    expect(find.bySemanticsLabel('رجوع'), findsOneWidget);
    await tester.tap(find.byKey(const Key('worldBackButton')));
    await settle(tester);
    expect(find.byKey(const Key('skillsWorldScreen')), findsOneWidget);
    expect(find.byKey(const Key('worldActivitiesScreen')), findsNothing);

    await tester.tap(find.byKey(const Key('world_shapesColours')));
    await settle(tester);
    expect(find.byKey(const Key('worldActivitiesScreen')), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav_skills')));
    await settle(tester);
    expect(find.byKey(const Key('skillsWorldScreen')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('an unknown world name goes back to C02', (tester) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    await pumpBinaaApp(
      tester,
      const Locale('ar'),
      startScreen: BinaaStartScreen.skillsWorld,
    );
    appRouter(tester).go('/child/demo/skills/nowhere');
    await settle(tester);
    expect(find.byKey(const Key('skillsWorldScreen')), findsOneWidget);
  });

  group('assigned activities of a world', () {
    Future<List<String>> ids(SkillWorld world, List<String> assigned) async {
      final container = ProviderContainer(
        overrides: [
          fileContentReader,
          assignedActivityIdsProvider.overrideWithValue(assigned),
        ],
      );
      addTearDown(container.dispose);
      final list = await container.read(worldActivitiesProvider(world).future);
      return [for (final a in list) a.config.activityId.value];
    }

    test('by the domain of each config, in assignment order', () async {
      const assigned = [
        'ACT-ODD_SHAPE-0001',
        'ACT-SORT_COLOR-0001',
        'ACT-MATCH_SHAPE-0001',
        'ACT-ODD_COLOR-0001',
      ];
      expect(await ids(SkillWorld.shapesColours, assigned), _shapeVisIds);
      expect(await ids(SkillWorld.thinking, assigned), ['ACT-SORT_COLOR-0001']);
      for (final w in SkillWorld.values) {
        if (w == SkillWorld.shapesColours || w == SkillWorld.thinking) {
          continue;
        }
        expect(await ids(w, assigned), isEmpty, reason: w.name);
      }
    });

    test('nothing assigned: empty', () async {
      expect(await ids(SkillWorld.shapesColours, const []), isEmpty);
    });

    test('an activity that cannot load is left out', () async {
      expect(
        await ids(SkillWorld.shapesColours, const [
          'ACT-MISSING-0001',
          'ACT-ODD_COLOR-0001',
        ]),
        ['ACT-ODD_COLOR-0001'],
      );
    });
  });

  group('cards', () {
    late ProviderContainer container;
    setUp(() => container = ProviderContainer(overrides: [fileContentReader]));
    tearDown(() => container.dispose());

    Future<LoadedActivity> load(String id) =>
        container.read(activityProvider(id).future);

    test('pictures hint at the game with the activity content', () async {
      final odd = activityPreviewItems(await load('ACT-ODD_SHAPE-0001'));
      expect(odd, hasLength(3));
      expect(odd[0], same(odd[2]));
      expect(odd[1].tags['shape'], isNot(odd[0].tags['shape']));
      expect(odd[1].tags['color'], odd[0].tags['color']);

      final colour = activityPreviewItems(await load('ACT-ODD_COLOR-0001'));
      expect(colour[1].tags['color'], isNot(colour[0].tags['color']));
      expect(colour[1].tags['shape'], colour[0].tags['shape']);

      final match = activityPreviewItems(await load('ACT-MATCH_SHAPE-0001'));
      expect(match, hasLength(2));
      expect(match[0], same(match[1]));

      final sort = activityPreviewItems(await load('ACT-SORT_COLOR-0001'));
      expect(sort.map((i) => i.tags['color']), ['blue', 'orange']);
    });

    test('title: own title per locale, else the engine name', () async {
      final ar = lookupAppLocalizations(const Locale('ar'));
      final en = lookupAppLocalizations(const Locale('en'));
      final odd = await load('ACT-ODD_SHAPE-0001');
      expect(activityCardTitle(odd, ContentLocale.ar, ar), 'الشكل المختلف');
      expect(
        activityCardTitle(odd, ContentLocale.en, en),
        'The different shape',
      );
      // Without a title in its strings: the engine name from ARB.
      final untitled = LoadedActivity(
        config: odd.config,
        content: odd.content,
        strings: {
          for (final MapEntry(:key, :value) in odd.strings.entries)
            key: ContentStrings(key, {
              for (final k in value.keys)
                if (k != 'title') k: value.text(k),
            }),
        },
        preset: odd.preset,
      );
      expect(activityCardTitle(untitled, ContentLocale.ar, ar), 'المختلف');
      expect(activityCardTitle(untitled, ContentLocale.en, en), 'Odd one out');
    });
  });

  group('fits on every device', () {
    for (final device in testDevices) {
      for (final code in ['ar', 'en']) {
        for (final world in [SkillWorld.shapesColours, SkillWorld.focus]) {
          testWidgets('${world.name} ${device.id} $code, text scale '
              '$binaaMaxTextScale', (tester) async {
            setDevice(tester, device, Orientation.landscape);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            tester.platformDispatcher.textScaleFactorTestValue =
                binaaMaxTextScale;
            await openWorld(
              tester,
              Locale(code),
              world,
              assigned: world == SkillWorld.focus ? onlyShapes : null,
            );
            expect(tester.takeException(), isNull);
            expect(worldLayoutProblems(tester), isEmpty);
            final screen =
                Offset.zero &
                tester.view.physicalSize / tester.view.devicePixelRatio;
            final keys = world == SkillWorld.focus
                ? ['worldBackButton', 'worldEmptyBack']
                : [
                    'worldBackButton',
                    for (final id in _visIds) 'playActivity_$id',
                  ];
            for (final k in keys) {
              // More cards than fit scroll sideways (_CardRow).
              await tester.ensureVisible(find.byKey(Key(k)));
              await tester.pump(const Duration(milliseconds: 300));
              final rect = tester.getRect(find.byKey(Key(k)));
              expect(
                screen.contains(rect.topLeft) &&
                    screen.contains(rect.bottomRight - const Offset(1, 1)),
                isTrue,
                reason: '$k $rect',
              );
              // Child touch targets (CLAUDE.md §9).
              expect(
                rect.height,
                greaterThanOrEqualTo(BinaaSizes.childTouchTarget - 0.01),
                reason: k,
              );
            }
          });
        }
      }
    }
  });

  for (final mode in [
    BinaaThemeMode.lowStimulation,
    BinaaThemeMode.highContrast,
  ]) {
    testWidgets('world list in ${mode.name} mode', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      await openWorld(
        tester,
        const Locale('ar'),
        SkillWorld.shapesColours,
        themeMode: mode,
      );
      expect(tester.takeException(), isNull);
      expect(worldLayoutProblems(tester), isEmpty);
      expect(find.text('العب'), findsNWidgets(_visIds.length));
    });
  }
}
