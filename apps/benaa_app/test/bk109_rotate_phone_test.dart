// BK-109: the "turn your phone" screen A-ROTATE between the picker A04 and
// Skill Building (D8, D53; look A, D63; voice, D64).
import 'package:benaa_app/src/app.dart';
import 'package:benaa_app/src/common/voice_prompts.dart';
import 'package:benaa_app/src/rotate/rotate_phone_screen.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

/// Records the prompts instead of playing them.
class _FakeVoice implements VoicePrompts {
  final List<String> played = [];
  int stops = 0;

  @override
  Future<void> play(String name, Locale locale) async =>
      played.add('$name/${locale.languageCode}');

  @override
  Future<void> playAsset(String assetPath) async => played.add(assetPath);

  @override
  Future<void> playAssets(List<String> assetPaths) async =>
      played.addAll(assetPaths);

  @override
  Future<void> stop() async => stops++;

  @override
  void dispose() {}
}

final TestDevice _iphone = testDevices.firstWhere((d) => d.id == 'iphone');
final TestDevice _ipad = testDevices.firstWhere((d) => d.id == 'ipad11');

Future<void> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('ar'),
  BenaaStartScreen start = BenaaStartScreen.rotatePhone,
  BenaaThemeMode themeMode = BenaaThemeMode.standard,
  VoicePrompts? voice,
}) async {
  await tester.pumpWidget(
    BenaaApp(
      initialLocale: locale,
      startScreen: start,
      themeMode: themeMode,
      voicePrompts: voice,
    ),
  );
  await tester.pump();
}

Finder _key(String key) => find.byKey(Key(key));

