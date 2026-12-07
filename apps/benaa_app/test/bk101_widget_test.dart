// Widget tests of BK-101: the restyled child rail (floating panel on the
// start side, D46) and the one generic coming-soon page (C-COMING) opened
// by the rail and by the placeholders inside the child screens.
import 'dart:ui' show Tristate;

import 'package:benaa_app/src/app.dart';
import 'package:benaa_app/src/common/illustrations.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

final TestDevice _tablet = testDevices.firstWhere(
  (d) => d.id == 'tablet_android',
);
final TestDevice _ipad11 = testDevices.firstWhere((d) => d.id == 'ipad11');

const List<String> _destinations = [
  'home',
  'skills',
  'progress',
  'achievements',
  'rewards',
  'settings',
];

/// Whether the rail item [name] is shown as selected.
bool _selected(WidgetTester tester, String name) {
  final semantics = tester.getSemantics(find.byKey(Key('nav_$name')));
  return semantics.flagsCollection.isSelected == Tristate.isTrue;
}

String _location(WidgetTester tester) {
  final context = tester.element(find.byKey(const Key('childNavRail')));
  return GoRouter.of(context).state.uri.toString();
}

void main() {
  for (final from in ['progress', 'achievements', 'rewards']) {
    testWidgets('rail: $from opens the coming-soon page with $from '
        'highlighted', (tester) async {
      setDevice(tester, _tablet, Orientation.landscape);
      final handle = tester.ensureSemantics();
      await pumpBenaaApp(
        tester,
        const Locale('en'),
        startScreen: BenaaStartScreen.childHome,
      );
      await tester.tap(find.byKey(Key('nav_$from')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('comingSoonScreen')), findsOneWidget);
      expect(find.byKey(const Key('childHomeScreen')), findsNothing);
      // The rail stays visible; only the tapped item is selected.
      expect(find.byKey(const Key('childNavRail')), findsOneWidget);
      for (final d in _destinations) {
        expect(_selected(tester, d), d == from, reason: d);
      }
      expect(_location(tester), contains('coming-soon'));
      expect(_location(tester), contains('from=$from'));
      // No snackbar any more.
      expect(find.byType(SnackBar), findsNothing);
      handle.dispose();
    });
  }

  testWidgets('switching between placeholder destinations moves the '
      'highlight', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    final handle = tester.ensureSemantics();
    await pumpComingSoon(tester, const Locale('ar'));
    expect(_selected(tester, 'progress'), isTrue);
    await tester.tap(find.byKey(const Key('nav_rewards')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('comingSoonScreen')), findsOneWidget);
    expect(_selected(tester, 'rewards'), isTrue);
    expect(_selected(tester, 'progress'), isFalse);
    handle.dispose();
  });

  testWidgets('the page shows the reference elements, no percentage (D23)', (
    tester,
  ) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpComingSoon(tester, const Locale('en'));
    expect(find.text('Coming soon'), findsOneWidget);
    expect(find.text('New update coming soon'), findsOneWidget);
    expect(
      find.text('We are working on new activities and features for you.'),
      findsOneWidget,
    );
    expect(find.text('Look forward to fun updates soon'), findsOneWidget);
    expect(find.text('Back to home'), findsOneWidget);
    expect(find.text('Explore current activities'), findsOneWidget);
    expect(find.text('Stage 2 of my journey'), findsOneWidget);
    expect(find.byKey(const Key('comingSoonHeader')), findsOneWidget);
    for (final text in tester.widgetList<Text>(find.byType(Text))) {
      final data = text.data ?? text.textSpan?.toPlainText() ?? '';
      expect(data.contains('%'), isFalse, reason: data);
    }
    // The delivered scene and laurels; the scene is never mirrored (its
    // sign carries Arabic text).
    expect(find.byType(IllustrationPlaceholder), findsNothing);
    final assets = tester
        .widgetList<Image>(find.byType(Image))
        .map((i) => i.image)
        .whereType<AssetImage>()
        .map((a) => a.assetName)
        .toSet();
    expect(
      assets,
      contains('assets/illustrations/scenes/coming_soon_scene.png'),
    );
    expect(assets, contains('assets/illustrations/decor/laurel_left.png'));
    expect(assets, contains('assets/illustrations/decor/laurel_right.png'));
    final scene = tester.widget<BenaaIllustration>(
      find.byKey(const Key('deco_comingSoonScene')),
    );
    expect(scene.isFlipped(TextDirection.ltr), isFalse);
    expect(scene.isFlipped(TextDirection.rtl), isFalse);
  });

  for (final code in ['ar', 'en']) {
    testWidgets('D46: text on the start side, scene on the end side ($code)', (
      tester,
    ) async {
      setDevice(tester, _tablet, Orientation.landscape);
      await pumpComingSoon(tester, Locale(code));
      final title = tester.getRect(find.byKey(const Key('comingSoonTitle')));
      final scene = tester.getRect(find.byKey(const Key('comingSoonPicture')));
      final home = tester.getRect(
        find.byKey(const Key('comingSoonBackHomeButton')),
      );
      final explore = tester.getRect(
        find.byKey(const Key('comingSoonExploreButton')),
      );
      final rail = tester.getRect(find.byKey(const Key('childNavRail')));
      if (code == 'ar') {
        expect(title.center.dx, greaterThan(scene.center.dx));
        expect(home.center.dx, greaterThan(explore.center.dx));
        expect(rail.center.dx, greaterThan(title.center.dx));
        // Laurels: left image on the left, right image on the right.
      } else {
        expect(title.center.dx, lessThan(scene.center.dx));
        expect(home.center.dx, lessThan(explore.center.dx));
        expect(rail.center.dx, lessThan(title.center.dx));
      }
      final left = tester.getRect(
        find.byKey(const Key('deco_comingSoonLaurelLeft')),
      );
      final right = tester.getRect(
        find.byKey(const Key('deco_comingSoonLaurelRight')),
      );
      expect(left.right, lessThanOrEqualTo(title.left + 1));
      expect(right.left, greaterThanOrEqualTo(title.right - 1));
    });
  }

  testWidgets('back to home opens the child home', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    final handle = tester.ensureSemantics();
    await pumpComingSoon(tester, const Locale('en'));
    await tester.tap(find.byKey(const Key('comingSoonBackHomeButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
    expect(find.byKey(const Key('comingSoonScreen')), findsNothing);
    expect(_selected(tester, 'home'), isTrue);
    handle.dispose();
  });

  testWidgets('explore opens the skills world', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    final handle = tester.ensureSemantics();
    await pumpComingSoon(tester, const Locale('en'));
    await tester.tap(find.byKey(const Key('comingSoonExploreButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('skillsWorldScreen')), findsOneWidget);
    expect(_selected(tester, 'skills'), isTrue);
    handle.dispose();
  });

  testWidgets('settings still open the adult gate from the coming-soon page '
      '(D11)', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpComingSoon(tester, const Locale('en'));
    await tester.tap(find.byKey(const Key('nav_settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('adultGateDialog')), findsOneWidget);
    expect(find.byKey(const Key('comingSoonScreen')), findsOneWidget);
  });

  testWidgets('home placeholders open the coming-soon page with home '
      'highlighted', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    final handle = tester.ensureSemantics();
    await pumpBenaaApp(
      tester,
      const Locale('en'),
      startScreen: BenaaStartScreen.childHome,
    );
    for (final key in ['homeWorld_thinking', 'startTrainingButton']) {
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('comingSoonScreen')), findsOneWidget);
      expect(_selected(tester, 'home'), isTrue, reason: key);
      expect(find.byType(SnackBar), findsNothing);
      // Home in the rail goes back to the child home.
      await tester.tap(find.byKey(const Key('nav_home')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
    }
    handle.dispose();
  });

  testWidgets('skills world tiles open the coming-soon page with skills '
      'highlighted', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    final handle = tester.ensureSemantics();
    await pumpBenaaApp(
      tester,
      const Locale('en'),
      startScreen: BenaaStartScreen.skillsWorld,
    );
    await tester.tap(find.byKey(const Key('world_focus')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('comingSoonScreen')), findsOneWidget);
    expect(_selected(tester, 'skills'), isTrue);
    // Skills in the rail goes back to the skills world.
    await tester.tap(find.byKey(const Key('nav_skills')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('skillsWorldScreen')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('system back on the coming-soon page opens the adult gate', (
    tester,
  ) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpComingSoon(tester, const Locale('en'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('adultGateDialog')), findsOneWidget);
  });

  testWidgets('touch targets meet 48 dp on the coming-soon page', (
    tester,
  ) async {
    setDevice(tester, testDevices.first, Orientation.landscape);
    await pumpComingSoon(tester, const Locale('ar'));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    for (final key in ['comingSoonBackHomeButton', 'comingSoonExploreButton']) {
      expect(
        tester.getSize(find.byKey(Key(key))).height,
        greaterThanOrEqualTo(48),
      );
    }
  });

  testWidgets('no overflow with large text (1.5) on a small phone', (
    tester,
  ) async {
    setDevice(tester, testDevices.first, Orientation.landscape);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final code in ['ar', 'en']) {
      await pumpComingSoon(tester, Locale(code));
      expect(tester.takeException(), isNull, reason: code);
    }
  });

  group('BK-101 layout checks (real fonts)', () {
    setUpAll(loadTestFonts);

    Future<void> check(
      WidgetTester tester, {
      required TestDevice device,
      required String code,
      BenaaThemeMode mode = BenaaThemeMode.standard,
      double textScale = 1,
    }) async {
      setDevice(tester, device, Orientation.landscape);
      if (textScale != 1) {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      }
      await pumpComingSoon(tester, Locale(code), themeMode: mode);
      expect(tester.takeException(), isNull);
      expect(layoutProblems(tester), isEmpty);
    }

    for (final code in ['ar', 'en']) {
      for (final device in testDevices) {
        testWidgets(
          'no overlap or clipping: coming soon $code ${device.id}',
          (tester) => check(tester, device: device, code: code),
        );
      }
      testWidgets(
        'no overlap or clipping with text scale 1.5: coming soon $code '
        'phone_small',
        (tester) => check(
          tester,
          device: testDevices.first,
          code: code,
          textScale: 1.5,
        ),
      );
    }

    for (final mode in [
      BenaaThemeMode.lowStimulation,
      BenaaThemeMode.highContrast,
    ]) {
      for (final device in [testDevices.first, _ipad11]) {
        testWidgets(
          'no overlap or clipping in ${mode.name}: coming soon ${device.id}',
          (tester) => check(tester, device: device, code: 'ar', mode: mode),
        );
      }
    }

    for (final device in testDevices) {
      for (final code in ['ar', 'en']) {
        testWidgets('rail: floating panel on the start side, six 48 dp items '
            'visible ($code ${device.id})', (tester) async {
          setDevice(tester, device, Orientation.landscape);
          await pumpComingSoon(tester, Locale(code));
          final size = device.sizeFor(Orientation.landscape);
          final insets = device.insetsFor(Orientation.landscape);
          final rail = tester.getRect(find.byKey(const Key('childNavRail')));
          // A margin to the screen edges (floating panel, BK-101).
          expect(rail.top, greaterThan(insets.top));
          expect(rail.bottom, lessThan(size.height - insets.bottom));
          if (code == 'ar') {
            expect(rail.right, lessThan(size.width - insets.right));
            expect(rail.left, greaterThan(size.width * 0.75));
          } else {
            expect(rail.left, greaterThan(insets.left));
            expect(rail.right, lessThan(size.width * 0.25));
          }
          for (final d in _destinations) {
            final item = tester.getRect(find.byKey(Key('nav_$d')));
            expect(item.height, greaterThanOrEqualTo(48), reason: d);
            expect(item.top, greaterThanOrEqualTo(rail.top), reason: d);
            expect(item.bottom, lessThanOrEqualTo(rail.bottom), reason: d);
          }
        });
      }
    }
  });
}
