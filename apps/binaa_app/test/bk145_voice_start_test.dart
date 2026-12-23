// BK-145 (C66, C68, C70, C103): the question is heard when a game opens
// from the daily session, after a pause and before a demonstration; a game
// waits when the phone is locked or another app is opened.
import 'dart:async';

import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/common/voice_prompts.dart';
import 'package:binaa_app/src/demo/demo_child_profile.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk063_helpers.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

Finder _key(String key) => find.byKey(Key(key));

/// Speaks until [finish] or [stop]; [saying] is what is heard now.
class _SpeakingVoice extends RecordingVoice {
  List<String> saying = const [];
  Completer<void>? _ends;

  @override
  Future<void> playAsset(String assetPath) => playAssets([assetPath]);

  @override
  Future<void> play(String name, Locale locale) => playAssets([name]);

  @override
  Future<void> playAssets(List<String> assetPaths) {
    finish();
    played.addAll(assetPaths);
    saying = assetPaths;
    return (_ends = Completer<void>()).future;
  }

  void finish() {
    saying = const [];
    final ends = _ends;
    _ends = null;
    ends?.complete();
  }

  @override
  Future<void> stop() async {
    stops++;
    finish();
  }
}

void _landscape(WidgetTester tester) {
  tester.view.physicalSize = const Size(852, 393);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void _lifecycle(WidgetTester tester, List<AppLifecycleState> states) {
  for (final s in states) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
}

void main() {
  setUpAll(loadTestFonts);

  test('a closing screen does not cut the voice of the next one', () async {
    final voice = _SpeakingVoice();
    final floor = VoiceFloor();
    final details = ScreenVoice(voice, floor);
    final game = ScreenVoice(voice, floor);
    unawaited(details.playAsset('goal'));
    unawaited(game.playAssets(['question', 'word']));
    await details.stop();
    expect(voice.saying, ['question', 'word']);
    await game.stop();
    expect(voice.saying, isEmpty);
  });

  testWidgets('from the daily session: the game asks its question', (
    tester,
  ) async {
    _landscape(tester);
    final voice = _SpeakingVoice();
    const id = 'ACT-SOUND_WORD-0201';
    await pumpChildApp(
      tester,
      voice: voice,
      location: AppRoute.todayActivities.location(
        childRef: demoChildProfile.childRef,
      ),
    );
    await tester.ensureVisible(_key('todayPlay_$id'));
    await tester.pump();
    await tester.tap(_key('todayPlay_$id'));
    await loadChild(tester);
    expect(voice.saying, hasLength(1), reason: 'the goal is spoken');
    await tester.tap(_key('detailsStart'));
    await loadChild(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(_key('activityDetailsScreen'), findsNothing);
    expect(_key('playerPause'), findsOneWidget);
    expect(voice.saying, hasLength(2), reason: 'instruction and word');
    expect(voice.saying.first, contains('/instr/'));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('after a pause the question is said again', (tester) async {
    _landscape(tester);
    final voice = _SpeakingVoice();
    await pumpPlayer(
      tester,
      const Locale('ar'),
      activityId: 'ACT-SOUND_WORD-0201',
      withVoice: voice,
    );
    final question = voice.saying;
    expect(question, hasLength(2));
    await tester.tap(_key('playerPause'));
    await tester.pump();
    expect(voice.saying, isEmpty);
    await tester.tap(_key('playerContinue'));
    await tester.pump();
    expect(voice.saying, question);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a pause on the praise: the next question is said once', (
    tester,
  ) async {
    _landscape(tester);
    final voice = _SpeakingVoice();
    await pumpPlayer(
      tester,
      const Locale('ar'),
      activityId: 'ACT-SOUND_WORD-0201',
      withVoice: voice,
    );
    final first = voice.saying.last;
    // The cards do not tell which one is right: try them in turn.
    for (var i = 0; i < 3; i++) {
      await tester.tap(_key('answerCard_t0_o$i'));
      await tester.pump();
      if (voice.saying.single.startsWith('praise')) break;
      voice.finish();
      await tester.pump(const Duration(seconds: 2));
    }
    expect(voice.saying.single, startsWith('praise'));
    await tester.tap(_key('playerPause'));
    await tester.pump(const Duration(seconds: 5));
    voice.played.clear();
    await tester.tap(_key('playerContinue'));
    await tester.pump();
    expect(voice.played, hasLength(1));
    expect(voice.played.single, isNot(first));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('watch and repeat: the lights wait for the voice', (
    tester,
  ) async {
    _landscape(tester);
    final voice = _SpeakingVoice();
    await pumpPlayer(
      tester,
      const Locale('ar'),
      activityId: 'ACT-REPEAT_SEQUENCE-0001',
      withVoice: voice,
    );
    bool lit() => tester
        .widgetList<AnswerCard>(find.byType(AnswerCard))
        .any((c) => c.state == AnswerCardState.modelled);
    Future<bool> lights(int tenths) async {
      for (var i = 0; i < tenths; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (lit()) return true;
      }
      return false;
    }

    expect(voice.saying, isNotEmpty);
    expect(await lights(60), isFalse);
    voice.finish();
    expect(await lights(20), isTrue);
    // Nothing runs behind the pause panel.
    await tester.tap(_key('playerPause'));
    await tester.pump();
    expect(await lights(60), isFalse);
    await tester.tap(_key('playerContinue'));
    await tester.pump();
    expect(voice.saying, isNotEmpty);
    expect(await lights(30), isFalse);
    voice.finish();
    expect(await lights(20), isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a voice that never ends does not hold the lights', (
    tester,
  ) async {
    _landscape(tester);
    await pumpPlayer(
      tester,
      const Locale('ar'),
      activityId: 'ACT-REPEAT_SEQUENCE-0001',
      withVoice: _SpeakingVoice(),
    );
    var seen = false;
    for (var i = 0; i < 150 && !seen; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      seen = tester
          .widgetList<AnswerCard>(find.byType(AnswerCard))
          .any((c) => c.state == AnswerCardState.modelled);
    }
    expect(seen, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a locked phone pauses the game and its voice', (tester) async {
    _landscape(tester);
    final voice = _SpeakingVoice();
    await pumpPlayer(tester, const Locale('ar'), withVoice: voice);
    expect(voice.saying, isNotEmpty);
    // Only covered for a moment (a notification): nothing changes.
    _lifecycle(tester, [AppLifecycleState.inactive]);
    await tester.pump();
    expect(_key('playerPausePanel'), findsNothing);
    _lifecycle(tester, [AppLifecycleState.hidden, AppLifecycleState.paused]);
    expect(voice.saying, isEmpty);
    _lifecycle(tester, [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await tester.pump();
    expect(_key('playerPausePanel'), findsOneWidget);
    expect(voice.saying, isEmpty);
    await tester.tap(_key('playerContinue'));
    await tester.pump();
    expect(voice.saying, isNotEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}
