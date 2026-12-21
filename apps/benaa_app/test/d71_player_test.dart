// Behaviour of the first game (D71): the activity player C05 with the
// "Find the odd one out" engine and the completed screen C06.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:benaa_app/src/choice/child_gender.dart';
import 'package:benaa_app/src/play/activity_catalog.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

Finder _key(String key) => find.byKey(Key(key));

AnswerCardState _state(WidgetTester tester, String optionId) =>
    tester.widget<AnswerCard>(answerCard(optionId)).state;

Future<void> _answerAll(WidgetTester tester, int count) async {
  for (var i = 0; i < count; i++) {
    await tester.tap(answerCard(currentOptions(tester).odd));
    await waitFeedback(tester);
  }
}

void main() {
  setUpAll(loadTestFonts);

  testWidgets('shows the instruction and plays it', (tester) async {
    setDevice(tester, _device('iphone'), Orientation.landscape);
    final boy = await pumpPlayer(tester, const Locale('ar'));
    expect(find.text('اختر المختلف'), findsOneWidget);
    expect(
      boy.voice.played.first,
      'assets/content/ar/audio/instr/instr_odd_one_out.mp3',
    );
    expect(find.byType(AnswerCard), findsNWidgets(4));
    expect(_key('playerCharacter_boy'), findsOneWidget);
  });

  testWidgets('asks a girl in the feminine', (tester) async {
    setDevice(tester, _device('iphone'), Orientation.landscape);
    final girl = await pumpPlayer(
      tester,
      const Locale('ar'),
      gender: ChildGender.girl,
    );
    expect(find.text('اختاري المختلف'), findsOneWidget);
    expect(
      girl.voice.played.first,
      'assets/content/ar/audio/instr/instr_odd_one_out_girl.mp3',
    );
    expect(_key('playerCharacter_girl'), findsOneWidget);
  });

  testWidgets('a right answer praises, fills a dot and moves on', (
    tester,
  ) async {
    setDevice(tester, _device('iphone'), Orientation.landscape);
    final h = await pumpPlayer(
      tester,
      const Locale('ar'),
      gender: ChildGender.girl,
    );
    final first = currentOptions(tester);
    await tester.tap(answerCard(first.odd));
    await tester.pump();
    expect(_state(tester, first.odd), AnswerCardState.correct);
    expect(_key('feedbackPraise'), findsOneWidget);
    expect(find.text('أحسنتِ!'), findsOneWidget);
    expect(h.voice.played.last, 'praise_girl/ar');
    expect(
      [for (final e in h.sink.events) e.eventType],
      [ResultEventType.activityStarted, ResultEventType.trialResult],
    );
    await waitFeedback(tester);
    expect(_key('feedbackPraise'), findsNothing);
    final dot = tester.widget<AnimatedContainer>(_key('progressDot_0'));
    expect((dot.decoration! as BoxDecoration).color, isNot(Colors.white));
    expect(currentOptions(tester).odd, isNot(first.odd));
  });

  testWidgets('a wrong answer: calm "try again", same question, no penalty', (
    tester,
  ) async {
    setDevice(tester, _device('iphone'), Orientation.landscape);
    final h = await pumpPlayer(tester, const Locale('en'));
    final o = currentOptions(tester);
    await tester.tap(answerCard(o.members.first));
    await tester.pump();
    expect(_state(tester, o.members.first), AnswerCardState.tryAgain);
    expect(_key('feedbackTryAgain'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(h.voice.played.last, 'try_again/en');
    await tester.pump(const Duration(milliseconds: 1600));
    expect(_key('feedbackTryAgain'), findsNothing);
    expect(currentOptions(tester).odd, o.odd);
    await tester.tap(answerCard(o.odd));
    await tester.pump();
    final payload = TrialResultPayload.fromJson(h.sink.events.last.payload);
    expect(payload.attempts, 2);
    expect(payload.errorType, 'chose_member');
    await waitFeedback(tester);
  });

  testWidgets('after the configured wrong attempts the answer is shown', (
    tester,
  ) async {
    setDevice(tester, _device('iphone'), Orientation.landscape);
    final h = await pumpPlayer(tester, const Locale('ar'));
    final o = currentOptions(tester);
    for (var i = 0; i < 3; i++) {
      await tester.tap(answerCard(o.members[i % o.members.length]));
      await tester.pump(const Duration(milliseconds: 1600));
    }
    expect(_state(tester, o.odd), AnswerCardState.modelled);
    await tester.tap(answerCard(o.odd));
    await tester.pump();
    final payload = TrialResultPayload.fromJson(h.sink.events.last.payload);
    expect(payload.outcome, TrialOutcome.modelled);
    expect(payload.assisted, isTrue);
    await waitFeedback(tester);
  });

  testWidgets('the help button: replay, then fade a card', (tester) async {
    setDevice(tester, _device('iphone'), Orientation.landscape);
    final h = await pumpPlayer(tester, const Locale('ar'));
    final o = currentOptions(tester);
    h.voice.played.clear();
    await tester.tap(_key('playerHint'));
    await tester.pump();
    expect(h.voice.played, [
      'assets/content/ar/audio/instr/instr_odd_one_out.mp3',
    ]);
    await tester.tap(_key('playerHint'));
    await tester.pump();
    expect([
      for (final m in o.members) _state(tester, m),
    ], contains(AnswerCardState.dimmed));
    expect(
      h.sink.events.where((e) => e.eventType == ResultEventType.hintShown),
      hasLength(2),
    );
  });

  testWidgets('pause: answers wait; leaving keeps the results so far', (
    tester,
  ) async {
    setDevice(tester, _device('iphone'), Orientation.landscape);
    final h = await pumpPlayer(tester, const Locale('ar'));
    await tester.tap(_key('playerPause'));
    await tester.pump();
    expect(_key('playerPausePanel'), findsOneWidget);
    expect(h.voice.stops, greaterThan(0));
    await tester.tap(_key('playerContinue'));
    await tester.pump();
    expect(_key('playerPausePanel'), findsNothing);
    await tester.tap(answerCard(currentOptions(tester).odd));
    await waitFeedback(tester);
    await tester.tap(_key('playerPause'));
    await tester.pump();
    await tester.tap(_key('playerLeave'));
    await tester.pump();
    expect(h.exits, hasLength(1));
    final end = h.sink.events.last;
    expect(end.eventType, ResultEventType.activityEnded);
    expect(end.payload['completed'], isFalse);
    expect(end.payload['trialsDone'], 1);
  });

  testWidgets('finishing shows C06 with three stars and both buttons', (
    tester,
  ) async {
    setDevice(tester, _device('iphone'), Orientation.landscape);
    final h = await pumpPlayer(tester, const Locale('ar'));
    await _answerAll(tester, 6);
    expect(_key('completedView'), findsOneWidget);
    expect(_key('completedPraise'), findsOneWidget);
    expect(_key('completedCharacter_boy'), findsOneWidget);
    expect(h.voice.played.last, 'activity_done/ar');
    final types = [for (final e in h.sink.events) e.eventType];
    expect(types.first, ResultEventType.activityStarted);
    expect(types.where((t) => t == ResultEventType.trialResult), hasLength(6));
    expect(types.last, ResultEventType.activityEnded);
    expect(h.sink.events.last.payload['completed'], isTrue);
    // Every event is a valid result event of the free-practice demo.
    for (final e in h.sink.events) {
      expect(
        ResultEvent.fromJson(
          jsonDecode(jsonEncode(_json(e))) as Map<String, Object?>,
        ),
        isNotNull,
      );
      expect(e.childRef, demoChildRefUuid);
    }
    await tester.tap(_key('completedNewActivity'));
    await tester.tap(_key('completedBack'));
    expect(h.newActivities, hasLength(1));
    expect(h.exits, hasLength(1));
  });

  for (final device in testDevices) {
    testWidgets('layout fits and cards stay ≥ 64 dp on ${device.id}', (
      tester,
    ) async {
      setDevice(tester, device, Orientation.landscape);
      await pumpPlayer(tester, const Locale('ar'));
      expect(layoutProblems(tester), isEmpty);
      final card = tester.getSize(find.byType(AnswerCard).first);
      expect(card.width, greaterThanOrEqualTo(64));
      final pause = tester.getSize(_key('playerPause'));
      expect(pause.width, greaterThanOrEqualTo(48));
      await _answerAll(tester, 6);
      await precacheAll(tester);
      expect(layoutProblems(tester), isEmpty);
    });
  }

  test(
    'the bundled content is the same as content/ (tool/content/bundle.py)',
    () {
      final source = Directory('../../content');
      final bundle = Directory('assets/content');
      String rel(File f, Directory root) =>
          f.path.substring(root.path.length + 1);
      Map<String, List<int>> files(Directory root) => {
        for (final f in root.listSync(recursive: true).whereType<File>())
          // README and the asset manifest (BK-115) stay out of the app.
          if (!f.path.endsWith('README.md') &&
              !f.path.endsWith('manifest.json'))
            rel(f, root): f.readAsBytesSync(),
      };
      final a = files(source);
      final b = files(bundle);
      expect(b.keys.toSet(), a.keys.toSet());
      for (final k in a.keys) {
        expect(b[k], a[k], reason: k);
      }
    },
  );

  test('every bundled activity loads and passes the engine checks', () async {
    // The real path of the app: activityProvider reads the bundle and
    // resolves the preset through the engine registry (docs/12 §8.4), so
    // engine, schema, skill, parameter and content checks all run.
    final container = ProviderContainer(
      overrides: [
        contentReaderProvider.overrideWithValue(
          (path) async => File('$contentAssetRoot$path').readAsStringSync(),
        ),
      ],
      // A refused activity (gap drafts, below) must fail at once, not retry.
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    final registered = container.read(engineRegistryProvider).engineIds.toSet();
    final ids = [
      for (final f in Directory(
        '${contentAssetRoot}shared/activities',
      ).listSync())
        if (f.path.endsWith('.json'))
          f.uri.pathSegments.last.replaceAll('.json', ''),
    ]..sort();
    expect(ids, containsAll(demoActivityIds));
    for (final id in ids) {
      final engine = EngineId(
        (jsonDecode(
              File('${contentAssetRoot}shared/activities/$id.json')
                  .readAsStringSync(),
            ) as Map<String, Object?>)['engineId']!
            as String,
      );
      if (!registered.contains(engine)) {
        // Gap engine drafts (BK-086) are not in the child app until D29/D6:
        // their activities are refused, never offered.
        expect(gapEngineDraftsInChildApp, isFalse, reason: id);
        await expectLater(
          container.read(activityProvider(id).future),
          throwsA(isA<UnsupportedActivityException>()),
          reason: id,
        );
        continue;
      }
      final loaded = await container.read(activityProvider(id).future);
      expect(loaded.config.activityId.value, id);
      expect(loaded.preset.engineId, loaded.config.engineId, reason: id);
      for (final locale in loaded.config.locales) {
        expect(loaded.strings[locale], isNotNull, reason: '$id $locale');
      }
      final trials = loaded.preset.planTrials(
        loaded.config,
        loaded.content,
        Random(1),
      );
      expect(trials, hasLength(loaded.config.questionCount), reason: id);
      final first = trials.first;
      expect(
        loaded.preset.evaluate(first, loaded.preset.answerOf(first)).correct,
        isTrue,
        reason: '$id: the modelled answer of the first trial is right',
      );
    }
    expect(nextDemoActivity(demoActivityIds.last), demoActivityIds.first);
  });

  test('the app version of the events matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('version: $benaaAppVersion+'));
  });
}

Map<String, Object?> _json(ResultEvent e) => {
  'eventId': e.eventId,
  'eventType': e.eventType.wire,
  'childRef': e.childRef,
  'sessionId': e.sessionId,
  'activityId': e.activityId.value,
  'activityVersion': e.activityVersion,
  'engineId': e.engineId.value,
  'skillIds': {
    'primary': e.skillIds.primary.value,
    'secondary': [for (final s in e.skillIds.secondary) s.value],
  },
  'source': e.source.wire,
  'context': e.context.wire,
  'isFreePractice': e.isFreePractice,
  'deviceTimestamp': e.deviceTime.toIso8601String(),
  'deviceTzOffsetMin': 0,
  'appVersion': e.appVersion,
  'payload': e.payload,
};
