// BK-126: the voices say their sentence and nothing else, and are heard to
// the end.
// - Guard: a clip that also says the style instruction of the voice model
//   is far longer than its text. Measured on 2026-12-22: the clips with the
//   spoken instruction took 1.54 – 2.55 s per unit (1 + letters / 10), the
//   clean ones 0.33 – 1.34 s. Feedback clips: 4.5 s against at most 2.4 s.
// - Every feedback sentence the player may ask for exists.
// - The player goes on only when the sentence has ended, or at the limit.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_app/src/play/activity_player_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

const double _mostPerUnit = 1.45;
const double _mostFeedbackSeconds = 3;

/// Seconds of a constant-bitrate MP3 (all clips are).
double mp3Seconds(File file) {
  final b = file.readAsBytesSync();
  var i = 0;
  if (b[0] == 0x49 && b[1] == 0x44 && b[2] == 0x33) {
    i = 10 + (b[6] << 21 | b[7] << 14 | b[8] << 7 | b[9]);
  }
  while (!(b[i] == 0xFF && b[i + 1] & 0xE0 == 0xE0)) {
    i++;
  }
  final mpeg1 = (b[i + 1] >> 3) & 3 == 3;
  final kbps = (mpeg1
      ? [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320]
      : [
          0,
          8,
          16,
          24,
          32,
          40,
          48,
          56,
          64,
          80,
          96,
          112,
          128,
          144,
          160,
        ])[b[i + 2] >> 4];
  return (b.length - i) * 8 / kbps / 1000;
}

/// A voice whose sentences end when the test says so.
class _SlowVoice extends RecordingVoice {
  Completer<void> ending = Completer<void>();

  @override
  Future<void> play(String name, Locale locale) async {
    await super.play(name, locale);
    await ending.future;
  }
}

void main() {
  setUpAll(loadTestFonts);

  test('no instruction clip is longer than its text allows', () {
    var checked = 0;
    for (final f in Directory(
      '${contentAssetRoot}shared/activities',
    ).listSync()) {
      final shared =
          jsonDecode((f as File).readAsStringSync()) as Map<String, dynamic>;
      final instructions = shared['instructions'] as Map<String, dynamic>;
      for (final MapEntry(key: language, :value) in instructions.entries) {
        final texts = jsonDecode(
          File(
            '$contentAssetRoot$language/activities/'
            '${shared['activityId']}.json',
          ).readAsStringSync(),
        ) as Map<String, dynamic>;
        final text = texts['instruction'];
        for (final (key, addressee) in [
          ('audio', 'boy'),
          ('audioGirl', 'girl'),
        ]) {
          final asset = (value as Map<String, dynamic>)[key] as String?;
          if (asset == null) continue;
          final clip = File('$contentAssetRoot$asset');
          if (!clip.existsSync()) continue;
          final said = text is Map
              ? (text[addressee] ?? text['boy']) as String
              : text as String;
          expect(
            mp3Seconds(clip) / (1 + said.length / 10),
            lessThan(_mostPerUnit),
            reason: '$asset may also say the style instruction: «$said»',
          );
          checked++;
        }
      }
    }
    expect(checked, greaterThan(80));
  });

  test('every feedback sentence exists, boy and girl, and is short', () {
    for (final MapEntry(key: name, value: languages)
        in feedbackVoiceVariants.entries) {
      for (final MapEntry(key: language, value: count) in languages.entries) {
        for (var i = 1; i <= count; i++) {
          final base = i == 1 ? name : '${name}_$i';
          for (final file in [base, if (language == 'ar') '${base}_girl']) {
            final clip = File('assets/audio/$language/$file.mp3');
            expect(clip.existsSync(), isTrue, reason: clip.path);
            expect(
              mp3Seconds(clip),
              lessThan(_mostFeedbackSeconds),
              reason: clip.path,
            );
          }
        }
      }
    }
  });

  group('the praise is heard to the end', () {
    Future<_SlowVoice> answer(WidgetTester tester) async {
      setDevice(tester, testDevices.first, Orientation.landscape);
      final voice = _SlowVoice();
      await pumpPlayer(tester, const Locale('ar'), withVoice: voice);
      await tester.tap(answerCard(currentOptions(tester).odd));
      await tester.pump();
      expect(voice.played, contains('praise/ar'));
      expect(find.text('أحسنت!'), findsOneWidget);
      return voice;
    }

    testWidgets('a long sentence keeps the banner; its end goes on', (
      tester,
    ) async {
      final voice = await answer(tester);
      await tester.pump(const Duration(milliseconds: 3000));
      expect(find.text('أحسنت!'), findsOneWidget);
      voice.ending.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('أحسنت!'), findsNothing);
    });

    testWidgets('a sentence that never ends stops at the limit', (
      tester,
    ) async {
      await answer(tester);
      await tester.pump(const Duration(milliseconds: 1900));
      await tester.pump(feedbackVoiceLimit);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('أحسنت!'), findsNothing);
    });
  });
}
