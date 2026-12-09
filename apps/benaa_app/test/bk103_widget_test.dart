// Widget tests of the welcome screen A02 rebuilt in portrait (BK-103):
// layout on the 5 devices and in tablet landscape (no overlaps of texts
// with the waves, the scene or the logo, nothing cut, no scrolling at the
// normal text size), buttons of at least 48 dp fully visible on the small
// phone, text scale 1.5, RTL / LTR mirroring (D46, the scene never
// flipped), the buttons, the language button, the portrait lock on phones
// (D53), the moving waves and the comfort modes. Review 2026-12-07:
// bigger groups that fill the height (R6: no empty band over 6 %), the
// app's own buttons with centred labels and the "EN" / "ع" button (R7).
import 'package:benaa_app/src/app.dart';
import 'package:benaa_app/src/app/config/app_config.dart';
import 'package:benaa_app/src/app/routing/app_router.dart';
import 'package:benaa_app/src/common/illustrations.dart';
import 'package:benaa_app/src/welcome/welcome_waves.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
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
    tester.getRect(find.byKey(Key(key)));

WelcomeWavesPainter _waves(WidgetTester tester) =>
    tester.widget<CustomPaint>(find.byKey(const Key('welcomeWaves'))).painter!
        as WelcomeWavesPainter;

double _maxScroll(WidgetTester tester) => tester
    .stateList<ScrollableState>(find.byType(Scrollable))
    .map((s) => s.position.maxScrollExtent)
    .fold(0, (a, b) => a > b ? a : b);

bool _inside(Rect inner, Rect outer) =>
    inner.left >= outer.left - 0.5 &&
    inner.top >= outer.top - 0.5 &&
    inner.right <= outer.right + 0.5 &&
    inner.bottom <= outer.bottom + 0.5;

