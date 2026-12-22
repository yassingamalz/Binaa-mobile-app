// Widget tests of the picker A04 in portrait (BK-103 part 2; D53, D54,
// D56, D57): navigation (welcome → A04 → C01 with the rotation to
// landscape on phones, parent / specialist → portrait coming-soon page →
// back to A04, back → welcome), layout checks on the 5 devices and in
// tablet landscape (no overlaps of texts with the waves or the characters
// of the pictures, nothing cut except at the scroll edge, the first card
// fully visible, 48 dp targets, text scale 1.5), RTL / LTR mirroring
// (D46), semantics and the comfort modes. Review 2026-12-07: the cards
// are a swipeable carousel (the dots follow it, a tap on a dot shows its
// card), the painted background is back, bigger logo and bolder title,
// no empty band over 6 % of the height (R6). Review 2 (2026-12-07): the
// wide cards of the reference, two per page one above the other (page 1:
// Skill Building, Parent; page 2: Specialist and a free slot), a swipe
// shows the other page, two dots.
import 'dart:ui' show Tristate;

import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/app/config/app_config.dart';
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/common/illustrations.dart';
import 'package:binaa_app/src/picker/picker_screen.dart';
import 'package:binaa_app/src/welcome/welcome_waves.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/reference_sizes.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

final TestDevice _phoneSmall = _device('phone_small');
final TestDevice _iphone = _device('iphone');
final TestDevice _tablet = _device('tablet_android');

Rect _rect(WidgetTester tester, String key) =>
    tester.getRect(find.byKey(Key(key), skipOffstage: false));

bool _inside(Rect inner, Rect outer) =>
    inner.left >= outer.left - 0.5 &&
    inner.top >= outer.top - 0.5 &&
    inner.right <= outer.right + 0.5 &&
    inner.bottom <= outer.bottom + 0.5;

String? _routeId(WidgetTester tester, String screenKey) {
  final context = tester.element(find.byKey(Key(screenKey)));
  return GoRouter.of(context).state.topRoute?.name;
}

Future<void> _tapCard(
  WidgetTester tester,
  String area, {
  bool wait = true,
}) async {
  // Swipe to the page of the card first.
  await showPickerCard(tester, area);
  await tester.tap(find.byKey(Key('pickerCard_$area')));
  // Child mode: the phone turns to landscape before the next frame.
  if (wait) await settle(tester);
}

/// Index of the orange (current) dot under the cards.
int _activeDot(WidgetTester tester) {
  final dots = tester
      .widgetList<Container>(
        find.descendant(
          of: find.byKey(const Key('pickerPageDots')),
          matching: find.byType(Container),
        ),
      )
      .toList();
  final active = [
    for (var i = 0; i < dots.length; i++)
      if ((dots[i].decoration! as BoxDecoration).color ==
          BinaaPickerPalette.standard.dotActive)
        i,
  ];
  expect(active, hasLength(1));
  return active.single;
}

Rect _cardRect(WidgetTester tester, String area) =>
    tester.getRect(find.byKey(Key('pickerCard_$area'), skipOffstage: false));

const _areas = ['skillBuilding', 'parent', 'specialist'];

void _expectSameRect(Rect actual, Rect expected) {
  for (final (a, e) in [
    (actual.left, expected.left),
    (actual.top, expected.top),
    (actual.right, expected.right),
    (actual.bottom, expected.bottom),
  ]) {
    expect(a, closeTo(e, 0.5), reason: '$actual vs $expected');
  }
}

