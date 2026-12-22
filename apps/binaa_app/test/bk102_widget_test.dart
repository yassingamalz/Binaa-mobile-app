// Widget tests of the splash A01 (BK-102): initial route, bar that fills
// with time from the start side (D46), navigation to the welcome screen,
// layout on the 5 devices (logo and boy fully on the screen, bar on the
// cream band, no overflow), text scale 1.5, comfort modes, reduce motion,
// semantics and the system UI (portrait lock on phones, full screen).
import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/splash/splash_screen.dart';
import 'package:binaa_app/src/splash/splash_waves.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

final TestDevice _iphone = testDevices.firstWhere((d) => d.id == 'iphone');
final TestDevice _tablet = testDevices.firstWhere(
  (d) => d.id == 'tablet_android',
);

/// Whole splash: bar fill plus the hold with the full bar.
final Duration _total = SplashScreen.fillDuration + SplashScreen.holdDuration;

Rect _rect(WidgetTester tester, String key) =>
    tester.getRect(find.byKey(Key(key)));

double _fill(WidgetTester tester) => _rect(tester, 'splashProgressFill').width;

double _phase(WidgetTester tester) =>
    (tester.widget<CustomPaint>(find.byKey(const Key('splashWaves'))).painter!
            as SplashWavesPainter)
        .phase;

bool _inside(Rect inner, Rect outer) =>
    inner.left >= outer.left - 0.5 &&
    inner.top >= outer.top - 0.5 &&
    inner.right <= outer.right + 0.5 &&
    inner.bottom <= outer.bottom + 0.5;