void main() {
  setUpAll(loadTestFonts);

  test('A02 is still the welcome route', () {
    expect(AppRoute.welcome.id, 'A02');
    expect(AppRoute.welcome.path, '/welcome');
  });

  testWidgets('default: Arabic, RTL, the texts of the reference', (
    tester,
  ) async {
    setDevice(tester, _iphone, Orientation.portrait);
    await pumpBenaaApp(tester, const Locale('ar'));
    final context = tester.element(find.byKey(const Key('welcomeScreen')));
    expect(Directionality.of(context), TextDirection.rtl);
    for (final text in [
      'مركز بناء لتنمية مهارات الأطفال',
      // D35: the center slogan where the reference shows its tagline.
      'احنا بنبني مع بعض',
      'منصتك المتكاملة',
      'لمتابعة رحلة طفلك التطورية مع فريق متخصص',
      'ابدأ الآن',
      'سجّل دخولك',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    // Three page dots, the scene and the logo.
    final dots = find.descendant(
      of: find.byKey(const Key('welcomePageDots')),
      matching: find.byType(Container),
    );
    expect(dots, findsNWidgets(3));
    expect(find.byKey(const Key('deco_welcomeScene')), findsOneWidget);
    expect(find.byKey(const Key('benaaLogo')), findsOneWidget);
    expect(find.byType(IllustrationPlaceholder), findsNothing);
  });

  testWidgets('top to bottom in the order of the reference', (tester) async {
    setDevice(tester, _iphone, Orientation.portrait);
    await pumpBenaaApp(tester, const Locale('ar'));
    // The logo box ends with a transparent strip (8 % of its height) that
    // the centre line may overlap.
    final logo = _rect(tester, 'benaaLogo');
    final order = [
      Rect.fromLTRB(
        logo.left,
        logo.top,
        logo.right,
        logo.bottom - logo.height * 0.08,
      ),
      _rect(tester, 'welcomeCenterLine'),
      _rect(tester, 'welcomeTagline'),
      _rect(tester, 'welcomePageDots'),
      _rect(tester, 'welcomeTitle'),
      _rect(tester, 'welcomeSubtitle'),
      _rect(tester, 'getStartedButton'),
      _rect(tester, 'signInButton'),
    ];
    for (var i = 1; i < order.length; i++) {
      expect(order[i].top, greaterThanOrEqualTo(order[i - 1].bottom - 0.5));
    }
    // The scene sits between the dots and the title, full width on phones;
    // only its faded bottom edge (2 %) may lie under the title box, as in
    // the reference.
    final scene = _rect(tester, 'deco_welcomeScene');
    expect(
      scene.bottom - scene.height * 0.02,
      lessThanOrEqualTo(_rect(tester, 'welcomeTitle').top),
    );
    expect(scene.width, closeTo(_iphone.portraitSize.width, 0.5));
    // Everything centred on the screen.
    final mid = _iphone.portraitSize.width / 2;
    for (final key in [
      'benaaLogo',
      'welcomeTitle',
      'getStartedButton',
      'signInButton',
    ]) {
      expect(_rect(tester, key).center.dx, closeTo(mid, 1), reason: key);
    }
  });

  for (final device in [_phoneSmall, _iphone]) {
    testWidgets('sizes: not smaller than the reference BK-103_01, the '
        'groups bigger as asked in the review (${device.id})', (tester) async {
      // R5 said "within ±5 % of the reference"; the review of 2026-12-07
      // (R6) asked for a bigger logo, texts, scene and buttons, so the
      // check is now "not smaller than the reference" (see
      // expectNotSmallerThanReference).
      setDevice(tester, device, Orientation.portrait);
      await pumpBenaaApp(tester, const Locale('ar'));
      final w = device.portraitSize.width;
      const refW = 864.0;
      // Glyph widths measured on the reference (px).
      for (final (key, ref) in [
        ('welcomeCenterLine', 468.0),
        ('welcomeTitle', 482.0),
        ('welcomeSubtitle', 499.0),
      ]) {
        expectNotSmallerThanReference(
          key,
          textWidth(tester, key),
          w,
          ref,
          refW,
        );
      }
      for (final (key, ref) in [
        ('getStartedButton', 583.0),
        ('signInButton', 588.0),
      ]) {
        expectNotSmallerThanReference(
          key,
          _rect(tester, key).width,
          w,
          ref,
          refW,
        );
        // Taller than the reference pills (100 and 82 px).
        expect(
          _rect(tester, key).height,
          greaterThanOrEqualTo(100 * w / refW),
          reason: key,
        );
      }
      // Logo box: visible logo 185 px = 90.3 % of the box width; asked
      // about 25–30 % bigger.
      final logo = _rect(tester, 'benaaLogo');
      expectNotSmallerThanReference(
        'logo',
        logo.width * 0.903,
        w,
        185 * 1.2,
        refW,
      );
      // The scene: full width, at least as tall as its own aspect.
      final scene = _rect(tester, 'deco_welcomeScene');
      expect(scene.width, closeTo(w, 0.5));
      expect(
        scene.height,
        greaterThanOrEqualTo(
          w / BenaaIllustrations.welcomePortraitScene.aspectRatio - 0.5,
        ),
      );
      // Logo high: right under the status bar.
      expect(
        logo.top,
        lessThanOrEqualTo(device.portraitInsets.top + BenaaSpacing.md),
      );
      // Both pills the same height and label size (R7).
      expect(
        _rect(tester, 'getStartedButton').height,
        closeTo(_rect(tester, 'signInButton').height, 0.5),
      );
    });

    for (final code in ['ar', 'en']) {
      testWidgets('R6: no empty band over 6 % of the height between the '
          'groups (${device.id}, $code)', (tester) async {
        setDevice(tester, device, Orientation.portrait);
        await pumpBenaaApp(tester, Locale(code));
        final size = device.portraitSize;
        final logo = _rect(tester, 'benaaLogo');
        final scene = _rect(tester, 'deco_welcomeScene');
        final sign = _rect(tester, 'signInButton');
        final band = WelcomeWaves.bandHeight(size, sign.left, sign.right);
        final groups = [
          // Status bar.
          Rect.fromLTRB(0, 0, size.width, device.portraitInsets.top),
          _rect(tester, 'languageSwitch'),
          Rect.fromLTRB(
            logo.left,
            logo.top,
            logo.right,
            logo.bottom - logo.height * 0.08,
          ),
          for (final key in [
            'welcomeCenterLine',
            'welcomeTagline',
            'welcomePageDots',
            'welcomeTitle',
            'welcomeSubtitle',
            'getStartedButton',
            'signInButton',
          ])
            _rect(tester, key),
          // Visible part of the scene (its content bounds).
          Rect.fromLTRB(
            scene.left,
            scene.top + scene.height * 0.08,
            scene.right,
            scene.top + scene.height * 0.98,
          ),
          // The bottom wave band under the buttons.
          Rect.fromLTRB(0, size.height - band, size.width, size.height),
        ];
        expect(largestEmptyBand(groups), lessThanOrEqualTo(size.height * 0.06));
      });
    }
  }

  group('layout checks (real fonts)', () {
    Future<void> check(
      WidgetTester tester, {
      required TestDevice device,
      required Orientation orientation,
      required String code,
      BenaaThemeMode mode = BenaaThemeMode.standard,
    }) async {
      setDevice(tester, device, orientation);
      await pumpBenaaApp(tester, Locale(code), themeMode: mode);
      expect(tester.takeException(), isNull);
      expect(layoutProblems(tester), isEmpty);
      // Nothing scrolls at the normal text size.
      expect(_maxScroll(tester), 0);
      // Every element fully on the screen.
      final screen = Offset.zero & device.sizeFor(orientation);
      for (final key in [
        'benaaLogo',
        'languageSwitch',
        'welcomeTitle',
        'welcomeSubtitle',
        'getStartedButton',
        'signInButton',
      ]) {
        expect(_inside(_rect(tester, key), screen), isTrue, reason: key);
      }
    }

    for (final code in ['ar', 'en']) {
      for (final device in testDevices) {
        testWidgets(
          'no overlap, cut or scroll: $code ${device.id} portrait',
          (tester) => check(
            tester,
            device: device,
            orientation: Orientation.portrait,
            code: code,
          ),
        );
      }
      for (final id in ['tablet_android', 'ipad11', 'ipad13']) {
        testWidgets(
          'no overlap, cut or scroll: $code $id landscape',
          (tester) => check(
            tester,
            device: _device(id),
            orientation: Orientation.landscape,
            code: code,
          ),
        );
      }
      for (final mode in [
        BenaaThemeMode.lowStimulation,
        BenaaThemeMode.highContrast,
      ]) {
        for (final device in [_phoneSmall, _iphone]) {
          testWidgets(
            'no overlap, cut or scroll in ${mode.name}: $code ${device.id}',
            (tester) => check(
              tester,
              device: device,
              orientation: Orientation.portrait,
              code: code,
              mode: mode,
            ),
          );
        }
      }
    }

    testWidgets('the overlap check sees the welcome waves', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpBenaaApp(tester, const Locale('ar'));
      expect(layoutProblems(tester), isEmpty);
      // A text in the top corner (left in Arabic) lies on the corner wave.
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  key: const Key('welcomeWaves'),
                  painter: WelcomeWavesPainter(
                    palette: BenaaWelcomePalette.standard,
                    phase: 0,
                    mirror: false,
                  ),
                ),
              ),
              const Positioned(left: 4, top: 4, child: Text('on the wave')),
            ],
          ),
        ),
      );
      final problems = layoutProblems(tester);
      expect(problems, isNotEmpty);
      expect(problems.first, contains('on the wave'));
    });
  });

  for (final code in ['ar', 'en']) {
    testWidgets('small phone: both buttons at least 48 dp, fully visible and '
        'above the bottom waves ($code)', (tester) async {
      setDevice(tester, _phoneSmall, Orientation.portrait);
      await pumpBenaaApp(tester, Locale(code));
      final screen = Offset.zero & _phoneSmall.portraitSize;
      final insets = _phoneSmall.portraitInsets;
      for (final key in ['getStartedButton', 'signInButton']) {
        final button = _rect(tester, key);
        expect(button.height, greaterThanOrEqualTo(48), reason: key);
        expect(button.width, greaterThanOrEqualTo(48), reason: key);
        expect(_inside(button, screen), isTrue, reason: key);
        expect(
          button.bottom,
          lessThanOrEqualTo(screen.height - insets.bottom),
          reason: key,
        );
        final band = WelcomeWaves.bandHeight(
          screen.size,
          button.left,
          button.right,
        );
        expect(
          button.bottom,
          lessThanOrEqualTo(screen.height - band),
          reason: key,
        );
      }
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    });

    testWidgets('text scale 1.5 on the small phone: may scroll, never '
        'overflows or overlaps ($code)', (tester) async {
      setDevice(tester, _phoneSmall, Orientation.portrait);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpBenaaApp(tester, Locale(code));
      expect(tester.takeException(), isNull);
      expect(layoutProblems(tester), isEmpty);
      // The sign-in button can be reached.
      await tester.ensureVisible(find.byKey(const Key('signInButton')));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(layoutProblems(tester), isEmpty);
      final button = _rect(tester, 'signInButton');
      expect(button.height, greaterThanOrEqualTo(48));
    });
  }

  for (final (code, rtl) in [('ar', true), ('en', false)]) {
    testWidgets('D46: the whole layout mirrors in $code; the scene is never '
        'flipped', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpBenaaApp(tester, Locale(code));
      final width = _iphone.portraitSize.width;
      // Corner wave top left in Arabic (as in the reference), top right in
      // English; the language button in the opposite top corner, level
      // with the top of the logo.
      expect(_waves(tester).mirror, !rtl);
      final pill = _rect(tester, 'languageSwitch');
      final logo = _rect(tester, 'benaaLogo');
      if (rtl) {
        expect(pill.left, greaterThan(logo.right));
        expect(pill.right, greaterThan(width * 0.8));
      } else {
        expect(pill.right, lessThan(logo.left));
        expect(pill.left, lessThan(width * 0.2));
      }
      expect(pill.overlaps(logo), isFalse);
      expect(pill.top, closeTo(logo.top, 1));
      final corner = WelcomeWaves.cornerDepth(
        _iphone.portraitSize,
        // Corner coordinates (corner on the left): the button's own x.
        rtl ? pill.left : width - pill.right,
        rtl ? pill.right : width - pill.left,
      );
      expect(corner, lessThan(pill.top));
      // Current page dot on the start side.
      final dots = tester
          .widgetList<Container>(
            find.descendant(
              of: find.byKey(const Key('welcomePageDots')),
              matching: find.byType(Container),
            ),
          )
          .toList();
      final rects = [
        for (final dot in dots) tester.getRect(find.byWidget(dot)),
      ];
      final first = rects.first;
      for (final other in rects.skip(1)) {
        rtl
            ? expect(first.center.dx, greaterThan(other.center.dx))
            : expect(first.center.dx, lessThan(other.center.dx));
      }
      // The app's pill buttons (R7), text only (user choice V3,
      // 2026-12-08): no icon, the label exactly in the middle of the pill.
      Rect inButton(String button, Finder of) => tester.getRect(
        find.descendant(of: find.byKey(Key(button)), matching: of),
      );
      for (final button in ['getStartedButton', 'signInButton']) {
        expect(
          find.descendant(
            of: find.byKey(Key(button)),
            matching: find.byType(Icon),
          ),
          findsNothing,
          reason: button,
        );
      }
      final startLabel = inButton('getStartedButton', find.byType(Text));
      final signInLabel = inButton('signInButton', find.byType(Text));
      for (final (button, label) in [
        ('getStartedButton', startLabel),
        ('signInButton', signInLabel),
      ]) {
        final pill = _rect(tester, button);
        expect(label.center.dx, closeTo(pill.center.dx, 1), reason: button);
        expect(label.center.dy, closeTo(pill.center.dy, 1), reason: button);
      }
      // The scene keeps its orientation (logo on the specialist's coat).
      final scene = tester.widget<BenaaIllustration>(
        find.byKey(const Key('deco_welcomeScene')),
      );
      expect(
        scene.isFlipped(rtl ? TextDirection.rtl : TextDirection.ltr),
        false,
      );
      final transforms = find.descendant(
        of: find.byKey(const Key('deco_welcomeScene')),
        matching: find.byType(Transform),
      );
      expect(transforms, findsNothing);
    });

    testWidgets('tablet landscape: texts on the start side, scene on the '
        'other side ($code)', (tester) async {
      setDevice(tester, _tablet, Orientation.landscape);
      await pumpBenaaApp(tester, Locale(code));
      final mid = _tablet.portraitSize.height / 2;
      final scene = _rect(tester, 'deco_welcomeScene');
      final keys = ['benaaLogo', 'welcomeTitle', 'getStartedButton'];
      for (final key in keys) {
        final rect = _rect(tester, key);
        // Texts in the start half (right in Arabic), clear of the scene.
        rtl
            ? expect(rect.center.dx, greaterThan(mid), reason: key)
            : expect(rect.center.dx, lessThan(mid), reason: key);
        rtl
            ? expect(scene.right, lessThanOrEqualTo(rect.left), reason: key)
            : expect(scene.left, greaterThanOrEqualTo(rect.right), reason: key);
      }
      rtl
          ? expect(scene.center.dx, lessThan(mid))
          : expect(scene.center.dx, greaterThan(mid));
    });
  }

  testWidgets('"start now" opens the picker (A04, BK-103 part 2)', (
    tester,
  ) async {
    setDevice(tester, _iphone, Orientation.portrait);
    await pumpBenaaApp(tester, const Locale('ar'));
    await tester.tap(find.byKey(const Key('getStartedButton')));
    await settle(tester);
    expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
    final context = tester.element(find.byKey(const Key('pickerScreen')));
    expect(GoRouter.of(context).state.topRoute?.name, AppRoute.picker.id);
  });

  testWidgets('"start now" still opens the picker when the module is off '
      '(the Skill Building card says "coming soon")', (tester) async {
    setDevice(tester, _iphone, Orientation.portrait);
    final config = AppConfig.dev().copyWith(
      features: FeatureFlags.defaultsFor(BenaaFlavor.dev)
          .copyWith({BenaaModule.skillBuilding: false}),
    );
    await tester.pumpWidget(
      BenaaApp(
        config: config,
        startScreen: BenaaStartScreen.welcome,
        initialLocale: const Locale('en'),
      ),
    );
    await settle(tester);
    await tester.tap(find.byKey(const Key('getStartedButton')));
    await settle(tester);
    expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
    await tester.tap(find.byKey(const Key('pickerCard_skillBuilding')));
    await tester.pump();
    expect(find.text('Coming soon'), findsOneWidget);
  });

  for (final (code, message) in [
    ('ar', 'تسجيل الدخول سيتوفر لاحقًا.'),
    ('en', 'Sign-in will be available later.'),
  ]) {
    testWidgets('"sign in" still shows the placeholder message ($code)', (
      tester,
    ) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpBenaaApp(tester, Locale(code));
      await tester.tap(find.byKey(const Key('signInButton')));
      await tester.pump();
      expect(find.text(message), findsOneWidget);
    });
  }

  testWidgets('language button (L1): globe and full name of the other '
      'language; "English" switches to English, "العربية" back', (
    tester,
  ) async {
    setDevice(tester, _iphone, Orientation.portrait);
    await pumpBenaaApp(tester, const Locale('ar'));
    final button = _rect(tester, 'languageSwitch');
    expect(button.height, greaterThanOrEqualTo(48));
    expect(button.width, greaterThan(button.height));
    expect(
      find.descendant(
        of: find.byKey(const Key('languageSwitch')),
        matching: find.byIcon(Icons.language_rounded),
      ),
      findsOneWidget,
    );
    expect(find.text('English'), findsOneWidget);
    await tester.tap(find.byKey(const Key('languageEn')));
    await settle(tester);
    var context = tester.element(find.byKey(const Key('welcomeScreen')));
    expect(Directionality.of(context), TextDirection.ltr);
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('We build together'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);
    await tester.tap(find.byKey(const Key('languageAr')));
    await settle(tester);
    context = tester.element(find.byKey(const Key('welcomeScreen')));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(find.text('ابدأ الآن'), findsOneWidget);
  });

  testWidgets('language button: full name also on a small phone (smaller '
      'text, never "EN" / "ع")', (tester) async {
    setDevice(tester, _phoneSmall, Orientation.portrait);
    await pumpBenaaApp(tester, const Locale('ar'));
    expect(_rect(tester, 'languageSwitch').height, greaterThanOrEqualTo(48));
    expect(find.text('English'), findsOneWidget);
    expect(find.text('EN'), findsNothing);
    await tester.tap(find.byKey(const Key('languageEn')));
    await settle(tester);
    expect(find.text('العربية'), findsOneWidget);
    expect(find.text('ع'), findsNothing);
  });

  testWidgets('language button: screen-reader label from the ARB files', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    setDevice(tester, _iphone, Orientation.portrait);
    await pumpBenaaApp(tester, const Locale('en'));
    final node = tester.getSemantics(find.bySemanticsLabel('Switch to Arabic'));
    expect(node.flagsCollection.isButton, isTrue);
    handle.dispose();
  });

  testWidgets('language button is larger on tablets', (tester) async {
    setDevice(tester, _tablet, Orientation.portrait);
    await pumpBenaaApp(tester, const Locale('ar'));
    expect(_rect(tester, 'languageSwitch').height, greaterThanOrEqualTo(56));
  });

  testWidgets('semantics: page dots announce the page', (tester) async {
    final handle = tester.ensureSemantics();
    setDevice(tester, _iphone, Orientation.portrait);
    await pumpBenaaApp(tester, const Locale('en'));
    expect(find.bySemanticsLabel('Page 1 of 3'), findsOneWidget);
    handle.dispose();
  });

  group('waves', () {
    testWidgets('move gently in standard mode', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpBenaaApp(tester, const Locale('ar'));
      final first = _waves(tester).phase;
      await tester.pump(const Duration(milliseconds: 900));
      final second = _waves(tester).phase;
      expect(second, isNot(first));
      // Slow: one cycle every WelcomeWaves.period.
      expect(
        WelcomeWaves.period.inMilliseconds,
        greaterThanOrEqualTo(1000 / BenaaMotion.maxLoopsPerSecond),
      );
    });

    testWidgets('still in low-stimulation mode', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpBenaaApp(
        tester,
        const Locale('ar'),
        themeMode: BenaaThemeMode.lowStimulation,
      );
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 700));
        expect(_waves(tester).phase, 0);
      }
      expect(_waves(tester).palette, BenaaWelcomePalette.lowStimulation);
    });

    testWidgets('still with reduce motion', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpBenaaApp(tester, const Locale('en'));
      await tester.pump(const Duration(seconds: 1));
      expect(_waves(tester).phase, 0);
    });

    testWidgets('high contrast: outlined waves, outlined buttons', (
      tester,
    ) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpBenaaApp(
        tester,
        const Locale('ar'),
        themeMode: BenaaThemeMode.highContrast,
      );
      expect(_waves(tester).palette, BenaaWelcomePalette.highContrast);
      expect(BenaaWelcomePalette.highContrast.waveOutline, isNotNull);
      // The secondary button of the app: black outline.
      final signIn = tester.widget<Material>(
        find
            .descendant(
              of: find.byKey(const Key('signInButton')),
              matching: find.byType(Material),
            )
            .first,
      );
      final side = (signIn.shape! as StadiumBorder).side;
      expect(side.color, BenaaTokens.highContrast.outline);
      final start = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byKey(const Key('getStartedButton')),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = start.decoration as BoxDecoration;
      expect(decoration.border, isNotNull);
      expect(decoration.gradient, isNull);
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

    testWidgets('phone: portrait on the welcome screen, landscape in child '
        'mode', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpBenaaApp(tester, const Locale('ar'));
      expect(orientations(), [
        ['DeviceOrientation.portraitUp'],
      ]);
      await tester.tap(find.byKey(const Key('getStartedButton')));
      await settle(tester);
      // The picker (A04) keeps the portrait lock (D53).
      expect(orientations().last, ['DeviceOrientation.portraitUp']);
      await tester.tap(find.byKey(const Key('pickerCard_skillBuilding')));
      // The choice A-GENDER (BK-110) is portrait too.
      await chooseChild(tester);
      setDevice(tester, _iphone, Orientation.landscape);
      await settle(tester);
      expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
      // The welcome and picker screens give back their locks without
      // undoing the landscape lock of child mode.
      expect(orientations().last, [
        'DeviceOrientation.landscapeLeft',
        'DeviceOrientation.landscapeRight',
      ]);
    });

    testWidgets('phone: free again when leaving the welcome screen for a '
        'screen without its own orientation', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpBenaaApp(tester, const Locale('en'));
      final context = tester.element(find.byKey(const Key('welcomeScreen')));
      GoRouter.of(context).go('/does-not-exist');
      await settle(tester);
      expect(find.byKey(const Key('routeErrorScreen')), findsOneWidget);
      expect(orientations().last, isEmpty);
    });

    testWidgets('tablet: orientation stays free', (tester) async {
      setDevice(tester, _tablet, Orientation.portrait);
      await pumpBenaaApp(tester, const Locale('ar'));
      expect(orientations(), isEmpty);
    });
  });
}
