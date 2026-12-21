// BK-110 (D66 C, D70): the boy / girl choice A-GENDER after
// «تنمية المهارات»: flow, the last choice kept on the device and marked,
// the feminine Arabic sentence and voice on the rotate-phone screen, and
// the layout checks (no overlap, text off the characters, nothing off
// screen, system font 2.0 looks as at the app maximum) on the 5 devices.
import 'package:benaa_app/src/app.dart';
import 'package:benaa_app/src/choice/child_gender.dart';
import 'package:benaa_app/src/common/voice_prompts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

class _FakeVoice implements VoicePrompts {
  final List<String> played = [];

  @override
  Future<void> play(String name, Locale locale) async =>
      played.add('$name/${locale.languageCode}');

  @override
  Future<void> playAsset(String assetPath) async => played.add(assetPath);

  @override
  Future<void> playAssets(List<String> assetPaths) async =>
      played.addAll(assetPaths);

  @override
  Future<void> stop() async {}

  @override
  void dispose() {}
}

final TestDevice _iphone = testDevices.firstWhere((d) => d.id == 'iphone');

Finder _key(String key) => find.byKey(Key(key));

Future<void> _pump(
  WidgetTester tester, {
  required BenaaStartScreen start,
  String code = 'ar',
  ChildGenderStore? store,
  VoicePrompts? voice,
}) async {
  await tester.pumpWidget(
    BenaaApp(
      initialLocale: Locale(code),
      startScreen: start,
      childGenderStore: store ?? MemoryChildGenderStore(),
      voicePrompts: voice,
    ),
  );
  await settle(tester);
}

/// The card of [gender] is marked as the last choice: the badge is in it
/// and screen readers hear it as selected.
bool _marked(WidgetTester tester, String gender) {
  final badge = find.descendant(
    of: _key('choiceCard_$gender'),
    matching: _key('choiceLastMark'),
  );
  final selected = isSemantics(isSelected: true)
      .matches(tester.getSemantics(_key('choiceCard_$gender')), {});
  expect(badge.evaluate().isNotEmpty, selected, reason: gender);
  return selected;
}