Future<void> _openFromPicker(WidgetTester tester, {VoicePrompts? voice}) async {
  await _pump(tester, start: BenaaStartScreen.picker, voice: voice);
  await settle(tester);
  await tester.tap(_key('pickerCard_skillBuilding'));
  // Boy or girl first (BK-110).
  await chooseChild(tester);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

double _continueOpacity(WidgetTester tester) => tester
    .widget<AnimatedOpacity>(
      find.ancestor(
        of: _key('rotatePhoneContinue'),
        matching: find.byType(AnimatedOpacity),
      ),
    )
    .opacity;

void main() {
  setUpAll(loadTestFonts);

  group('navigation', () {
    testWidgets('phone in portrait: Skill Building opens A-ROTATE, not C01', (
      tester,
    ) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await _openFromPicker(tester);
      expect(_key('rotatePhoneScreen'), findsOneWidget);
      expect(_key('childHomeScreen'), findsNothing);
    });

    testWidgets('turning the phone to landscape opens C01 by itself', (
      tester,
    ) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await _openFromPicker(tester);
      setDevice(tester, _iphone, Orientation.landscape);
      await settle(tester);
      expect(_key('childHomeScreen'), findsOneWidget);
      expect(_key('rotatePhoneScreen'), findsNothing);
    });

    testWidgets('tablet in landscape: C01 at once, A-ROTATE never shown', (
      tester,
    ) async {
      setDevice(tester, _ipad, Orientation.landscape);
      await _pump(tester, start: BenaaStartScreen.picker);
      await settle(tester);
      await tester.tap(_key('pickerCard_skillBuilding'));
      await chooseChild(tester);
      await tester.pump();
      expect(_key('rotatePhoneScreen'), findsNothing);
      await settle(tester);
      expect(_key('childHomeScreen'), findsOneWidget);
    });

    testWidgets('tablet in portrait sees A-ROTATE', (tester) async {
      setDevice(tester, _ipad, Orientation.portrait);
      await _openFromPicker(tester);
      expect(_key('rotatePhoneScreen'), findsOneWidget);
    });

    testWidgets('back button returns to the choice A-GENDER (BK-110)', (
      tester,
    ) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await _openFromPicker(tester);
      await tester.tap(_key('rotatePhoneBackButton'));
      await settle(tester);
      expect(_key('choiceScreen'), findsOneWidget);
      expect(_key('rotatePhoneScreen'), findsNothing);
    });
  });

  group('«Continue» (rotation locked)', () {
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

    testWidgets('hidden for 3 s, then shown', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await _pump(tester);
      expect(_continueOpacity(tester), 0);
      await tester.tap(_key('rotatePhoneContinue'), warnIfMissed: false);
      await tester.pump();
      expect(_key('childHomeScreen'), findsNothing);
      await tester.pump(const Duration(seconds: 3));
      expect(_continueOpacity(tester), 1);
    });

    testWidgets('the screen frees the orientation; «Continue» opens C01, '
        'which asks for landscape', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await _pump(tester);
      expect(orientations().last, isEmpty);
      await tester.pump(const Duration(seconds: 4));
      await tester.tap(_key('rotatePhoneContinue'));
      await tester.pump();
      await tester.pump();
      // The phone turns the app (the test turns the view).
      setDevice(tester, _iphone, Orientation.landscape);
      await settle(tester);
      expect(_key('childHomeScreen'), findsOneWidget);
      expect(orientations().last, [
        'DeviceOrientation.landscapeLeft',
        'DeviceOrientation.landscapeRight',
      ]);
    });
  });

  group('voice (D64)', () {
    testWidgets('spoken once in the app language; a tap on the phone plays '
        'it again; stopped when the screen goes', (tester) async {
      final voice = _FakeVoice();
      setDevice(tester, _iphone, Orientation.portrait);
      await _pump(tester, locale: const Locale('en'), voice: voice);
      expect(voice.played, isEmpty);
      await tester.pump(RotatePhoneScreen.voiceDelay);
      expect(voice.played, ['rotate_phone/en']);
      await tester.pump(const Duration(seconds: 2));
      expect(voice.played, hasLength(1));
      await tester.tap(_key('rotatingPhoneTap'));
      expect(voice.played, ['rotate_phone/en', 'rotate_phone/en']);
      setDevice(tester, _iphone, Orientation.landscape);
      await settle(tester);
      expect(voice.stops, greaterThanOrEqualTo(1));
    });

    testWidgets('Arabic file in Arabic', (tester) async {
      final voice = _FakeVoice();
      setDevice(tester, _iphone, Orientation.portrait);
      await _pump(tester, voice: voice);
      await tester.pump(RotatePhoneScreen.voiceDelay);
      expect(voice.played, ['rotate_phone/ar']);
      expect(
        VoicePrompts.assetOf('rotate_phone', const Locale('ar')),
        'assets/audio/ar/rotate_phone.mp3',
      );
    });

    testWidgets('low stimulation: not spoken by itself, a tap still plays it', (
      tester,
    ) async {
      final voice = _FakeVoice();
      setDevice(tester, _iphone, Orientation.portrait);
      await _pump(
        tester,
        voice: voice,
        themeMode: BenaaThemeMode.lowStimulation,
      );
      await tester.pump(const Duration(seconds: 2));
      expect(voice.played, isEmpty);
      await tester.tap(_key('rotatingPhoneTap'));
      expect(voice.played, ['rotate_phone/ar']);
    });

    testWidgets('a screen that opens in landscape says nothing', (
      tester,
    ) async {
      final voice = _FakeVoice();
      setDevice(tester, _iphone, Orientation.landscape);
      await _pump(tester, voice: voice);
      await settle(tester);
      expect(voice.played, isEmpty);
      expect(_key('childHomeScreen'), findsOneWidget);
    });

    testWidgets('the audio files of both languages are in the app', (
      tester,
    ) async {
      for (final code in ['ar', 'en']) {
        final data = await tester.runAsync(
          () => rootBundle.load(
            VoicePrompts.assetOf('rotate_phone', Locale(code)),
          ),
        );
        expect(data!.lengthInBytes, greaterThan(10000), reason: code);
      }
    });
  });

  group('motion', () {
    double phoneValue(WidgetTester tester) =>
        // ignore: avoid_dynamic_calls
        ((tester
                            .widget<CustomPaint>(
                              find.descendant(
                                of: _key('rotatingPhone'),
                                matching: find.byType(CustomPaint),
                              ),
                            )
                            .painter!
                        as dynamic)
                    .animation
                as Animation<double>)
            .value;

    for (final mode in [
      BenaaThemeMode.standard,
      BenaaThemeMode.lowStimulation,
    ]) {
      testWidgets('${mode.name}: the phone turns', (tester) async {
        setDevice(tester, _iphone, Orientation.portrait);
        await _pump(tester, themeMode: mode);
        final before = phoneValue(tester);
        await tester.pump(const Duration(milliseconds: 700));
        expect(phoneValue(tester), isNot(before));
      });
    }

    testWidgets('low stimulation turns slower', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await _pump(tester);
      await tester.pump(const Duration(milliseconds: 600));
      final standard = phoneValue(tester);
      await _pump(tester, themeMode: BenaaThemeMode.lowStimulation);
      await tester.pump(const Duration(milliseconds: 600));
      expect(phoneValue(tester), lessThan(standard));
    });

    testWidgets('"reduce motion": the phone stands still', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _pump(tester);
      final before = phoneValue(tester);
      await tester.pump(const Duration(milliseconds: 900));
      expect(phoneValue(tester), before);
    });
  });

  // Arabic and English: the same places (as BK-108); nothing overlaps or
  // is cut, at normal and double system text, on the 5 devices.
  const sameKeys = [
    'benaaLogo',
    'rotatingPhone',
    'rotatePhoneMessage',
    'rotatePhoneContinue',
  ];
  for (final device in testDevices) {
    for (final font in const [1.0, 2.0]) {
      testWidgets('${device.id} font $font: same places in Arabic and '
          'English, no overlap', (tester) async {
        setDevice(tester, device, Orientation.portrait);
        tester.platformDispatcher.textScaleFactorTestValue = font;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final places = <String, Map<String, Rect>>{};
        for (final code in ['ar', 'en']) {
          await pumpBenaaApp(
            tester,
            Locale(code),
            startScreen: BenaaStartScreen.rotatePhone,
          );
          expect(tester.takeException(), isNull);
          expect(layoutProblems(tester), isEmpty, reason: code);
          places[code] = {
            for (final k in sameKeys)
              k: k == 'rotatePhoneMessage'
                  ? tester.getRect(
                      find
                          .ancestor(
                            of: _key(k),
                            matching: find.byType(SizedBox),
                          )
                          .first,
                    )
                  : tester.getRect(_key(k)),
          };
          // Touch targets.
          final cont = tester.getSize(_key('rotatePhoneContinue'));
          expect(cont.height, greaterThanOrEqualTo(48));
          final back = tester.getSize(_key('rotatePhoneBackButton'));
          expect(back.height, greaterThanOrEqualTo(48));
          // The logo has the welcome's place (D62).
        }
        for (final k in sameKeys) {
          final ar = places['ar']![k]!;
          final en = places['en']![k]!;
          if (k == 'rotatePhoneContinue') {
            // The button is as wide as its label; its row is the same.
            expect(en.top, closeTo(ar.top, 0.5), reason: k);
            expect(en.center.dx, closeTo(ar.center.dx, 0.5), reason: k);
          } else {
            expect(en.top, closeTo(ar.top, 0.5), reason: k);
            expect(en.height, closeTo(ar.height, 0.5), reason: k);
            expect(en.center.dx, closeTo(ar.center.dx, 0.5), reason: k);
          }
        }
      });
    }
  }

  testWidgets('the logo has the same size and place as on the welcome '
      'screen (D62)', (tester) async {
    setDevice(tester, _iphone, Orientation.portrait);
    await pumpBenaaApp(tester, const Locale('ar'));
    final welcome = tester.getRect(_key('benaaLogo'));
    await pumpBenaaApp(
      tester,
      const Locale('ar'),
      startScreen: BenaaStartScreen.rotatePhone,
    );
    final rotate = tester.getRect(_key('benaaLogo'));
    expect(rotate.top, closeTo(welcome.top, 0.5));
    expect(rotate.height, closeTo(welcome.height, 0.5));
    expect(rotate.center.dx, closeTo(welcome.center.dx, 0.5));
  });
}
