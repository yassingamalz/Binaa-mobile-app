// "Match sounds with pictures" in the app player (BK-056,
// ENG.SOUND_PICTURE, spoken word): when the word plays, the "listen"
// button and the sound switch (A06). Behaviour only, no goldens; the
// activity is built in code (shapes stand in for the pictures) so the
// test does not depend on the bundled content.
import 'dart:math';

import 'package:benaa_app/src/app/providers.dart';
import 'package:benaa_app/src/choice/child_gender.dart';
import 'package:benaa_app/src/common/voice_prompts.dart';
import 'package:benaa_app/src/play/activity_catalog.dart';
import 'package:benaa_app/src/play/activity_player_screen.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_engine_choice/benaa_engine_choice.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump_player.dart';

const _activityId = 'ACT-SOUND_TEST-0001';
const _instr = 'ar/audio/instr/sound_test.mp3';
const _words = ['apple', 'banana', 'orange', 'car'];

LoadedActivity _loaded({bool showTextLabel = false}) {
  final config = ActivityConfig.fromJson({
    'schemaVersion': 1,
    'activityId': _activityId,
    'version': 1,
    'engineId': 'ENG.SOUND_PICTURE',
    'locales': ['ar', 'en'],
    'domain': 'LNG',
    'targetSkills': {'primary': 'LNG.REC', 'secondary': <String>[]},
    'instructions': {
      'ar': {'text': 'instruction', 'audio': _instr},
      'en': {'text': 'instruction'},
    },
    'questionCount': 3,
    'hints': {
      'levels': [1, 2, 3, 4],
      'trigger': {'button': true},
    },
    'engineParams': {
      'soundType': 'spoken_word',
      'optionsCount': 3,
      'showTextLabel': showTextLabel,
    },
    'contentRef': {
      'contentSetId': 'CS-WORDS-99',
      'itemTags': <String, String>{},
    },
  });
  final content = ContentSet.fromJson({
    'contentSetId': 'CS-WORDS-99',
    'version': 1,
    'items': [
      for (var i = 0; i < _words.length; i++)
        {
          'itemId': 'w_${_words[i]}',
          'visual': {
            'kind': 'shape',
            'shape': DrawnShape.values[i].name,
            'color': 'purple',
          },
          'label': 'w_${_words[i]}',
          'tags': {'name': _words[i], 'group': i < 3 ? 'fruit' : 'vehicle'},
          'audio': {
            'ar': 'ar/audio/words/${_words[i]}.mp3',
            'en': 'en/audio/words/${_words[i]}.mp3',
          },
        },
    ],
  });
  ContentStrings strings(ContentLocale l) => ContentStrings(l, {
    'instruction': l == ContentLocale.ar ? 'اسمع واختر' : 'Listen and tap',
    for (final w in _words) 'w_$w': l == ContentLocale.ar ? 'كلمة $w' : w,
  });
  return LoadedActivity(
    config: config,
    content: content,
    strings: {
      ContentLocale.ar: strings(ContentLocale.ar),
      ContentLocale.en: strings(ContentLocale.en),
    },
    preset: const SoundPicturePreset(),
  );
}

Future<(RecordingVoice, ProviderContainer)> _pump(
  WidgetTester tester, {
  Size size = const Size(800, 360),
  bool showTextLabel = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final voice = RecordingVoice();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        childGenderStoreProvider.overrideWithValue(
          MemoryChildGenderStore(ChildGender.boy),
        ),
        voicePromptsProvider.overrideWithValue(voice),
        resultSinkProvider.overrideWithValue(MemoryResultSink()),
        activityProvider(_activityId)
            .overrideWith((ref) async => _loaded(showTextLabel: showTextLabel)),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: BenaaTheme.forMode(BenaaThemeMode.standard),
        locale: const Locale('ar'),
        supportedLocales: benaaSupportedLocales,
        localizationsDelegates: benaaLocalizationsDelegates,
        home: ActivityPlayerScreen(
          activityId: _activityId,
          random: Random(3),
          onExit: () {},
          onNewActivity: () {},
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  final container = ProviderScope.containerOf(
    tester.element(find.byType(ActivityPlayerScreen)),
  );
  return (voice, container);
}

SoundPictureTrial _trial(WidgetTester tester) =>
    tester
            .widget<SoundPicturePlayArea>(find.byType(SoundPicturePlayArea))
            .props
            .trial
        as SoundPictureTrial;

String _wordAudio(SoundPictureTrial t) =>
    '${contentAssetRoot}ar/audio/words/${t.itemId.substring(2)}.mp3';

void main() {
  group('BK-056 behaviour', () {
    testWidgets('instruction then word; the button replays the word; next '
        'trial plays its word; hint 1 plays both', (tester) async {
      final (voice, _) = await _pump(tester);
      final first = _trial(tester);
      expect(voice.played, ['$contentAssetRoot$_instr', _wordAudio(first)]);

      voice.played.clear();
      await tester.tap(find.byKey(const Key('soundPrompt')));
      expect(voice.played, [_wordAudio(first)]);

      voice.played.clear();
      await tester.tap(answerCard(first.answerOptionId));
      await tester.pump();
      await waitFeedback(tester);
      final second = _trial(tester);
      expect(second.itemId, isNot(first.itemId));
      expect(voice.played, ['praise/ar', _wordAudio(second)]);

      voice.played.clear();
      await tester.tap(find.byKey(const Key('playerHint')));
      await tester.pump();
      expect(voice.played, ['$contentAssetRoot$_instr', _wordAudio(second)]);

      voice.played.clear();
      await tester.tap(find.byKey(const Key('promptReplay')));
      expect(voice.played, ['$contentAssetRoot$_instr', _wordAudio(second)]);
    });

    testWidgets('a wrong picture shows the gentle try again', (tester) async {
      final (_, _) = await _pump(tester);
      final t = _trial(tester);
      await tester.tap(answerCard(t.distractors.first.optionId));
      await tester.pump();
      expect(find.byType(FeedbackBanner), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('no word on screen with the sound on (pre-readers)', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.byKey(const Key('soundPromptOn')), findsOneWidget);
      expect(find.byKey(const Key('soundPromptWord')), findsNothing);
    });

    testWidgets('sound off: muted speaker and the word for the adult', (
      tester,
    ) async {
      final (_, container) = await _pump(tester);
      container
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences(soundOn: false));
      await tester.pump();
      final t = _trial(tester);
      expect(find.byKey(const Key('soundPromptOff')), findsOneWidget);
      expect(find.text('كلمة ${t.itemId.substring(2)}'), findsOneWidget);
    });

    for (final (name, size) in [
      ('phone_small landscape', const Size(800, 360)),
      ('ipad13 landscape', const Size(1376, 1032)),
    ]) {
      testWidgets('no overflow, targets ≥ 64 dp: $name', (tester) async {
        await _pump(tester, size: size, showTextLabel: true);
        expect(tester.takeException(), isNull);
        final chip = tester.getSize(find.byKey(const Key('soundPrompt')));
        expect(chip.height, greaterThanOrEqualTo(64));
        for (final o in _trial(tester).options) {
          expect(
            tester.getSize(answerCard(o.optionId)).shortestSide,
            greaterThanOrEqualTo(64),
          );
        }
      });
    }
  });
}