void main() {
  setUpAll(loadTestFonts);

  test('A01 is the splash route and the initial location', () {
    expect(AppRoute.splash.id, 'A01');
    expect(AppRoute.splash.path, '/splash');
    expect(const BinaaApp().startScreen, BinaaStartScreen.splash);
  });

  testWidgets('the app starts on the splash and opens the welcome screen '
      'when the bar is full', (tester) async {
    setDevice(tester, _iphone, Orientation.portrait);
    await tester.pumpWidget(const BinaaApp());
    await tester.pump();
    expect(find.byKey(const Key('splashScreen')), findsOneWidget);
    expect(find.byKey(const Key('welcomeScreen')), findsNothing);

    // The pictures are not decoded in this test: the bar waits for them
    // (BK-105), at most maxImageWait, and stays empty meanwhile.
    await tester.pump(SplashScreen.maxImageWait - const Duration(seconds: 1));
    expect(_fill(tester), 0);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    // Bar full, still on the splash during the short hold.
    await tester.pump(SplashScreen.fillDuration);
    expect(find.byKey(const Key('splashScreen')), findsOneWidget);
    expect(
      _fill(tester),
      closeTo(
        tester.getSize(find.byKey(const Key('splashProgressBar'))).width -
            2 *
                tester
                    .getSize(find.byKey(const Key('splashProgressBar')))
                    .height *
                0.13,
        0.5,
      ),
    );

    await tester.pump(SplashScreen.holdDuration);
    await settle(tester);
    expect(find.byKey(const Key('splashScreen')), findsNothing);
    expect(find.byKey(const Key('welcomeScreen')), findsOneWidget);
    final context = tester.element(find.byKey(const Key('welcomeScreen')));
    expect(GoRouter.of(context).state.topRoute?.name, AppRoute.welcome.id);
  });

  testWidgets('the bar fills with time', (tester) async {
    setDevice(tester, _iphone, Orientation.portrait);
    await pumpSplash(tester, const Locale('ar'));
    final values = <double>[_fill(tester)];
    for (var i = 0; i < 4; i++) {
      await tester.pump(SplashScreen.fillDuration * 0.25);
      values.add(_fill(tester));
    }
    expect(values.first, lessThan(1));
    for (var i = 1; i < values.length; i++) {
      expect(values[i], greaterThan(values[i - 1]));
    }
    // Linear fill: half the time, half the bar.
    expect(values[2], closeTo(values[4] / 2, 1));
  });

  for (final (code, rtl) in [('ar', true), ('en', false)]) {
    testWidgets('D46: the bar fills from the start side in $code', (
      tester,
    ) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpSplash(
        tester,
        Locale(code),
        elapsed: SplashScreen.fillDuration * 0.5,
      );
      final bar = _rect(tester, 'splashProgressBar');
      final fill = _rect(tester, 'splashProgressFill');
      final inset = bar.height * 0.13;
      if (rtl) {
        expect(fill.right, closeTo(bar.right - inset, 0.5));
      } else {
        expect(fill.left, closeTo(bar.left + inset, 0.5));
      }
      expect(fill.width, lessThan(bar.width * 0.6));
    });
  }

  final layouts = [
    for (final device in testDevices) (device, Orientation.portrait),
    for (final id in ['tablet_android', 'ipad11', 'ipad13'])
      (testDevices.firstWhere((d) => d.id == id), Orientation.landscape),
  ];
  for (final (device, orientation) in layouts) {
    for (final code in ['ar', 'en']) {
      testWidgets('layout ${device.id} ${orientation.name} $code: logo and boy '
          'fully visible, bar on the cream band, no overflow', (tester) async {
        setDevice(tester, device, orientation);
        await pumpSplash(
          tester,
          Locale(code),
          elapsed: SplashScreen.fillDuration * 0.6,
        );
        expect(tester.takeException(), isNull);
        final screen = Offset.zero & device.sizeFor(orientation);
        final logo = _rect(tester, 'splashLogo');
        final boy = _rect(tester, 'splashBoy');
        final bar = _rect(tester, 'splashProgressBar');
        expect(_inside(logo, screen), isTrue, reason: 'logo $logo');
        expect(_inside(boy, screen), isTrue, reason: 'boy $boy');
        expect(_inside(bar, screen), isTrue, reason: 'bar $bar');
        // Order of the reference: logo, boy, then the bar below the boy.
        expect(logo.bottom, lessThanOrEqualTo(boy.top));
        expect(bar.top, greaterThan(boy.bottom));
        expect(bar.center.dx, closeTo(screen.center.dx, 0.5));
        // Readable size, never wider than 72 % of the screen.
        expect(bar.width, greaterThanOrEqualTo(200));
        expect(bar.width, lessThanOrEqualTo(screen.width * 0.72 + 0.5));
        // Bar above the home indicator.
        expect(
          bar.bottom,
          lessThanOrEqualTo(
            screen.bottom - device.insetsFor(orientation).bottom,
          ),
        );
        // The scene is never stretched: its aspect ratio is kept.
        final scene = _rect(tester, 'splashScene');
        expect(scene.width / scene.height, closeTo(941 / 1455, 0.002));
        expect(layoutProblems(tester), isEmpty);
      });
    }
  }

  testWidgets('works with text scale 1.5', (tester) async {
    setDevice(tester, testDevices.first, Orientation.portrait);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpSplash(
      tester,
      const Locale('ar'),
      elapsed: SplashScreen.fillDuration * 0.6,
    );
    expect(tester.takeException(), isNull);
    final screen = Offset.zero & testDevices.first.portraitSize;
    expect(_inside(_rect(tester, 'splashLogo'), screen), isTrue);
    expect(_inside(_rect(tester, 'splashBoy'), screen), isTrue);
    await tester.pump(_total);
    await settle(tester);
    expect(find.byKey(const Key('welcomeScreen')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the waves move in standard mode', (tester) async {
    setDevice(tester, _iphone, Orientation.portrait);
    await pumpSplash(tester, const Locale('ar'));
    final first = _phase(tester);
    await tester.pump(const Duration(milliseconds: 800));
    expect(_phase(tester), isNot(first));
  });

  testWidgets('low stimulation: no waves or scene, the bar still fills', (
    tester,
  ) async {
    setDevice(tester, _iphone, Orientation.portrait);
    await pumpSplash(
      tester,
      const Locale('ar'),
      themeMode: BinaaThemeMode.lowStimulation,
    );
    final fill0 = _fill(tester);
    expect(find.byKey(const Key('splashWaves')), findsNothing);
    expect(find.byKey(const Key('splashScene')), findsNothing);
    expect(find.byKey(const Key('splashCalmPicture')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 700));
    expect(_fill(tester), greaterThan(fill0));
    await tester.pump(_total);
    await settle(tester);
    expect(find.byKey(const Key('welcomeScreen')), findsOneWidget);
  });

  testWidgets('reduce motion: still waves and a quick fill', (tester) async {
    setDevice(tester, _iphone, Orientation.portrait);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpSplash(tester, const Locale('en'));
    await tester.pump(SplashScreen.reducedFillDuration);
    expect(_phase(tester), 0);
    final bar = _rect(tester, 'splashProgressBar');
    expect(_fill(tester), closeTo(bar.width - 2 * bar.height * 0.13, 0.5));
    await tester.pump(SplashScreen.holdDuration);
    await settle(tester);
    expect(find.byKey(const Key('welcomeScreen')), findsOneWidget);
  });

  testWidgets('high contrast: the bar has a clear outline', (tester) async {
    setDevice(tester, _iphone, Orientation.portrait);
    await pumpSplash(
      tester,
      const Locale('ar'),
      themeMode: BinaaThemeMode.highContrast,
    );
    final frame = tester.widget<DecoratedBox>(
      find.byKey(const Key('splashProgressBar')),
    );
    final border = (frame.decoration as BoxDecoration).border! as Border;
    expect(border.top.color, BinaaSplashPalette.highContrast.barOutline);
    expect(border.top.width, BinaaTokens.highContrast.outlineWidth);

    // Standard mode: no outline, soft shadow.
    await pumpSplash(tester, const Locale('ar'));
    final standard =
        tester
                .widget<DecoratedBox>(
                  find.byKey(const Key('splashProgressBar')),
                )
                .decoration
            as BoxDecoration;
    expect(standard.border, isNull);
    expect(standard.boxShadow, isNotEmpty);
  });

  for (final (code, label) in [
    ('ar', 'بناء، جارٍ التحميل'),
    ('en', 'Binaa is loading'),
  ]) {
    testWidgets('semantics label in $code', (tester) async {
      final handle = tester.ensureSemantics();
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpSplash(tester, Locale(code));
      expect(find.bySemanticsLabel(label), findsOneWidget);
      handle.dispose();
    });
  }

  group('system UI', () {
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

    List<Object?> uiModes() => [
      for (final c in calls)
        if (c.method == 'SystemChrome.setEnabledSystemUIMode') c.arguments,
    ];

    testWidgets('phone: portrait and full screen during the splash, then '
        'still portrait (welcome, BK-103) and still full screen (BK-106)', (
      tester,
    ) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await pumpSplash(tester, const Locale('ar'));
      expect(orientations(), [
        ['DeviceOrientation.portraitUp'],
      ]);
      expect(uiModes(), ['SystemUiMode.immersiveSticky']);

      await tester.pump(_total);
      await settle(tester);
      expect(find.byKey(const Key('welcomeScreen')), findsOneWidget);
      // The welcome screen keeps the phone in portrait (D53): the splash
      // gives back its request without freeing the orientation.
      expect(orientations(), isNot(contains(isEmpty)));
      expect(orientations().last, ['DeviceOrientation.portraitUp']);
      // The system bars stay hidden after the splash (BK-106).
      expect(uiModes(), isNot(contains('SystemUiMode.edgeToEdge')));
    });

    testWidgets('tablet: orientation stays free', (tester) async {
      setDevice(tester, _tablet, Orientation.landscape);
      await pumpSplash(tester, const Locale('ar'));
      expect(orientations(), isEmpty);
      expect(uiModes(), ['SystemUiMode.immersiveSticky']);
      await tester.pump(_total);
      await settle(tester);
      expect(orientations(), isEmpty);
      expect(uiModes(), isNot(contains('SystemUiMode.edgeToEdge')));
    });
  });
}
