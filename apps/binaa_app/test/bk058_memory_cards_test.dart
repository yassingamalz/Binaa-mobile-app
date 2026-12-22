// "Memory matching cards" in the app player (BK-058, ENG.MEMORY_CARDS,
// demo activity ACT-MEMORY_SHAPE-0001): behaviour and golden screenshots
// (CLAUDE.md section 6), landscape (D8), board fixed (seed 3).
// - start: 2 languages x 5 devices = 10
// - one card open, pair found, two different cards, hint, answer shown,
//   completed: iphone and ipad11, 2 languages = 24
// - girl, low-stimulation and high-contrast: iphone, 2 languages = 6
// Files in test/goldens/. Regenerate with:
//   flutter test --update-goldens test/bk058_memory_cards_test.dart
import 'package:binaa_app/src/choice/child_gender.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_engine_pairing/binaa_engine_pairing.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

const _activity = 'ACT-MEMORY_SHAPE-0001';
const _bk = 'BK-058';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

/// The board on screen.
MemoryBoard _board(WidgetTester tester) =>
    (tester
                .widget<MemoryCardsPlayArea>(find.byType(MemoryCardsPlayArea))
                .props
                .trial
            as MemoryCardsTrial)
        .board;

/// The pairs left on the board, each as its two cards.
List<List<MemoryCard>> _pairsLeft(WidgetTester tester) {
  final board = _board(tester);
  return [for (final item in board.unfoundItems) board.pairOf(item)];
}

Finder _card(MemoryCard c) => find.byKey(Key('memoryCard_${c.cardId}'));

Future<void> _tapCard(WidgetTester tester, MemoryCard c) async {
  await tester.tap(_card(c));
  await tester.pump();
}

Future<void> _shot(WidgetTester tester, String name) async {
  expect(tester.takeException(), isNull);
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );
}

typedef _Step = Future<void> Function(WidgetTester tester);

final Map<String, _Step> _states = {
  'open': (tester) async {
    await _tapCard(tester, _board(tester).cards.first);
    await tester.pump(const Duration(milliseconds: 400));
  },
  'match': (tester) async {
    final pair = _pairsLeft(tester).first;
    await _tapCard(tester, pair[0]);
    await _tapCard(tester, pair[1]);
    await precacheAll(tester);
  },
  'mismatch': (tester) async {
    final pairs = _pairsLeft(tester);
    await _tapCard(tester, pairs[0][0]);
    await _tapCard(tester, pairs[1][0]);
    await tester.pump(const Duration(milliseconds: 700));
  },
  'hint': (tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('playerHint')));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 600));
  },
  'model': (tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const Key('playerHint')));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 600));
  },
  'completed': (tester) async {
    for (final pair in _pairsLeft(tester)) {
      await _tapCard(tester, pair[0]);
      await _tapCard(tester, pair[1]);
      await waitFeedback(tester);
    }
    await precacheAll(tester);
  },
};

