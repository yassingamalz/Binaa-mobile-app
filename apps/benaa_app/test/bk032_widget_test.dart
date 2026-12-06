import 'package:benaa_app/src/app.dart';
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

  for (final (code, onRight) in [('ar', true), ('en', false)]) {
    testWidgets('navigation rail is on the ${onRight ? 'right' : 'left'} '
        'in $code and progress fills from the start side', (tester) async {
      setDevice(tester, _tablet, Orientation.landscape);
      await pumpBenaaApp(
        tester,
        Locale(code),
        startScreen: BenaaStartScreen.childHome,
      );
      final screenWidth =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      final rail = tester.getRect(find.byKey(const Key('childNavRail')));
      if (onRight) {
        expect(rail.right, greaterThan(screenWidth - 40));
        expect(rail.left, greaterThan(screenWidth / 2));
      } else {
        expect(rail.left, lessThan(40));
        expect(rail.right, lessThan(screenWidth / 2));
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
      if (onRight) {
        expect(fill.right, moreOrLessEquals(track.right));
      } else {
        expect(fill.left, moreOrLessEquals(track.left));
      }
    });
  }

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

  testWidgets('skills world shows the 9 worlds and labelled placeholders', (
    tester,
  ) async {
    setDevice(tester, _tablet, Orientation.landscape);
    await pumpBenaaApp(
      tester,
      const Locale('en'),
      startScreen: BenaaStartScreen.skillsWorld,
    );
    for (final name in [
      'thinking',
      'focus',
      'shapesColours',
      'sounds',
      'speech',
      'movement',
      'feelings',
      'learning',
      'independence',
    ]) {
      expect(find.byKey(Key('world_$name')), findsOneWidget);
    }
    expect(find.text('AR-004\nboy_point.png'), findsOneWidget);
    expect(find.text('AR-005\nworld_thinking.png'), findsOneWidget);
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