void main() {
  setUpAll(loadTestFonts);

  test('A04 and A-COMING routes', () {
    expect(AppRoute.picker.id, 'A04');
    expect(AppRoute.picker.path, '/picker');
    expect(AppRoute.pickerComingSoon.id, 'A-COMING');
  });

  testWidgets('Arabic: the texts of the reference, two cards per page in '
      'order', (tester) async {
    setDevice(tester, _iphone, Orientation.portrait);
    await pumpBinaaApp(
      tester,
      const Locale('ar'),
      startScreen: BinaaStartScreen.picker,
    );
    for (final text in [
      'اختر إلى أين تذهب؟',
      'حدّد المسار المناسب لك للبدء',
      'تنمية المهارات',
      'ولي الأمر',
      'الأخصائي',
    ]) {
      expect(
        find.text(text, skipOffstage: false),
        findsOneWidget,
        reason: text,
      );
    }
    // No "continue" button (D56).
    expect(find.text('متابعة'), findsNothing);
    expect(find.byType(IllustrationPlaceholder), findsNothing);
    // Top to bottom: logo, title, subtitle, the carousel, dots.
    // The logo box ends with a transparent strip (8 % of its height).
    final logo = _rect(tester, 'binaaLogo');
    final order = [
      Rect.fromLTRB(
        logo.left,
        logo.top,
        logo.right,
        logo.bottom - logo.height * 0.08,
      ),
      _rect(tester, 'pickerTitle'),
      _rect(tester, 'pickerSubtitle'),
      _rect(tester, 'pickerCard_skillBuilding'),
      _rect(tester, 'pickerPageDots'),
    ];
    for (var i = 1; i < order.length; i++) {
      expect(order[i].top, greaterThanOrEqualTo(order[i - 1].bottom - 0.5));
    }
    // Page 1: the two cards of the reference, one above the other, same
    // size and shape (BK-103_02), in the middle of the screen; the
    // Specialist card on page 2, off the screen on the left (RTL).
    expect(find.byType(PageView), findsOneWidget);
    final first = _cardRect(tester, 'skillBuilding');
    final second = _cardRect(tester, 'parent');
    expect(first.center.dx, closeTo(_iphone.portraitSize.width / 2, 1));
    expect(second.left, closeTo(first.left, 0.5));
    expect(second.top, greaterThan(first.bottom));
    // Gap between the cards: 34 px for a 834 px card in the reference.
    expect(second.top - first.bottom, closeTo(first.width * 34 / 834, 1));
    for (final a in _areas) {
      final size = _cardRect(tester, a).size;
      expect(size.width, closeTo(first.width, 0.01), reason: a);
      expect(size.height, closeTo(first.height, 0.01), reason: a);
    }
    expect(first.width / first.height, closeTo(pickerCardAspect, 0.01));
    expect(_cardRect(tester, 'specialist').right, lessThanOrEqualTo(0));
    // Two dots, the first one current.
    final dots = find.descendant(
      of: find.byKey(const Key('pickerPageDots')),
      matching: find.byType(Container),
    );
    expect(dots, findsNWidgets(2));
    expect(_activeDot(tester), 0);
    // The welcome background (user choice A, 2026-12-08): no painted
    // picture of its own.
    expect(find.byKey(const Key('pickerBackgroundImage')), findsNothing);
    // The title in the heaviest weight of the app font.
    final title = tester.widget<Text>(find.byKey(const Key('pickerTitle')));
    expect(title.style?.fontWeight, BinaaFonts.black);
  });

  testWidgets('English texts', (tester) async {
    setDevice(tester, _iphone, Orientation.portrait);
    await pumpBinaaApp(
      tester,
      const Locale('en'),
      startScreen: BinaaStartScreen.picker,
    );
    for (final text in [
      'Where would you like to go?',
      'Choose the right path for you to start',
      'Skill Building',
      'Parent',
      'Specialist',
    ]) {
      expect(
        find.text(text, skipOffstage: false),
        findsOneWidget,
        reason: text,
      );
    }
  });

  for (final code in ['ar', 'en']) {
    testWidgets('D46 mirroring ($code): back button on the start side, '
        'page 2 on the end side, pictures flipped only in English, titles '
        'on the empty side of the pictures', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpBinaaApp(
        tester,
        Locale(code),
        startScreen: BinaaStartScreen.picker,
      );
      final rtl = code == 'ar';
      final mid = _iphone.portraitSize.width / 2;
      final back = _rect(tester, 'pickerBackButton');
      rtl
          ? expect(back.center.dx, greaterThan(mid))
          : expect(back.center.dx, lessThan(mid));
      expect(_rect(tester, 'binaaLogo').center.dx, closeTo(mid, 1));
      expect(back.top, closeTo(_rect(tester, 'binaaLogo').top, 1));
      final next = _cardRect(tester, 'specialist');
      rtl
          ? expect(next.right, lessThanOrEqualTo(0))
          : expect(next.left, greaterThanOrEqualTo(mid * 2));
      // First dot (current) on the start side.
      final dots = [for (var i = 0; i < 2; i++) _rect(tester, 'pickerDot_$i')];
      rtl
          ? expect(dots[0].center.dx, greaterThan(dots[1].center.dx))
          : expect(dots[0].center.dx, lessThan(dots[1].center.dx));
      for (final a in _areas) {
        final picture = tester.widget<BinaaIllustration>(
          find.byKey(Key('pickerPicture_$a'), skipOffstage: false),
        );
        expect(picture.flipX, !rtl, reason: a);
        // The characters are on the left of the pictures as drawn: the
        // title on the right in Arabic, on the left in English (flipped).
        final card = _cardRect(tester, a);
        final title = _rect(tester, 'pickerCardTitle_$a');
        rtl
            ? expect(title.center.dx, greaterThan(card.center.dx), reason: a)
            : expect(title.center.dx, lessThan(card.center.dx), reason: a);
      }
    });

    testWidgets('pages ($code): a swipe shows page 2 (Specialist on top, '
        'the slot below free) and moves the orange dot; a tap on a dot '
        'shows its page', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpBinaaApp(
        tester,
        Locale(code),
        startScreen: BinaaStartScreen.picker,
      );
      final rtl = code == 'ar';
      final width = _iphone.portraitSize.width;
      final carousel = find.byKey(const Key('pickerCarousel'));
      final top = _cardRect(tester, 'skillBuilding');
      final below = _cardRect(tester, 'parent');
      expect(_activeDot(tester), 0);
      // The natural direction: in Arabic the next page comes from the
      // left (drag to the right), in English from the right.
      final drag = Offset(rtl ? width * 0.6 : -width * 0.6, 0);
      await tester.drag(carousel, drag);
      await settle(tester);
      expect(_activeDot(tester), 1);
      // Specialist in the top slot, same size and place as the top card
      // of page 1; the slot below is free: nothing drawn there.
      _expectSameRect(_cardRect(tester, 'specialist'), top);
      _expectSameRect(_rect(tester, 'pickerFreeSlot_1_1'), below);
      expect(
        find.descendant(
          of: find.byKey(const Key('pickerFreeSlot_1_1')),
          matching: find.byWidgetPredicate((_) => true),
        ),
        findsNothing,
      );
      for (final a in ['skillBuilding', 'parent']) {
        final r = _cardRect(tester, a);
        expect(r.right <= 0 || r.left >= width, isTrue, reason: a);
      }
      // Last page: a further swipe stays there.
      await tester.drag(carousel, drag);
      await settle(tester);
      expect(_activeDot(tester), 1);
      // Swiping back.
      await tester.drag(carousel, -drag);
      await settle(tester);
      expect(_activeDot(tester), 0);
      _expectSameRect(_cardRect(tester, 'skillBuilding'), top);
      // Dots: a tap shows that page.
      await tester.tap(find.byKey(const Key('pickerDot_1')));
      await settle(tester);
      expect(_activeDot(tester), 1);
      _expectSameRect(_cardRect(tester, 'specialist'), top);
      await tester.tap(find.byKey(const Key('pickerDot_0')));
      await settle(tester);
      expect(_activeDot(tester), 0);
      _expectSameRect(_cardRect(tester, 'skillBuilding'), top);
      expect(tester.takeException(), isNull);
    });

    testWidgets('pages ($code): a short drag snaps back and opens nothing; '
        'a tap on the lower card opens it', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpBinaaApp(
        tester,
        Locale(code),
        startScreen: BinaaStartScreen.picker,
      );
      await tester.drag(
        find.byKey(const Key('pickerCarousel')),
        const Offset(40, 0),
      );
      await settle(tester);
      expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
      expect(_activeDot(tester), 0);
      expect(_routeId(tester, 'pickerScreen'), 'A04');
      await tester.tap(find.byKey(const Key('pickerCard_parent')));
      await settle(tester);
      // The parent card opens the parent home P01 (BK-075).
      expect(find.byKey(const Key('parentHomeScreen')), findsOneWidget);
    });
  }

  testWidgets('semantics: every card is a button labelled with its title', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    setDevice(tester, _iphone, Orientation.portrait);
    await pumpBinaaApp(
      tester,
      const Locale('en'),
      startScreen: BinaaStartScreen.picker,
    );
    void button(String label) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      final node = tester.getSemantics(find.bySemanticsLabel(label));
      expect(node.flagsCollection.isButton, isTrue, reason: label);
    }

    button('Back');
    // The dots: one button per page, the shown one selected.
    for (var i = 1; i <= 2; i++) {
      button('Page $i of 2');
    }
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Page 1 of 2'))
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    for (final (area, label) in [
      ('skillBuilding', 'Skill Building'),
      ('parent', 'Parent'),
      ('specialist', 'Specialist'),
    ]) {
      await showPickerCard(tester, area);
      button(label);
    }
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Page 2 of 2'))
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    handle.dispose();
  });

  group('navigation', () {
    testWidgets('welcome "start now" opens the picker A04', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpBinaaApp(tester, const Locale('ar'));
      await tester.tap(find.byKey(const Key('getStartedButton')));
      await settle(tester);
      expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
      expect(_routeId(tester, 'pickerScreen'), 'A04');
    });

    testWidgets('Skill Building opens the child home (C01) after the choice '
        'A-GENDER', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpBinaaApp(
        tester,
        const Locale('ar'),
        startScreen: BinaaStartScreen.picker,
      );
      await _tapCard(tester, 'skillBuilding', wait: false);
      // Boy or girl first (BK-110), still in portrait.
      await chooseChild(tester);
      setDevice(tester, _iphone, Orientation.landscape);
      await settle(tester);
      expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
      expect(_routeId(tester, 'childHomeScreen'), 'C01');
    });

    testWidgets('Skill Building says "coming soon" when the module is off', (
      tester,
    ) async {
      setDevice(tester, _iphone, Orientation.portrait);
      final config = AppConfig.dev().copyWith(
        features: FeatureFlags.defaultsFor(BinaaFlavor.dev)
            .copyWith({BinaaModule.skillBuilding: false}),
      );
      await tester.pumpWidget(
        BinaaApp(
          config: config,
          startScreen: BinaaStartScreen.picker,
          initialLocale: const Locale('en'),
        ),
      );
      await settle(tester);
      await tester.tap(find.byKey(const Key('pickerCard_skillBuilding')));
      await tester.pump();
      expect(find.text('Coming soon'), findsOneWidget);
      expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
    });

    // The parent card opens P01 since BK-075 (bk075_077_parent_test.dart).
    for (final area in ['specialist']) {
      testWidgets('$area opens the portrait coming-soon page; "back to '
          'home", the back button and system back return to A04', (
        tester,
      ) async {
        setDevice(tester, _iphone, Orientation.portrait);
        await pumpPortraitComingSoon(tester, const Locale('ar'), area: area);
        expect(
          find.byKey(const Key('portraitComingSoonScreen')),
          findsOneWidget,
        );
        expect(_routeId(tester, 'portraitComingSoonScreen'), 'A-COMING');
        // The content of C-COMING without the rail and the child header.
        expect(find.byKey(const Key('comingSoonCard')), findsOneWidget);
        expect(find.byKey(const Key('comingSoonTitle')), findsOneWidget);
        expect(find.byKey(const Key('deco_comingSoonScene')), findsOneWidget);
        expect(find.byKey(const Key('childNavRail')), findsNothing);
        expect(find.byKey(const Key('comingSoonHeader')), findsNothing);
        expect(find.byKey(const Key('comingSoonExploreButton')), findsNothing);
        expect(tester.takeException(), isNull);
        expect(layoutProblems(tester), isEmpty);

        await tester.tap(find.byKey(const Key('comingSoonBackHomeButton')));
        await settle(tester);
        expect(find.byKey(const Key('pickerScreen')), findsOneWidget);

        await _tapCard(tester, area);
        await tester.tap(find.byKey(const Key('portraitBackButton')));
        await settle(tester);
        expect(find.byKey(const Key('pickerScreen')), findsOneWidget);

        await _tapCard(tester, area);
        await tester.binding.handlePopRoute();
        await settle(tester);
        expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
      });
    }

    testWidgets('back button and system back return to the welcome screen', (
      tester,
    ) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpBinaaApp(
        tester,
        const Locale('en'),
        startScreen: BinaaStartScreen.picker,
      );
      await tester.tap(find.byKey(const Key('pickerBackButton')));
      await settle(tester);
      expect(find.byKey(const Key('welcomeScreen')), findsOneWidget);

      await tester.tap(find.byKey(const Key('getStartedButton')));
      await settle(tester);
      expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byKey(const Key('welcomeScreen')), findsOneWidget);
    });
  });

  group('layout checks (real fonts)', () {
    Future<void> check(
      WidgetTester tester, {
      required TestDevice device,
      required Orientation orientation,
      required String code,
      BinaaThemeMode mode = BinaaThemeMode.standard,
    }) async {
      setDevice(tester, device, orientation);
      await pumpBinaaApp(
        tester,
        Locale(code),
        startScreen: BinaaStartScreen.picker,
        themeMode: mode,
      );
      expect(tester.takeException(), isNull);
      expect(layoutProblems(tester), isEmpty);
      final screen = Offset.zero & device.sizeFor(orientation);
      // Header and the first card fully visible without scrolling, above
      // the bottom waves.
      for (final key in [
        'binaaLogo',
        'pickerBackButton',
        'pickerTitle',
        'pickerSubtitle',
        'pickerCard_skillBuilding',
        if (orientation == Orientation.portrait) 'pickerCard_parent',
      ]) {
        expect(_inside(_rect(tester, key), screen), isTrue, reason: key);
      }
      final first = _rect(
        tester,
        orientation == Orientation.portrait
            ? 'pickerCard_parent'
            : 'pickerCard_skillBuilding',
      );
      final band = WelcomeWaves.bandHeight(
        screen.size,
        first.left,
        first.right,
      );
      expect(first.bottom, lessThanOrEqualTo(screen.height - band));
      // Every card title inside its card, off the characters.
      for (final a in _areas) {
        final title = _rect(tester, 'pickerCardTitle_$a');
        expect(
          _inside(title, _rect(tester, 'pickerCard_$a')),
          isTrue,
          reason: a,
        );
      }
      // Targets of at least 48 dp.
      for (final key in [
        'pickerBackButton',
        for (final a in _areas) 'pickerCard_$a',
        if (orientation == Orientation.portrait)
          for (var i = 0; i < 2; i++) 'pickerDot_$i',
      ]) {
        final r = _rect(tester, key);
        expect(r.shortestSide, greaterThanOrEqualTo(47.99), reason: key);
      }
      // Page 2: the Specialist card in the top slot, fully visible, no
      // overlap or cut either.
      if (orientation == Orientation.portrait) {
        final top = _rect(tester, 'pickerCard_skillBuilding');
        await showPickerCard(tester, 'specialist');
        expect(tester.takeException(), isNull);
        expect(layoutProblems(tester), isEmpty);
        final specialist = _rect(tester, 'pickerCard_specialist');
        _expectSameRect(specialist, top);
        expect(_inside(specialist, screen), isTrue);
        expect(
          _inside(_rect(tester, 'pickerCardTitle_specialist'), specialist),
          isTrue,
        );
      }
    }

    for (final code in ['ar', 'en']) {
      for (final device in testDevices) {
        testWidgets(
          'no overlap or cut: $code ${device.id} portrait',
          (tester) => check(
            tester,
            device: device,
            orientation: Orientation.portrait,
            code: code,
          ),
        );
      }
      for (final id in ['tablet_android', 'ipad11', 'ipad13']) {
        testWidgets('no overlap or cut, cards in a row: $code $id landscape', (
          tester,
        ) async {
          await check(
            tester,
            device: _device(id),
            orientation: Orientation.landscape,
            code: code,
          );
          final cards = [
            for (final a in _areas) _rect(tester, 'pickerCard_$a'),
          ];
          for (final c in cards.skip(1)) {
            expect(c.top, closeTo(cards.first.top, 0.5));
          }
          // Nothing scrolls in tablet landscape.
          final scroll = tester.state<ScrollableState>(
            find.descendant(
              of: find.byKey(const Key('pickerScroll')),
              matching: find.byType(Scrollable),
            ),
          );
          expect(scroll.position.maxScrollExtent, 0);
        });
      }
      for (final mode in [
        BinaaThemeMode.lowStimulation,
        BinaaThemeMode.highContrast,
      ]) {
        testWidgets(
          'no overlap or cut in ${mode.name}: $code iphone',
          (tester) => check(
            tester,
            device: _iphone,
            orientation: Orientation.portrait,
            code: code,
            mode: mode,
          ),
        );
      }
      testWidgets('text scale 1.5 on the small phone: no overflow, nothing '
          'cut except at the scroll edge ($code)', (tester) async {
        setDevice(tester, _phoneSmall, Orientation.portrait);
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpBinaaApp(
          tester,
          Locale(code),
          startScreen: BinaaStartScreen.picker,
        );
        expect(tester.takeException(), isNull);
        expect(layoutProblems(tester), isEmpty);
        // Scrolled to the end: the card and the dots can be reached and
        // are fully shown (the header then passes under the waves).
        await tester.ensureVisible(find.byKey(const Key('pickerPageDots')));
        await settle(tester);
        final screen = Offset.zero & _phoneSmall.portraitSize;
        for (final key in ['pickerCard_skillBuilding', 'pickerPageDots']) {
          expect(_inside(_rect(tester, key), screen), isTrue, reason: key);
        }
      });

      testWidgets('portrait coming-soon page: no overlap or cut ($code, '
          'small phone)', (tester) async {
        setDevice(tester, _phoneSmall, Orientation.portrait);
        await pumpPortraitComingSoon(tester, Locale(code), area: 'specialist');
        expect(tester.takeException(), isNull);
        expect(layoutProblems(tester), isEmpty);
        final button = _rect(tester, 'comingSoonBackHomeButton');
        expect(button.height, greaterThanOrEqualTo(48));
      });
    }

    testWidgets('the overlap check sees the characters of the pictures', (
      tester,
    ) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpBinaaApp(
        tester,
        const Locale('ar'),
        startScreen: BinaaStartScreen.picker,
      );
      expect(
        find.byKey(const Key('deco_pickerFigure_skillBuilding_0')),
        findsOneWidget,
      );
      // A title over the boy would be reported.
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              const Positioned(
                left: 0,
                top: 0,
                width: 100,
                height: 100,
                child: SizedBox(key: Key('deco_pickerFigure_test_0')),
              ),
              const Positioned(left: 10, top: 10, child: Text('on the boy')),
            ],
          ),
        ),
      );
      expect(layoutProblems(tester), isNotEmpty);
    });
  });

  group('waves', () {
    testWidgets('picker waves move in the standard mode, still in '
        'low-stimulation mode and with "reduce motion"', (tester) async {
      WelcomeWavesPainter painter() =>
          tester
                  .widget<CustomPaint>(find.byKey(const Key('pickerWaves')))
                  .painter!
              as WelcomeWavesPainter;
      setDevice(tester, _iphone, Orientation.portrait);
      await tester.pumpWidget(
        const BinaaApp(
          startScreen: BinaaStartScreen.picker,
          initialLocale: Locale('ar'),
        ),
      );
      await tester.pump();
      final a = painter().phase;
      await tester.pump(const Duration(seconds: 1));
      expect(painter().phase, isNot(a));
      expect(painter().set, WelcomeWaveSet.welcome);
      expect(painter().mirror, isFalse);

      await tester.pumpWidget(
        const BinaaApp(
          startScreen: BinaaStartScreen.picker,
          initialLocale: Locale('en'),
          themeMode: BinaaThemeMode.lowStimulation,
        ),
      );
      await tester.pump();
      final b = painter().phase;
      await tester.pump(const Duration(seconds: 1));
      expect(painter().phase, b);
      expect(painter().mirror, isTrue);
      // The welcome waves and colours (user choice A, 2026-12-08).
      expect(painter().picker, isNull);
      expect(painter().palette, BinaaWelcomePalette.lowStimulation);
    });

    testWidgets('reduce motion: still waves', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(
        const BinaaApp(
          startScreen: BinaaStartScreen.picker,
          initialLocale: Locale('ar'),
        ),
      );
      await tester.pump();
      final paint = find.byKey(const Key('pickerWaves'));
      final a =
          (tester.widget<CustomPaint>(paint).painter! as WelcomeWavesPainter)
              .phase;
      await tester.pump(const Duration(seconds: 1));
      expect(
        (tester.widget<CustomPaint>(paint).painter! as WelcomeWavesPainter)
            .phase,
        a,
      );
    });
  });

  group('orientation (D53)', () {
    late List<MethodCall> calls;

    setUp(() {
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            calls.add(call);
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    List<Object?> orientations() => [
      for (final c in calls)
        if (c.method == 'SystemChrome.setPreferredOrientations') c.arguments,
    ];

    testWidgets('phone: portrait on welcome and picker, landscape only once '
        'Skill Building is entered', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpBinaaApp(tester, const Locale('ar'));
      await tester.tap(find.byKey(const Key('getStartedButton')));
      await settle(tester);
      expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
      expect(orientations().last, ['DeviceOrientation.portraitUp']);
      await _tapCard(tester, 'skillBuilding', wait: false);
      // Boy or girl first (BK-110), still in portrait.
      await chooseChild(tester);
      setDevice(tester, _iphone, Orientation.landscape);
      await settle(tester);
      expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
      expect(orientations().last, [
        'DeviceOrientation.landscapeLeft',
        'DeviceOrientation.landscapeRight',
      ]);
    });

    testWidgets('phone: the portrait coming-soon page stays portrait', (
      tester,
    ) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpPortraitComingSoon(tester, const Locale('en'));
      expect(orientations().last, ['DeviceOrientation.portraitUp']);
    });

    testWidgets('tablet: orientation stays free', (tester) async {
      setDevice(tester, _tablet, Orientation.portrait);
      await pumpBinaaApp(
        tester,
        const Locale('ar'),
        startScreen: BinaaStartScreen.picker,
      );
      expect(orientations(), isEmpty);
    });
  });

  for (final device in [_phoneSmall, _iphone]) {
    testWidgets('sizes: not smaller than the reference BK-103_02, logo and '
        'title bigger as asked in the review (${device.id})', (tester) async {
      // R5 said "within ±5 % of the reference"; the review of 2026-12-07
      // (R6) asked for a bigger logo and title and bigger cards, so the
      // check is now "not smaller than the reference" (see
      // expectNotSmallerThanReference). Cards: the shape of the reference
      // cards (834 px wide, 457 and 401 px tall: one common shape), a
      // little wider on tall phones.
      setDevice(tester, device, Orientation.portrait);
      await pumpBinaaApp(
        tester,
        const Locale('ar'),
        startScreen: BinaaStartScreen.picker,
      );
      final w = device.portraitSize.width;
      const refW = 941.0;
      // Glyph widths measured on the reference (px).
      expectNotSmallerThanReference(
        'title',
        textWidth(tester, 'pickerTitle'),
        w,
        548 * 1.05,
        refW,
      );
      expectNotSmallerThanReference(
        'subtitle',
        textWidth(tester, 'pickerSubtitle'),
        w,
        420,
        refW,
      );
      // Logo box: visible logo 166 px = 90.3 % of the box width; asked
      // even bigger than on the welcome screen.
      final logo = _rect(tester, 'binaaLogo');
      expectNotSmallerThanReference(
        'logo',
        logo.width * 0.903,
        w,
        166 * 1.25,
        refW,
      );
      expect(
        logo.top,
        lessThanOrEqualTo(device.portraitInsets.top + BinaaSpacing.md),
      );
      final card = _rect(tester, 'pickerCard_skillBuilding');
      expectNotSmallerThanReference(
        'card',
        card.width,
        w,
        834,
        refW,
        maxRatio: 1.07,
      );
      expect(card.width / card.height, closeTo(pickerCardAspect, 0.01));
      expect(pickerCardAspect, inInclusiveRange(834 / 457, 834 / 401));
      // Card title: about 70 px for a 834 px card (± 5 %).
      final title = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const Key('pickerCardTitle_skillBuilding')),
          matching: find.byType(Text),
        ),
      );
      expect(
        title.style!.fontSize! / card.width,
        closeTo(70 / 834, 70 / 834 * 0.05),
      );
    });

    for (final code in ['ar', 'en']) {
      testWidgets('R6: no empty band over 6 % of the height between the '
          'groups (${device.id}, $code)', (tester) async {
        setDevice(tester, device, Orientation.portrait);
        await pumpBinaaApp(
          tester,
          Locale(code),
          startScreen: BinaaStartScreen.picker,
        );
        final size = device.portraitSize;
        final logo = _rect(tester, 'binaaLogo');
        final card = _rect(tester, 'pickerCard_skillBuilding');
        final lower = _rect(tester, 'pickerCard_parent');
        final band = WelcomeWaves.bandHeight(size, card.left, card.right);
        final dots = tester
            .widgetList<Container>(
              find.descendant(
                of: find.byKey(const Key('pickerPageDots')),
                matching: find.byType(Container),
              ),
            )
            .map((d) => tester.getRect(find.byWidget(d)));
        final groups = [
          Rect.fromLTRB(0, 0, size.width, device.portraitInsets.top),
          _rect(tester, 'pickerBackButton'),
          Rect.fromLTRB(
            logo.left,
            logo.top,
            logo.right,
            logo.bottom - logo.height * 0.08,
          ),
          _rect(tester, 'pickerTitle'),
          _rect(tester, 'pickerSubtitle'),
          card,
          lower,
          ...dots,
          Rect.fromLTRB(0, size.height - band, size.width, size.height),
        ];
        final largest = largestEmptyBand(groups);
        // ignore: avoid_print
        print(
          'R6 ${device.id} $code: largest band ${largest.toStringAsFixed(1)} '
          'dp = ${(largest / size.height * 100).toStringAsFixed(2)} %',
        );
        expect(largest, lessThanOrEqualTo(size.height * 0.06));
      });
    }
  }

  test('the cards follow D54 / D57 and leave room for more modules (D10)', () {
    // Admin only for accounts with that role (BK-040), never in the demo.
    expect(
      [...PickerEntry.all, PickerEntry.admin].map((e) => e.area),
      PickerArea.values,
    );
    // Two cards per page: page 1 Skill Building and Parent, page 2
    // Specialist (and a free slot for a later module).
    expect(
      [
        for (final p in pickerPages(PickerEntry.all))
          [for (final e in p) e.area],
      ],
      [
        [PickerArea.skillBuilding, PickerArea.parent],
        [PickerArea.specialist],
      ],
    );
    for (final e in [...PickerEntry.all, PickerEntry.admin]) {
      for (final f in [...e.figures, e.titleArea]) {
        expect(
          f.left >= 0 && f.top >= 0 && f.right <= 1 && f.bottom <= 1,
          isTrue,
          reason: '${e.area} $f',
        );
      }
    }
  });
}
