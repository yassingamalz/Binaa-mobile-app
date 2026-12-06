// Widget tests of the welcome, child home and skills world screens
// (BK-032, reworked in BK-033: D34 reference order, D35 tagline, D36 logo,
// real illustrations).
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
    await tester.tap(find.byKey(const Key('getStartedButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
    expect(find.byKey(const Key('childNavRail')), findsOneWidget);
  });

  for (final code in ['ar', 'en']) {
    testWidgets('D34: navigation rail is on the left in $code and progress '
        'fills from the start side', (tester) async {
      setDevice(tester, _tablet, Orientation.landscape);
      await pumpBenaaApp(
        tester,
        Locale(code),
        startScreen: BenaaStartScreen.childHome,
      );
      final screenWidth =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      final rail = tester.getRect(find.byKey(const Key('childNavRail')));
      expect(rail.left, lessThan(1));
      expect(rail.right, lessThan(screenWidth / 4));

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

    testWidgets('D34: world tiles start from the left in $code', (
      tester,
    ) async {
      setDevice(tester, _tablet, Orientation.landscape);
      await pumpBenaaApp(
        tester,
        Locale(code),
        startScreen: BenaaStartScreen.childHome,
      );
      double left(String name) =>
          tester.getRect(find.byKey(Key('homeWorld_$name'))).left;
      expect(left('thinking'), lessThan(left('focus')));
      expect(left('focus'), lessThan(left('speech')));
      expect(left('movement'), lessThan(left('independence')));

      await tester.tap(find.byKey(const Key('nav_skills')));
      await tester.pumpAndSettle();
      Rect rect(String name) => tester.getRect(find.byKey(Key('world_$name')));
      expect(rect('thinking').left, lessThan(rect('focus').left));
      expect(rect('focus').left, lessThan(rect('shapesColours').left));
      expect(rect('sounds').top, greaterThan(rect('thinking').top));
      // Mascot on the left of the grid.
      expect(
        tester.getRect(find.byKey(const Key('skillsMascot'))).center.dx,
        lessThan(rect('thinking').left),
      );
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
