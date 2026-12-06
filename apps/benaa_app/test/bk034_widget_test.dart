// Widget tests of the welcome, child home and skills world screens
// (BK-032, reworked in BK-033 and BK-034: D46 full RTL, D35 tagline,
// D36 logo, real illustrations, D43 Western digits).
import 'package:benaa_app/src/app.dart';
import 'package:benaa_app/src/common/illustrations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';

/// Tablet landscape (child screens are landscape only, D8).
final TestDevice _tablet = testDevices.firstWhere(
  (d) => d.id == 'tablet_android',
);

Iterable<String> _allTexts(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '');

void main() {
  testWidgets('default locale is Arabic and the welcome screen is RTL', (
    tester,
  ) async {
    await tester.pumpWidget(const BenaaApp());
    await tester.pumpAndSettle();
    final context = tester.element(find.byKey(const Key('welcomeScreen')));
    expect(Localizations.localeOf(context), const Locale('ar'));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(find.text('ابدأ الآن'), findsOneWidget);
    expect(find.text('سجّل دخولك'), findsOneWidget);
  });

  testWidgets('language switch on the welcome screen changes to English', (
    tester,
  ) async {
    await tester.pumpWidget(const BenaaApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('languageEn')));
    await tester.pumpAndSettle();
    final context = tester.element(find.byKey(const Key('welcomeScreen')));
    expect(Directionality.of(context), TextDirection.ltr);
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('sign in is a placeholder', (tester) async {
    await tester.pumpWidget(const BenaaApp(initialLocale: Locale('en')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('signInButton')));
    await tester.tap(find.byKey(const Key('signInButton')));
    await tester.pump();
    expect(find.text('Sign-in will be available later.'), findsOneWidget);
  });

  testWidgets('Get started opens the child home', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await tester.pumpWidget(const BenaaApp());
    await tester.pumpAndSettle();
    // The test font (no real glyphs) is wider than the bundled font, so the text
    // column may scroll here.
    await tester.ensureVisible(find.byKey(const Key('getStartedButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('getStartedButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
    expect(find.byKey(const Key('childNavRail')), findsOneWidget);
  });

  for (final code in ['ar', 'en']) {
    testWidgets('D46: navigation rail on the start side in $code and '
        'progress fills from the start side', (tester) async {
      setDevice(tester, _tablet, Orientation.landscape);
      await pumpBenaaApp(
        tester,
        Locale(code),
        startScreen: BenaaStartScreen.childHome,
      );
      final screenWidth =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      final rail = tester.getRect(find.byKey(const Key('childNavRail')));
      if (code == 'ar') {
        // Arabic: rail on the RIGHT.
        expect(rail.right, greaterThan(screenWidth - 1));
        expect(rail.left, greaterThan(screenWidth * 3 / 4));
      } else {
        expect(rail.left, lessThan(1));
        expect(rail.right, lessThan(screenWidth / 4));
      }

      final chip = find.byKey(const Key('journeyStageChip'));
      final fillFinder = find.descendant(
        of: chip,
        matching: find.byKey(const Key('progressFill')),
      );
      final fill = tester.getRect(fillFinder);
      final track = tester.getRect(
        find.ancestor(of: fillFinder, matching: find.byType(Container)).first,
      );
      // Fill touches the start edge of the bar: right in RTL, left in LTR.
      expect(fill.width, greaterThan(0));
      expect(fill.width, lessThan(track.width));
      if (code == 'ar') {
        expect(fill.right, moreOrLessEquals(track.right));
      } else {
        expect(fill.left, moreOrLessEquals(track.left));
      }
    });

    testWidgets('D46: world tiles start from the start side in $code', (
      tester,
    ) async {
      setDevice(tester, _tablet, Orientation.landscape);
      await pumpBenaaApp(
        tester,
        Locale(code),
        startScreen: BenaaStartScreen.childHome,
      );
      final ar = code == 'ar';
      // `before(a, b)`: a comes first in reading order (right of b in
      // Arabic, left of b in English).
      void before(Rect a, Rect b) => ar
          ? expect(a.center.dx, greaterThan(b.center.dx))
          : expect(a.center.dx, lessThan(b.center.dx));
      Rect home(String name) =>
          tester.getRect(find.byKey(Key('homeWorld_$name')));
      before(home('thinking'), home('focus'));
      before(home('focus'), home('speech'));
      before(home('movement'), home('independence'));
      // The rail comes first (start side), then the tiles.
      final rail = tester.getRect(find.byKey(const Key('childNavRail')));
      before(rail, home('thinking'));

      await tester.tap(find.byKey(const Key('nav_skills')));
      await tester.pumpAndSettle();
      Rect rect(String name) => tester.getRect(find.byKey(Key('world_$name')));
      before(rect('thinking'), rect('focus'));
      before(rect('focus'), rect('shapesColours'));
      expect(rect('sounds').top, greaterThan(rect('thinking').top));
      // Mascot between the rail and the grid (right of the grid in
      // Arabic), its image flipped in Arabic so it points at the grid.
      final mascot = tester.getRect(find.byKey(const Key('skillsMascot')));
      before(mascot, rect('thinking'));
      final boy = tester.widget<BenaaIllustration>(
        find.byKey(const Key('skillsMascot')),
      );
      expect(boy.flipX, ar);
    });
  }

  testWidgets('D35: welcome tagline is the center slogan', (tester) async {
    await tester.pumpWidget(const BenaaApp());
    await tester.pumpAndSettle();
    expect(find.text('احنا بنبني مع بعض'), findsOneWidget);
    await tester.tap(find.byKey(const Key('languageEn')));
    await tester.pumpAndSettle();
    expect(find.text('We build together'), findsOneWidget);
  });

  testWidgets('rail navigates home <-> skills world', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpBenaaApp(
      tester,
      const Locale('en'),
      startScreen: BenaaStartScreen.childHome,
    );
    expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav_skills')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('skillsWorldScreen')), findsOneWidget);
    expect(find.byKey(const Key('childHomeScreen')), findsNothing);
    expect(find.text('Choose the area you want to grow in'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav_home')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
  });

  testWidgets('placeholder destinations show "coming soon"', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpBenaaApp(
      tester,
      const Locale('en'),
      startScreen: BenaaStartScreen.childHome,
    );
    await tester.tap(find.byKey(const Key('nav_rewards')));
    await tester.pump();
    expect(find.text('Coming soon'), findsOneWidget);
  });

  testWidgets('settings open the adult-gate placeholder with the language '
      'switch', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpBenaaApp(
      tester,
      const Locale('en'),
      startScreen: BenaaStartScreen.childHome,
    );
    await tester.tap(find.byKey(const Key('nav_settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('adultGateDialog')), findsOneWidget);
    expect(find.text('For grown-ups'), findsOneWidget);

    await tester.tap(find.byKey(const Key('languageAr')));
    await tester.pumpAndSettle();
    expect(find.text('للكبار فقط'), findsWidgets);
  });

  for (final code in ['ar', 'en']) {
    for (final start in [
      BenaaStartScreen.childHome,
      BenaaStartScreen.skillsWorld,
    ]) {
      testWidgets('no streak, time or level wording on ${start.name} ($code)', (
        tester,
      ) async {
        setDevice(tester, _tablet, Orientation.landscape);
        await pumpBenaaApp(tester, Locale(code), startScreen: start);
        final forbidden = RegExp(
          r'streak|consecutive|in a row|level|minute|متتالي|متتالية|المستوى|دقيقة|دقائق',
          caseSensitive: false,
        );
        for (final text in _allTexts(tester)) {
          expect(forbidden.hasMatch(text), isFalse, reason: text);
        }
        // The journey stage replaces the level (D23).
        expect(find.byKey(const Key('journeyStageText')), findsOneWidget);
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
    await pumpBenaaApp(tester, const Locale('en'));
    expect(find.byType(IllustrationPlaceholder), findsNothing);
    expect(assetNames(tester), {
      'assets/brand/logo_transparent.png',
      'assets/illustrations/scenes/welcome_hero.png',
    });

    await pumpBenaaApp(
      tester,
      const Locale('en'),
      startScreen: BenaaStartScreen.childHome,
    );
    expect(find.byType(IllustrationPlaceholder), findsNothing);
    final home = assetNames(tester);
    expect(home, contains('assets/brand/logo_transparent.png'));
    expect(home, isNot(contains('assets/brand/logo.jpg')));
    expect(home, contains('assets/illustrations/characters/boy_cheer.png'));
    expect(home, contains('assets/illustrations/characters/boy_avatar.png'));
    expect(home, contains('assets/illustrations/decor/deco_hills.png'));
    expect(home, contains('assets/illustrations/decor/deco_plants_corner.png'));

    await tester.tap(find.byKey(const Key('nav_skills')));
    await tester.pumpAndSettle();
    expect(find.byType(IllustrationPlaceholder), findsNothing);
    final skills = assetNames(tester);
    expect(skills, contains('assets/illustrations/characters/boy_point.png'));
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

  testWidgets('settings button in the skills world header opens the adult '
      'gate', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpBenaaApp(
      tester,
      const Locale('en'),
      startScreen: BenaaStartScreen.skillsWorld,
    );
    await tester.tap(find.byKey(const Key('skillsSettingsButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('adultGateDialog')), findsOneWidget);
  });

  for (final start in BenaaStartScreen.values) {
    testWidgets('touch targets meet 48 dp on ${start.name}', (tester) async {
      setDevice(tester, _tablet, Orientation.landscape);
      await pumpBenaaApp(tester, const Locale('ar'), startScreen: start);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    });
  }

  testWidgets('child world tiles are at least 64 dp', (tester) async {
    final phone = testDevices.first;
    setDevice(tester, phone, Orientation.landscape);
    await pumpBenaaApp(
      tester,
      const Locale('ar'),
      startScreen: BenaaStartScreen.skillsWorld,
    );
    final tile = tester.getSize(find.byKey(const Key('world_thinking')));
    expect(tile.shortestSide, greaterThanOrEqualTo(64));
  });

  testWidgets('child screens do not overflow with large text on a small '
      'phone', (tester) async {
    setDevice(tester, testDevices.first, Orientation.landscape);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final start in BenaaStartScreen.values) {
      await pumpBenaaApp(tester, const Locale('ar'), startScreen: start);
      expect(tester.takeException(), isNull, reason: start.name);
    }
  });
}
