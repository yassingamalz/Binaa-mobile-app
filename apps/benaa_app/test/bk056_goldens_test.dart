// "Match sounds with pictures" (BK-056, ENG.SOUND_PICTURE) with the real
// pictures of CS-OBJECTS-01. No sound-picture activity is bundled until
// the voices are recorded (voices in a later block), so the test serves a
// demo activity and adds word audio paths to the content set in memory.
// Golden screenshots (CLAUDE.md section 6), landscape (D8), seed 3:
// - start: 2 languages x iphone and ipad11 = 4
// - sound off (muted speaker and the word for the adult): 4
// Files in test/goldens/. The goldens are generated on CI (Linux):
//   flutter test --update-goldens test/bk056_goldens_test.dart
// Behaviour only (no goldens):
//   flutter test test/bk056_goldens_test.dart --plain-name "BK-056 demo"
import 'dart:convert';

import 'package:benaa_app/src/app/providers.dart';
import 'package:benaa_app/src/play/activity_player_screen.dart';
import 'package:benaa_engine_choice/benaa_engine_choice.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

const _bk = 'BK-056';
const _id = 'ACT-SOUND_WORD-0000';

/// The bundled files, plus the demo activity and word audio paths.
Future<String> _reader(String path) async {
  switch (path) {
    case 'shared/activities/$_id.json':
      final a = jsonDecode(
        await readBundledContent('shared/activities/ACT-ODD_OBJECT-0001.json'),
      ) as Map<String, Object?>;
      return jsonEncode({
        ...a,
        'activityId': _id,
        'engineId': 'ENG.SOUND_PICTURE',
        'domain': 'LNG',
        'targetSkills': {'primary': 'LNG.REC', 'secondary': <String>[]},
        'engineParams': {
          'soundType': 'spoken_word',
          'optionsCount': 3,
          'distractors': 'same_group',
        },
      });
    case 'ar/activities/$_id.json':
      return jsonEncode({
        'title': 'اسمع واختار',
        'instruction': {'boy': 'اسمع واختار', 'girl': 'اسمعي واختاري'},
      });
    case 'en/activities/$_id.json':
      return jsonEncode({
        'title': 'Listen and pick',
        'instruction': 'Listen and pick',
      });
    case 'shared/content-sets/CS-OBJECTS-01.json':
      final set =
          jsonDecode(await readBundledContent(path)) as Map<String, Object?>;
      return jsonEncode({
        ...set,
        'items': [
          for (final item in set['items']! as List<Object?>)
            {
              ...item! as Map<String, Object?>,
              'audio': {
                for (final l in ['ar', 'en'])
                  l: '$l/audio/words/${(item as Map)['itemId']}.mp3',
              },
            },
        ],
      });
  }
  return readBundledContent(path);
}

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

Future<void> _shot(WidgetTester tester, String name) async {
  expect(tester.takeException(), isNull);
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );
}

Future<void> _soundOff(WidgetTester tester) async {
  ProviderScope.containerOf(tester.element(find.byType(ActivityPlayerScreen)))
      .read(appPreferencesProvider.notifier)
      .update(const AppPreferences(soundOn: false));
  await tester.pump();
  await precacheAll(tester);
}

void main() {
  setUpAll(loadTestFonts);

  group('$_bk demo', () {
    for (final device in testDevices) {
      for (final lang in ['ar', 'en']) {
        testWidgets('the start fits on ${device.id} ($lang)', (tester) async {
          setDevice(tester, device, Orientation.landscape);
          final h = await pumpPlayer(
            tester,
            Locale(lang),
            activityId: _id,
            reader: _reader,
          );
          expect(tester.takeException(), isNull);
          expect(layoutProblems(tester), isEmpty);
          expect(find.byType(SoundPicturePlayArea), findsOneWidget);
          expect(find.byKey(const Key('soundPrompt')), findsOneWidget);
          expect(find.byKey(const Key('itemPlaceholder')), findsNothing);
          // The first word plays after the instruction.
          expect(
            h.voice.played.any((p) => p.contains('/audio/words/')),
            isTrue,
          );
          await _soundOff(tester);
          expect(find.byKey(const Key('soundPromptOff')), findsOneWidget);
          expect(layoutProblems(tester), isEmpty);
        });
      }
    }
  });

  group('$_bk goldens', () {
    for (final lang in ['ar', 'en']) {
      for (final device in ['iphone', 'ipad11']) {
        final start = '${_bk}_sound_word_start_${lang}_${device}_landscape';
        testWidgets(start, (tester) async {
          setDevice(tester, _device(device), Orientation.landscape);
          await pumpPlayer(
            tester,
            Locale(lang),
            activityId: _id,
            reader: _reader,
          );
          await _shot(tester, start);
        });
        final off = '${_bk}_sound_word_sound_off_${lang}_${device}_landscape';
        testWidgets(off, (tester) async {
          setDevice(tester, _device(device), Orientation.landscape);
          await pumpPlayer(
            tester,
            Locale(lang),
            activityId: _id,
            reader: _reader,
          );
          await _soundOff(tester);
          await _shot(tester, off);
        });
      }
    }
  });
}