void main() {
  setUpAll(loadTestFonts);

  group(_bk, () {
    testWidgets('instruction text and voice in Arabic', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      final h = await pumpPlayer(
        tester,
        const Locale('ar'),
        activityId: _activity,
      );
      expect(find.text('ابحث عن الأزواج المتطابقة'), findsOneWidget);
      expect(find.byType(MemoryCardsPlayArea), findsOneWidget);
      expect(find.byType(MemoryCardBack), findsNWidgets(8));
      expect(h.voice.played.where((p) => p.startsWith('assets/content/')), [
        'assets/content/ar/audio/instr/instr_memory.mp3',
      ], reason: 'BK-119: spoken once at the start');
    });

    testWidgets('girl reads the feminine form', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      await pumpPlayer(
        tester,
        const Locale('ar'),
        activityId: _activity,
        gender: ChildGender.girl,
      );
      expect(find.text('ابحثي عن الأزواج المتطابقة'), findsOneWidget);
    });

    testWidgets('English text', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      await pumpPlayer(tester, const Locale('en'), activityId: _activity);
      expect(find.text('Find the matching pairs'), findsOneWidget);
    });

    testWidgets('the hint repeats the spoken instruction', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      final h = await pumpPlayer(
        tester,
        const Locale('en'),
        activityId: _activity,
      );
      await tester.tap(find.byKey(const Key('playerHint')));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(
        h.voice.played.where((p) => p.startsWith('assets/content/')),
        // At the start and again with the hint (BK-119).
        List.filled(2, 'assets/content/en/audio/instr/instr_memory.mp3'),
      );
    });

    testWidgets('a wrong pair, then every pair, through to the end screen', (
      tester,
    ) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      final h = await pumpPlayer(
        tester,
        const Locale('ar'),
        activityId: _activity,
      );
      final pairs = _pairsLeft(tester);
      await _tapCard(tester, pairs[0][0]);
      await _tapCard(tester, pairs[1][0]);
      expect(find.byKey(const Key('feedbackTryAgain')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1600));
      // The two cards turn back (a short flip).
      await tester.pump(const Duration(milliseconds: 400));
      // The same two again: "repeat_mismatch".
      await _tapCard(tester, pairs[1][0]);
      await _tapCard(tester, pairs[0][0]);
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(milliseconds: 400));
      for (var i = 0; i < 4; i++) {
        final pair = _pairsLeft(tester).last;
        await _tapCard(tester, pair[0]);
        await _tapCard(tester, pair[1]);
        // After the turn (a short flip in standard mode).
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('answerCorrectBadge')), findsNWidgets(2));
        await waitFeedback(tester);
      }
      expect(find.byKey(const Key('completedView')), findsOneWidget);
      final results = [
        for (final e in h.sink.events)
          if (e.eventType == ResultEventType.trialResult)
            TrialResultPayload.fromJson(e.payload),
      ];
      expect(results, hasLength(4));
      expect(results.first.attempts, 3);
      expect(results.first.errorType, 'repeat_mismatch');
      expect(results.skip(1).map((r) => r.attempts), everyElement(1));
      expect({for (final r in results) r.itemId}, hasLength(4));
      expect(
        h.sink.events.every((e) => e.engineId.value == 'ENG.MEMORY_CARDS'),
        isTrue,
      );
      expect(h.sink.events.last.payload['completed'], isTrue);
      expect(h.sink.events.last.payload['correct'], 4);
    });

    testWidgets('found pairs stay face up on the board', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      await pumpPlayer(tester, const Locale('en'), activityId: _activity);
      final pair = _pairsLeft(tester).first;
      await _tapCard(tester, pair[0]);
      await _tapCard(tester, pair[1]);
      await waitFeedback(tester);
      await tester.pumpAndSettle();
      expect(find.byType(MemoryCardBack), findsNWidgets(6));
      expect(find.byType(AnswerCard), findsNWidgets(2));
      expect(find.byKey(const Key('answerCorrectBadge')), findsNothing);
    });

    for (final device in testDevices) {
      testWidgets('layout fits, cards ≥ 64 dp on ${device.id}', (tester) async {
        setDevice(tester, device, Orientation.landscape);
        await pumpPlayer(tester, const Locale('ar'), activityId: _activity);
        expect(layoutProblems(tester), isEmpty);
        for (final c in _board(tester).cards) {
          expect(
            tester.getSize(_card(c)).shortestSide,
            greaterThanOrEqualTo(64),
          );
        }
      });
    }

    for (final lang in ['ar', 'en']) {
      for (final device in testDevices) {
        final name = '${_bk}_start_${lang}_${device.id}_landscape';
        testWidgets(name, (tester) async {
          setDevice(tester, device, Orientation.landscape);
          await pumpPlayer(tester, Locale(lang), activityId: _activity);
          await _shot(tester, name);
        });
      }
      for (final id in ['iphone', 'ipad11']) {
        for (final entry in _states.entries) {
          final name = '${_bk}_${entry.key}_${lang}_${id}_landscape';
          testWidgets(name, (tester) async {
            setDevice(tester, _device(id), Orientation.landscape);
            await pumpPlayer(tester, Locale(lang), activityId: _activity);
            await entry.value(tester);
            await _shot(tester, name);
          });
        }
      }
      final girl = '${_bk}_start_girl_${lang}_iphone_landscape';
      testWidgets(girl, (tester) async {
        setDevice(tester, _device('iphone'), Orientation.landscape);
        await pumpPlayer(
          tester,
          Locale(lang),
          activityId: _activity,
          gender: ChildGender.girl,
        );
        await _shot(tester, girl);
      });
      for (final (mode, label) in [
        (BinaaThemeMode.lowStimulation, 'low_stim'),
        (BinaaThemeMode.highContrast, 'high_contrast'),
      ]) {
        final name = '${_bk}_mismatch_${label}_${lang}_iphone_landscape';
        testWidgets(name, (tester) async {
          setDevice(tester, _device('iphone'), Orientation.landscape);
          await pumpPlayer(
            tester,
            Locale(lang),
            activityId: _activity,
            mode: mode,
          );
          await _states['mismatch']!(tester);
          await _shot(tester, name);
        });
      }
    }
  });
}
