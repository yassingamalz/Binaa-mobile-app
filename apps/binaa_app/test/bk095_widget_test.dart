// Widget tests of the welcome, child home and skills world screens
// (BK-032, reworked in BK-033, BK-034 and BK-095: D46 full RTL, D35
// tagline, D36 logo, real illustrations, D43 Western digits; BK-095
// spacing, centring, overlap and clipping checks, language switch).
// BK-099: C01 and C02 rebuilt on the new references (rail D68 B, moving
// waves); the child checks here follow the new layout, the BK-099 sizes
// and goldens are in bk099_widget_test.dart and bk099_golden_test.dart.
// BK-103: the welcome screen was rebuilt in portrait; its layout,
// language pill and orientation checks moved to bk103_widget_test.dart.
// The welcome keeps its waves moving, so tests on it use `settle`
// instead of `pumpAndSettle`.
import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/common/illustrations.dart';
import 'package:binaa_app/src/common/scene_waves.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

/// Tablet landscape (child screens are landscape only, D8).
final TestDevice _tablet = testDevices.firstWhere(
  (d) => d.id == 'tablet_android',
);

final TestDevice _ipad11 = testDevices.firstWhere((d) => d.id == 'ipad11');

Iterable<String> _allTexts(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '');

void main() {
  testWidgets('default locale is Arabic and the welcome screen is RTL', (
    tester,
  ) async {
    await tester.pumpWidget(
      const BinaaApp(startScreen: BinaaStartScreen.welcome),
    );
    await settle(tester);
    final context = tester.element(find.byKey(const Key('welcomeScreen')));
    expect(Localizations.localeOf(context), const Locale('ar'));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(find.text('ابدأ الآن'), findsOneWidget);
    expect(find.text('سجّل دخولك'), findsOneWidget);
  });

  testWidgets('language switch on the welcome screen changes to English', (
    tester,
  ) async {
    await tester.pumpWidget(
      const BinaaApp(startScreen: BinaaStartScreen.welcome),
    );
    await settle(tester);
    await tester.tap(find.byKey(const Key('languageEn')));
    await settle(tester);
    final context = tester.element(find.byKey(const Key('welcomeScreen')));
    expect(Directionality.of(context), TextDirection.ltr);
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('sign in is a placeholder', (tester) async {
    await tester.pumpWidget(
      const BinaaApp(
        startScreen: BinaaStartScreen.welcome,
        initialLocale: Locale('en'),
      ),
    );
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('signInButton')));
    await tester.tap(find.byKey(const Key('signInButton')));
    await tester.pump();
    expect(find.text('Sign-in will be available later.'), findsOneWidget);
  });

  testWidgets('Get started → picker → Skill Building opens the child home', (
    tester,
  ) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await tester.pumpWidget(
      const BinaaApp(startScreen: BinaaStartScreen.welcome),
    );
    await settle(tester);
    // Through the picker A04 (BK-103).
    await startSkillBuilding(tester);
    await settle(tester);
    expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
    expect(find.byKey(const Key('childNavRail')), findsOneWidget);
  });

  for (final code in ['ar', 'en']) {
    testWidgets('D46: navigation rail on the start side in $code; the '
        'training picture is flipped in English', (tester) async {
      setDevice(tester, _tablet, Orientation.landscape);
      await pumpBinaaApp(
        tester,
        Locale(code),
        startScreen: BinaaStartScreen.childHome,
      );
      final screenWidth =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      final rail = tester.getRect(find.byKey(const Key('childNavRail')));
      // D68 B: a panel against the start edge.
      if (code == 'ar') {
        // Arabic: rail on the RIGHT.
        expect(rail.right, screenWidth);
        expect(rail.left, greaterThan(screenWidth * 3 / 4));
      } else {
        expect(rail.left, 0);
        expect(rail.right, lessThan(screenWidth / 4));
      }
      // The picture is drawn for Arabic (boy on the end side); English
      // flips it, so the text is always on the start side of the card.
      final picture = tester.widget<BinaaIllustration>(
        find.byKey(const Key('trainingPicture')),
      );
      expect(picture.flipX, code == 'en');
      final avatar = tester.getRect(find.byKey(const Key('childAvatar')));
      final hello = tester.getRect(find.byKey(const Key('childHomeHello')));
      final button = tester.getRect(
        find.byKey(const Key('startTrainingButton')),
      );
      final card = tester.getRect(find.byKey(const Key('todayTrainingCard')));
      if (code == 'ar') {
        expect(avatar.center.dx, greaterThan(hello.center.dx));
        expect(button.center.dx, greaterThan(card.center.dx));
      } else {
        expect(avatar.center.dx, lessThan(hello.center.dx));
        expect(button.center.dx, lessThan(card.center.dx));
      }
    });

    testWidgets('D46: world tiles start from the start side in $code', (
      tester,
    ) async {
      setDevice(tester, _tablet, Orientation.landscape);
      await pumpBinaaApp(
        tester,
        Locale(code),
        startScreen: BinaaStartScreen.skillsWorld,
      );
      final ar = code == 'ar';
      // `before(a, b)`: a comes first in reading order (right of b in
      // Arabic, left of b in English).
      void before(Rect a, Rect b) => ar
          ? expect(a.center.dx, greaterThan(b.center.dx))
          : expect(a.center.dx, lessThan(b.center.dx));
      Rect rect(String name) => tester.getRect(find.byKey(Key('world_$name')));
      // Every world has games now (BK-127): five, then four.
      before(rect('thinking'), rect('focus'));
      before(rect('focus'), rect('shapesColours'));
      expect(rect('shapesColours').top, rect('thinking').top);
      expect(rect('movement').top, greaterThan(rect('thinking').bottom));
      before(rect('movement'), rect('independence'));
      // The rail comes first (start side), then the tiles.
      final rail = tester.getRect(find.byKey(const Key('childNavRail')));
      before(rail, rect('thinking'));
    });
  }

  testWidgets('D35: welcome tagline is the center slogan', (tester) async {
    await tester.pumpWidget(
      const BinaaApp(startScreen: BinaaStartScreen.welcome),
    );
    await settle(tester);
    expect(find.text('احنا بنبني مع بعض'), findsOneWidget);
    await tester.tap(find.byKey(const Key('languageEn')));
    await settle(tester);
    expect(find.text('We build together'), findsOneWidget);
  });

  testWidgets('rail navigates home <-> skills world', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpBinaaApp(
      tester,
      const Locale('en'),
      startScreen: BinaaStartScreen.childHome,
    );
    expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav_skills')));
    await settle(tester);
    expect(find.byKey(const Key('skillsWorldScreen')), findsOneWidget);
    expect(find.byKey(const Key('childHomeScreen')), findsNothing);
    expect(find.text('Discover the skills and practise them'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav_home')));
    await settle(tester);
    expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
  });

  testWidgets('rewards opens its own page C08 (BK-067)', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpBinaaApp(
      tester,
      const Locale('en'),
      startScreen: BinaaStartScreen.childHome,
    );
    await tester.tap(find.byKey(const Key('nav_rewards')));
    await settle(tester);
    expect(find.byKey(const Key('rewardsScreen')), findsOneWidget);
    expect(find.text('Rewards'), findsWidgets);
  });

  testWidgets('settings open the adult-gate placeholder with the language '
      'switch', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpBinaaApp(
      tester,
      const Locale('en'),
      startScreen: BinaaStartScreen.childHome,
    );
    await tester.tap(find.byKey(const Key('nav_settings')));
    await settle(tester);
    expect(find.byKey(const Key('adultGateDialog')), findsOneWidget);
    expect(find.text('For grown-ups'), findsOneWidget);

    await tester.tap(find.byKey(const Key('languageAr')));
    await settle(tester);
    expect(find.text('للكبار فقط'), findsWidgets);
  });

  for (final code in ['ar', 'en']) {
    for (final start in [
      BinaaStartScreen.childHome,
      BinaaStartScreen.skillsWorld,
    ]) {
      testWidgets('no streak, time or level wording on ${start.name} ($code)', (
        tester,
      ) async {
        setDevice(tester, _tablet, Orientation.landscape);
        await pumpBinaaApp(tester, Locale(code), startScreen: start);
        final forbidden = RegExp(
          r'streak|consecutive|in a row|level|minute|متتالي|متتالية|المستوى|دقيقة|دقائق',
          caseSensitive: false,
        );
        for (final text in _allTexts(tester)) {
          expect(forbidden.hasMatch(text), isFalse, reason: text);
        }
      });
    }
  }

  Set<String> assetNames(WidgetTester tester) => tester
      .widgetList<Image>(find.byType(Image))
      .map((i) => i.image)
      .whereType<AssetImage>()
      .map((a) => a.assetName)
      .toSet();

  testWidgets('real assets are used: transparent logo, illustrations, no '
      'placeholders', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpBinaaApp(tester, const Locale('en'));
    expect(find.byType(IllustrationPlaceholder), findsNothing);
    expect(assetNames(tester), {
      'assets/brand/logo_transparent.png',
      'assets/illustrations/scenes/welcome_portrait_scene.png',
    });

    await pumpBinaaApp(
      tester,
      const Locale('en'),
      startScreen: BinaaStartScreen.childHome,
    );
    expect(find.byType(IllustrationPlaceholder), findsNothing);
    final home = assetNames(tester);
    expect(home, contains('assets/brand/logo_transparent.png'));
    expect(home, isNot(contains('assets/brand/logo.jpg')));
    expect(home, contains('assets/illustrations/characters/boy_avatar.png'));
    expect(
      home,
      contains('assets/illustrations/scenes/child_home_training.jpg'),
    );

    await tester.tap(find.byKey(const Key('nav_skills')));
    await settle(tester);
    expect(find.byType(IllustrationPlaceholder), findsNothing);
    for (final (name, file) in [
      ('thinking', 'world_thinking'),
      ('focus', 'world_focus'),
      ('shapesColours', 'world_shapes_colors'),
      ('sounds', 'world_sounds'),
      ('speech', 'world_speech'),
      ('movement', 'world_motor'),
      ('feelings', 'world_emotions'),
      ('learning', 'world_learning'),
      ('independence', 'world_independence'),
    ]) {
      expect(find.byKey(Key('world_$name')), findsOneWidget);
      final image = tester.widget<Image>(
        find.descendant(
          of: find.byKey(Key('worldIcon_$name')),
          matching: find.byType(Image),
        ),
      );
      expect(
        (image.image as AssetImage).assetName,
        'assets/illustrations/worlds/$file.png',
      );
    }
  });

  for (final start in BinaaStartScreen.values) {
    testWidgets('touch targets meet 48 dp on ${start.name}', (tester) async {
      setDevice(tester, _tablet, Orientation.landscape);
      await pumpBinaaApp(tester, const Locale('ar'), startScreen: start);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    });
  }

  testWidgets('child world tiles are at least 64 dp', (tester) async {
    final phone = testDevices.first;
    setDevice(tester, phone, Orientation.landscape);
    await pumpBinaaApp(
      tester,
      const Locale('ar'),
      startScreen: BinaaStartScreen.skillsWorld,
    );
    final tile = tester.getSize(find.byKey(const Key('world_thinking')));
    expect(tile.shortestSide, greaterThanOrEqualTo(64));
  });

  testWidgets('child screens do not overflow with large text on a small '
      'phone', (tester) async {
    setDevice(tester, testDevices.first, Orientation.landscape);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final start in BinaaStartScreen.values) {
      await pumpBinaaApp(tester, const Locale('ar'), startScreen: start);
      expect(tester.takeException(), isNull, reason: start.name);
    }
  });

  group('BK-095 layout checks (real fonts)', () {
    setUpAll(loadTestFonts);

    Future<void> check(
      WidgetTester tester, {
      required BinaaStartScreen start,
      required TestDevice device,
      required Orientation orientation,
      required String code,
      BinaaThemeMode mode = BinaaThemeMode.standard,
    }) async {
      setDevice(tester, device, orientation);
      await pumpBinaaApp(
        tester,
        Locale(code),
        startScreen: start,
        themeMode: mode,
      );
      // No RenderFlex overflow or other layout error.
      expect(tester.takeException(), isNull);
      expect(layoutProblems(tester), isEmpty);
    }

    // Child screens (landscape, D8). The splash and welcome screens have
    // their own checks (bk102, bk103).
    const childScreens = [
      BinaaStartScreen.childHome,
      BinaaStartScreen.skillsWorld,
    ];
    for (final start in childScreens) {
      for (final code in ['ar', 'en']) {
        for (final device in testDevices) {
          for (final orientation in const [Orientation.landscape]) {
            testWidgets(
              'no overlap or clipping: ${start.name} $code ${device.id} '
              '${orientation.name}',
              (tester) => check(
                tester,
                start: start,
                device: device,
                orientation: orientation,
                code: code,
              ),
            );
          }
        }
      }
    }

    for (final mode in [
      BinaaThemeMode.lowStimulation,
      BinaaThemeMode.highContrast,
    ]) {
      for (final start in childScreens) {
        for (final device in [testDevices.first, _ipad11]) {
          testWidgets(
            'no overlap or clipping in ${mode.name}: ${start.name} '
            '${device.id}',
            (tester) => check(
              tester,
              start: start,
              device: device,
              orientation: Orientation.landscape,
              code: 'ar',
              mode: mode,
            ),
          );
        }
      }
    }

    testWidgets('the overlap check finds a text on a solid wave', (
      tester,
    ) async {
      // Self-test of the checker: a text moved onto the purple corner wave
      // of the skills world must be reported.
      setDevice(tester, _ipad11, Orientation.landscape);
      await pumpBinaaApp(
        tester,
        const Locale('ar'),
        startScreen: BinaaStartScreen.childHome,
      );
      expect(layoutProblems(tester), isEmpty);
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              SceneWaves(layout: SceneWaveLayout.skillsWorld),
              Positioned(left: 4, top: 4, child: Text('on the wave')),
            ],
          ),
        ),
      );
      final problems = layoutProblems(tester);
      expect(problems, isNotEmpty);
      expect(problems.first, contains('on the wave'));
    });

    testWidgets('all six rail items are visible on a small phone', (
      tester,
    ) async {
      setDevice(tester, testDevices.first, Orientation.landscape);
      await pumpBinaaApp(
        tester,
        const Locale('ar'),
        startScreen: BinaaStartScreen.childHome,
      );
      for (final d in [
        'home',
        'skills',
        'progress',
        'achievements',
        'rewards',
        'settings',
      ]) {
        final item = tester.getRect(find.byKey(Key('nav_$d')));
        expect(item.height, greaterThanOrEqualTo(48));
        expect(item.bottom, lessThanOrEqualTo(360));
        expect(item.top, greaterThanOrEqualTo(24));
      }
    });

    testWidgets('skills world title is centred over the tiles on tablets', (
      tester,
    ) async {
      for (final device in testDevices.skip(2)) {
        setDevice(tester, device, Orientation.landscape);
        await pumpBinaaApp(
          tester,
          const Locale('en'),
          startScreen: BinaaStartScreen.skillsWorld,
        );
        final title = tester.getRect(find.text('Skills world'));
        final first = tester.getRect(find.byKey(const Key('world_thinking')));
        // Every world has games now (BK-127): speech ends the first row.
        final last = tester.getRect(find.byKey(const Key('world_speech')));
        final gridCentre = (first.left + last.right) / 2;
        expect(
          title.center.dx,
          moreOrLessEquals(gridCentre, epsilon: 2),
          reason: device.id,
        );
      }
    });
  });
}