void main() {
  setUpAll(loadTestFonts);

  group('flow', () {
    testWidgets('picker → Skill Building opens the choice A-GENDER', (
      tester,
    ) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await _pump(tester, start: BenaaStartScreen.picker);
      await tester.tap(_key('pickerCard_skillBuilding'));
      await settle(tester);
      expect(_key('choiceScreen'), findsOneWidget);
      expect(find.text('من سيلعب اليوم؟'), findsOneWidget);
      expect(find.text('ولد'), findsOneWidget);
      expect(find.text('بنت'), findsOneWidget);
    });

    testWidgets('back button and system back return to the picker', (
      tester,
    ) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await _pump(tester, start: BenaaStartScreen.childChoice);
      await tester.tap(_key('choiceBackButton'));
      await settle(tester);
      expect(_key('pickerScreen'), findsOneWidget);

      await _pump(tester, start: BenaaStartScreen.childChoice, code: 'en');
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(_key('pickerScreen'), findsOneWidget);
    });

    testWidgets('phone in portrait: a card opens A-ROTATE', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await _pump(tester, start: BenaaStartScreen.childChoice);
      await tester.tap(_key('choiceCard_girl'));
      await settle(tester);
      expect(_key('rotatePhoneScreen'), findsOneWidget);
    });

    testWidgets('tablet in landscape: a card opens C01 at once', (
      tester,
    ) async {
      final ipad = testDevices.firstWhere((d) => d.id == 'ipad11');
      setDevice(tester, ipad, Orientation.landscape);
      await _pump(tester, start: BenaaStartScreen.childChoice);
      await tester.tap(_key('choiceCard_boy'));
      await settle(tester);
      expect(_key('childHomeScreen'), findsOneWidget);
      expect(_key('rotatePhoneScreen'), findsNothing);
    });
  });

  group('last choice (D70 "Every time, last marked")', () {
    testWidgets('nothing marked on a new device', (tester) async {
      setDevice(tester, _iphone, Orientation.portrait);
      await _pump(tester, start: BenaaStartScreen.childChoice);
      expect(_marked(tester, 'boy'), isFalse);
      expect(_marked(tester, 'girl'), isFalse);
      expect(_key('choiceLastMark'), findsNothing);
    });

    testWidgets('the stored choice is marked; a tap keeps the new one', (
      tester,
    ) async {
      setDevice(tester, _iphone, Orientation.portrait);
      final store = MemoryChildGenderStore(ChildGender.boy);
      await _pump(tester, start: BenaaStartScreen.childChoice, store: store);
      expect(_marked(tester, 'boy'), isTrue);
      expect(_marked(tester, 'girl'), isFalse);
      expect(_key('choiceLastMark'), findsOneWidget);

      await tester.tap(_key('choiceCard_girl'));
      await settle(tester);
      expect(await store.load(), ChildGender.girl);

      // Back from A-ROTATE: the choice shows the girl marked.
      await tester.tap(_key('rotatePhoneBackButton'));
      await settle(tester);
      expect(_marked(tester, 'girl'), isTrue);
      expect(_marked(tester, 'boy'), isFalse);
    });
  });

  group('rotate phone speaks to the child (D70 "Text and voice")', () {
    for (final (gender, arabic, prompt) in [
      ('boy', 'أدِر الهاتف لنبدأ اللعب', 'rotate_phone'),
      ('girl', 'أديري الهاتف لنبدأ اللعب', 'rotate_phone_girl'),
    ]) {
      testWidgets('$gender: «$arabic» and $prompt', (tester) async {
        setDevice(tester, _iphone, Orientation.portrait);
        final voice = _FakeVoice();
        await _pump(tester, start: BenaaStartScreen.childChoice, voice: voice);
        await tester.tap(_key('choiceCard_$gender'));
        await settle(tester);
        expect(find.text(arabic), findsOneWidget);
        expect(voice.played, ['$prompt/ar']);
      });
    }

    testWidgets('English: the same words for a girl, the girl clip', (
      tester,
    ) async {
      setDevice(tester, _iphone, Orientation.portrait);
      final voice = _FakeVoice();
      await _pump(
        tester,
        start: BenaaStartScreen.childChoice,
        code: 'en',
        voice: voice,
      );
      await tester.tap(_key('choiceCard_girl'));
      await settle(tester);
      expect(find.text('Turn your phone to start playing'), findsOneWidget);
      expect(voice.played, ['rotate_phone_girl/en']);
    });
  });

  group('layout', () {
    for (final device in testDevices) {
      for (final orientation in [
        Orientation.portrait,
        if (device.portraitSize.shortestSide >= 600) Orientation.landscape,
      ]) {
        for (final code in ['ar', 'en']) {
          testWidgets('${device.id} ${orientation.name} $code: no overlap, '
              'word off the character, cards on screen, 48 dp targets', (
            tester,
          ) async {
            setDevice(tester, device, orientation);
            await _pump(
              tester,
              start: BenaaStartScreen.childChoice,
              code: code,
              store: MemoryChildGenderStore(ChildGender.girl),
            );
            expect(tester.takeException(), isNull);
            expect(layoutProblems(tester), isEmpty);
            final screen =
                Offset.zero &
                tester.view.physicalSize / tester.view.devicePixelRatio;
            for (final gender in ['boy', 'girl']) {
              final card = tester.getRect(_key('choiceCard_$gender'));
              expect(screen.intersect(card), card, reason: '$gender card');
              final label = tester.getRect(_key('choiceLabel_$gender'));
              final figure = tester.getRect(_key('deco_choiceFigure_$gender'));
              expect(
                label.overlaps(figure),
                isFalse,
                reason: '$gender: $label over $figure',
              );
              expect(card.height, greaterThanOrEqualTo(48));
            }
            final title = tester.getRect(_key('choiceTitle'));
            final first = tester.getRect(_key('choiceCard_boy'));
            expect(title.bottom, lessThanOrEqualTo(first.top));
          });
        }
      }
    }

    for (final device in testDevices.where(
      (d) => d.id == 'phone_small' || d.id == 'iphone' || d.id == 'ipad11',
    )) {
      for (final code in ['ar', 'en']) {
        testWidgets('${device.id} $code: system font 2.0 looks as at '
            '$benaaMaxTextScale', (tester) async {
          setDevice(tester, device, Orientation.portrait);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          Map<String, Rect> rects() => {
            for (final k in [
              'choiceTitle',
              'choiceCard_boy',
              'choiceCard_girl',
              'choiceLabel_boy',
              'choiceLabel_girl',
            ])
              k: tester.getRect(_key(k)),
          };
          tester.platformDispatcher.textScaleFactorTestValue =
              benaaMaxTextScale;
          await _pump(tester, start: BenaaStartScreen.childChoice, code: code);
          final clamped = rects();
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          await _pump(tester, start: BenaaStartScreen.childChoice, code: code);
          expect(tester.takeException(), isNull);
          expect(layoutProblems(tester), isEmpty);
          expect(rects(), clamped);
        });
      }
    }
  });

  group('device store', () {
    test('unknown stored text reads as no choice', () async {
      final store = MemoryChildGenderStore();
      expect(await store.load(), isNull);
      await store.save(ChildGender.boy);
      expect(await store.load(), ChildGender.boy);
    });
  });
}
