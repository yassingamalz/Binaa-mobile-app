// BK-132: soft game sounds and a character that moves.
// - Files: every sound exists, is short and far quieter than the voices.
// - Player: a touch on a card, right, not this one, end and new sticker
//   each have their sound; the voice starts after the notes, a pause drops
//   the waiting sentence, without sounds the voice starts at once.
// - Switch: off in low-stimulation mode until switched on there, off with
//   all sound off, per child on the device, in A06 and P05.
// - Character: greets, listens, hops, celebrates; every move ends by
//   itself; still in low-stimulation mode and with animations off.
// Goldens (key frames): flutter test --update-goldens
//   test/bk132_feel_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:binaa_app/src/app/providers.dart';
import 'package:binaa_app/src/choice/child_gender.dart';
import 'package:binaa_app/src/common/game_sounds.dart';
import 'package:binaa_app/src/common/illustrations.dart';
import 'package:binaa_app/src/features/auth/auth_models.dart';
import 'package:binaa_app/src/features/child/child_comfort.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_app/src/features/child/child_data.dart';
import 'package:binaa_app/src/features/child/child_progress.dart';
import 'package:binaa_app/src/features/child/game_sound_setting.dart';
import 'package:binaa_app/src/features/settings/settings_screen.dart';
import 'package:binaa_app/src/play/activity_player_screen.dart';
import 'package:binaa_app/src/play/moving_character.dart';
import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_data/testing.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

const _childRef = '33333333-3333-4333-8333-333333333333';

/// Sounds and sentences in the order they start.
class _Log {
  final List<String> heard = [];
}

class _LoggedSounds implements GameSounds {
  _LoggedSounds(this.log);
  final _Log log;

  @override
  Duration play(GameSound sound, {double volume = 1}) {
    log.heard.add(sound.name);
    return sound.lead;
  }

  @override
  void dispose() {}
}

class _LoggedVoice extends RecordingVoice {
  _LoggedVoice(this.log);
  final _Log log;

  @override
  Future<void> play(String name, Locale locale) {
    log.heard.add('say $name');
    return super.play(name, locale);
  }
}

void _landscape(WidgetTester tester, [String id = 'phone_small']) => setDevice(
  tester,
  testDevices.firstWhere((d) => d.id == id),
  Orientation.landscape,
);

/// A store that starts from [stars].
Future<ChildProgressStore> _progress(int stars) async {
  final store = ChildProgressStore(null);
  await store.save(
    demoChildRefUuid,
    ChildProgress(stars: stars, completed: stars ~/ 3),
  );
  return store;
}

Future<void> _finish(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    if (find.byKey(const Key('completedView')).evaluate().isNotEmpty) return;
    await tester.tap(answerCard(currentOptions(tester).odd));
    await tester.pump();
    await waitFeedback(tester);
    await tester.pump(const Duration(milliseconds: 600));
  }
}

void main() {
  setUpAll(loadTestFonts);

  test('the sound files are short and stay far below the voices', () {
    final report = jsonDecode(
      File('../../design/explorations/2026-12-22_game_sounds/measurements.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final sounds = report['sounds'] as Map<String, dynamic>;
    final quietest =
        (report['voices'] as Map)['quietest'] as Map<String, dynamic>;
    expect(sounds, hasLength(GameSound.values.length));
    for (final sound in GameSound.values) {
      final file = File(sound.assetPath);
      final m = sounds[sound.fileName] as Map<String, dynamic>;
      // The measured file is the one in the app.
      expect(file.lengthSync(), m['bytes'], reason: sound.name);
      expect(m['seconds'], lessThan(2));
      expect(m['peakDb'], lessThan((quietest['peakDb'] as num) - 9));
      expect(
        m['loudest50msDb'],
        lessThan((quietest['loudest50msDb'] as num) - 9),
      );
      expect(sound.lead.inMilliseconds, lessThan((m['seconds'] as num) * 1000));
    }
  });

  group('sounds in a game', () {
    testWidgets('touch, not this one, right: each before its sentence', (
      tester,
    ) async {
      _landscape(tester);
      final log = _Log();
      await pumpPlayer(
        tester,
        const Locale('ar'),
        withVoice: _LoggedVoice(log),
        sounds: _LoggedSounds(log),
      );
      expect(log.heard, isEmpty);
      final options = currentOptions(tester);
      await tester.tap(answerCard(options.members.first));
      await tester.pump();
      // The notes first; the sentence waits for them.
      expect(log.heard, ['touch', 'tryAgain']);
      await tester.pump(GameSound.tryAgain.lead);
      expect(log.heard.last, 'say try_again');
      await tester.pump(tryAgainDuration);
      await tester.pump(const Duration(milliseconds: 200));
      log.heard.clear();
      await tester.tap(answerCard(options.odd));
      await tester.pump();
      await tester.pump(GameSound.match.lead);
      expect(log.heard, ['touch', 'match', 'say praise']);
      await waitFeedback(tester);
    });

    testWidgets('an empty place is silent, so is a card while the praise is '
        'on', (tester) async {
      _landscape(tester);
      final log = _Log();
      await pumpPlayer(tester, const Locale('ar'), sounds: _LoggedSounds(log));
      final card = tester.getRect(answerCard(currentOptions(tester).odd));
      await tester.tapAt(Offset(card.center.dx, card.top - 4));
      expect(log.heard, isEmpty);
      await tester.tap(answerCard(currentOptions(tester).odd));
      await tester.pump();
      log.heard.clear();
      await tester.tapAt(card.center);
      expect(log.heard, isEmpty);
      await waitFeedback(tester);
    });

    testWidgets('a pause drops the waiting sentence; the game goes on', (
      tester,
    ) async {
      _landscape(tester);
      final log = _Log();
      await pumpPlayer(
        tester,
        const Locale('ar'),
        withVoice: _LoggedVoice(log),
        sounds: _LoggedSounds(log),
      );
      await tester.tap(answerCard(currentOptions(tester).odd));
      await tester.pump();
      await tester.tap(find.byKey(const Key('playerPause')));
      await tester.pump(const Duration(seconds: 5));
      expect(log.heard.where((h) => h.startsWith('say')), isEmpty);
      await tester.tap(find.byKey(const Key('playerContinue')));
      await tester.pump();
      expect(find.text('أحسنت!'), findsNothing);
      expect(find.byType(AnswerCard), findsWidgets);
    });

    for (final (stars, sound) in [(3, 'gameEnd'), (27, 'sticker')]) {
      testWidgets('the end from $stars stars: $sound, then the sentence', (
        tester,
      ) async {
        _landscape(tester);
        final log = _Log();
        final store = await _progress(stars);
        await pumpPlayer(
          tester,
          const Locale('ar'),
          withVoice: _LoggedVoice(log),
          sounds: _LoggedSounds(log),
          progress: store,
        );
        await _finish(tester);
        await tester.pump(const Duration(seconds: 1));
        expect(log.heard.sublist(log.heard.length - 2), [
          sound,
          'say activity_done',
        ]);
      });
    }

    testWidgets('without sounds the sentence starts at once', (tester) async {
      _landscape(tester);
      final h = await pumpPlayer(tester, const Locale('ar'));
      await tester.tap(answerCard(currentOptions(tester).odd));
      await tester.pump();
      expect(h.voice.played, contains('praise/ar'));
      await waitFeedback(tester);
    });

    test('a sound that cannot play breaks nothing', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      // No audio device: no player can be made.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('com.ryanheise.just_audio.methods'),
            (call) async => call.method == 'init'
                ? throw PlatformException(code: 'no device')
                : <String, dynamic>{},
          );
      final sounds = JustAudioGameSounds();
      expect(sounds.play(GameSound.touch), Duration.zero);
      expect(sounds.play(GameSound.match), GameSound.match.lead);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      sounds.dispose();
    });
  });

  group('the switch', () {
    ProviderContainer container({
      PlanComfortSettings? comfort,
      ComfortSettings app = const ComfortSettings(),
      LocalCache? cache,
    }) {
      final c = ProviderContainer(
        overrides: [
          optionalCacheProvider.overrideWithValue(cache),
          initialComfortSettingsProvider.overrideWithValue(app),
          childComfortProvider.overrideWithValue(comfort),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('off in low stimulation until switched on there', () {
      const choice = GameSoundChoice();
      expect(choice.isOn(lowStimulation: false), isTrue);
      expect(choice.isOn(lowStimulation: true), isFalse);
      final on = choice.withSwitch(on: true, lowStimulation: true);
      expect(on, const GameSoundChoice(usual: true, calm: true));
      expect(GameSoundChoice.fromJson(jsonDecode(jsonEncode(on))), on);
      expect(GameSoundChoice.fromJson('?'), choice);
    });

    test('demo child: follows A06', () {
      final c = container();
      expect(c.read(gameSoundsOnProvider), isTrue);
      expect(c.read(gameSoundsVolumeProvider), 0.7);
      c
          .read(comfortSettingsProvider.notifier)
          .update(const ComfortSettings(lowStimulation: true));
      expect(c.read(gameSoundsOnProvider), isFalse);
      c
          .read(appGameSoundsProvider.notifier)
          .update(const GameSoundChoice(calm: true));
      expect(c.read(gameSoundsOnProvider), isTrue);
      c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences(soundOn: false));
      expect(c.read(gameSoundsOnProvider), isFalse);
    });

    test('a child: own sound, calm mode and volume count', () {
      bool on(PlanComfortSettings comfort) =>
          container(comfort: comfort).read(gameSoundsOnProvider);
      expect(on(const PlanComfortSettings()), isTrue);
      expect(on(const PlanComfortSettings(soundOn: false)), isFalse);
      expect(on(const PlanComfortSettings(lowStimulation: true)), isFalse);
      expect(
        container(comfort: const PlanComfortSettings(soundVolume: 30))
            .read(gameSoundsVolumeProvider),
        0.3,
      );
    });

    test('the child\'s choice is kept on the device, not sent', () async {
      final db = inMemoryDatabase();
      addTearDown(db.close);
      final cache = LocalCache(db);
      final c = container(cache: cache);
      final provider = childGameSoundsProvider(_childRef);
      await c.read(provider.future);
      c.read(provider.notifier).change(const GameSoundChoice(usual: false));
      await pumpEventQueue();
      expect(await cache.read('game_sounds:$_childRef'), isNotNull);
      final again = container(cache: cache);
      expect(
        await again.read(provider.future),
        const GameSoundChoice(usual: false),
      );
      // Unknown to the server, which refuses keys it does not know.
      expect(
        const PlanComfortSettings().settingsJson().keys,
        isNot(contains('gameSounds')),
      );
    });

    test('SwitchableGameSounds: silent when off, at the volume when on', () {
      final log = _Log();
      var on = false;
      final sounds = SwitchableGameSounds(
        _LoggedSounds(log),
        isOn: () => on,
        volume: () => 0.5,
      );
      expect(sounds.play(GameSound.match), Duration.zero);
      expect(log.heard, isEmpty);
      on = true;
      expect(sounds.play(GameSound.match), GameSound.match.lead);
      expect(log.heard, ['match']);
    });

    Future<ProviderContainer> pumpAdult(
      WidgetTester tester,
      Widget page,
    ) async {
      setDevice(tester, testDevices[1], Orientation.portrait);
      final c = ProviderContainer(
        overrides: [optionalCacheProvider.overrideWithValue(null)],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            theme: BinaaTheme.forMode(BinaaThemeMode.standard),
            locale: const Locale('ar'),
            supportedLocales: binaaSupportedLocales,
            localizationsDelegates: binaaLocalizationsDelegates,
            home: page,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      return c;
    }

    Future<void> flip(WidgetTester tester, String key) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(Key(key)));
      await tester.pump(const Duration(seconds: 1));
    }

    bool shown(WidgetTester tester, String key) =>
        tester.widget<SwitchListTile>(find.byKey(Key(key))).value;

    testWidgets('A06: beside the sound; off with calm mode or all sound off', (
      tester,
    ) async {
      final c = await pumpAdult(
        tester,
        SettingsScreen(onBack: () {}, onSignedOut: () {}),
      );
      expect(shown(tester, 'settingsGameSounds'), isTrue);
      await flip(tester, 'settingsGameSounds');
      expect(c.read(appGameSoundsProvider).usual, isFalse);
      await flip(tester, 'settingsGameSounds');
      await flip(tester, 'settingsLowStimulation');
      expect(shown(tester, 'settingsGameSounds'), isFalse);
      await flip(tester, 'settingsGameSounds');
      expect(c.read(appGameSoundsProvider), const GameSoundChoice(calm: true));
      await flip(tester, 'settingsSound');
      expect(shown(tester, 'settingsGameSounds'), isFalse);
      expect(
        tester
            .widget<SwitchListTile>(find.byKey(const Key('settingsGameSounds')))
            .onChanged,
        isNull,
      );
    });

    testWidgets('P05: the child\'s own switch', (tester) async {
      final c = await pumpAdult(
        tester,
        ChildComfortScreen(
          child: const LinkedChild(
            childRef: 'demo',
            displayName: 'Sami',
            consentGiven: true,
          ),
          onBack: () {},
        ),
      );
      expect(shown(tester, 'comfortGameSounds'), isTrue);
      await flip(tester, 'comfortGameSounds');
      expect(shown(tester, 'comfortGameSounds'), isFalse);
      expect(c.read(childGameSoundsProvider('demo')).value?.usual, isFalse);
      await flip(tester, 'comfortSound');
      expect(
        tester
            .widget<SwitchListTile>(find.byKey(const Key('comfortGameSounds')))
            .onChanged,
        isNull,
      );
    });
  });

  group('the character', () {
    test('every move starts and ends exactly in place', () {
      for (final move in CharacterMove.values) {
        for (final t in [0.0, 1.0]) {
          final m = move.at(t);
          expect(m.lift, closeTo(0, 1e-9), reason: move.name);
          expect(m.turn, closeTo(0, 1e-9), reason: move.name);
          expect(m.stretch, closeTo(0, 1e-9), reason: move.name);
        }
        for (var i = 0; i <= 100; i++) {
          final m = move.at(i / 100);
          // Gentle: never more than 6 % up, 3 degrees or 3 % taller.
          expect(m.lift, inInclusiveRange(0, 0.06), reason: move.name);
          expect(m.turn.abs(), lessThan(0.05), reason: move.name);
          expect(m.stretch, inInclusiveRange(0, 0.03), reason: move.name);
        }
      }
    });

    CharacterMove move(WidgetTester tester) =>
        tester.widget<MovingCharacter>(find.byType(MovingCharacter)).move;
    String pose(WidgetTester tester) => tester
        .widget<BinaaIllustration>(find.byKey(const Key('playerCharacter_boy')))
        .spec
        .fileName;

    testWidgets('greets, listens, hops, celebrates; each move ends', (
      tester,
    ) async {
      _landscape(tester);
      await pumpPlayer(tester, const Locale('ar'), characterMotion: true);
      expect(move(tester), CharacterMove.greet);
      expect(pose(tester), 'boy_wave.png');
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(move(tester), CharacterMove.listen);
      expect(pose(tester), 'boy_listen.png');
      // No endless ticker: this returns.
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
      await tester.tap(answerCard(currentOptions(tester).odd));
      await tester.pump();
      expect(move(tester), CharacterMove.hop);
      await waitFeedback(tester);
      expect(move(tester), CharacterMove.listen);
      await _finish(tester);
      expect(move(tester), CharacterMove.celebrate);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
    });

    for (final (name, mode, animations) in [
      ('low stimulation', BinaaThemeMode.lowStimulation, true),
      ('animations off', BinaaThemeMode.standard, false),
    ]) {
      testWidgets('still: $name', (tester) async {
        _landscape(tester);
        if (!animations) {
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
          );
        }
        await pumpPlayer(
          tester,
          const Locale('ar'),
          mode: mode,
          characterMotion: true,
        );
        expect(
          tester.widget<MovingCharacter>(find.byType(MovingCharacter)).moving,
          isFalse,
        );
        // No greeting that would only flash by.
        expect(pose(tester), 'boy_listen.png');
        final before = tester.getRect(
          find.byKey(const Key('playerCharacter_boy')),
        );
        await tester.tap(answerCard(currentOptions(tester).odd));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          expect(
            tester.getRect(find.byKey(const Key('playerCharacter_boy'))),
            before,
          );
        }
        await waitFeedback(tester);
        await _finish(tester);
        expect(
          tester.widget<MovingCharacter>(find.byType(MovingCharacter)).moving,
          isFalse,
        );
      });
    }

    for (final (code, device, gender) in [
      ('ar', 'phone_small', ChildGender.boy),
      ('en', 'ipad11', ChildGender.girl),
    ]) {
      final suffix = '${code}_${device}_landscape';
      testWidgets('BK-132 key frames $suffix', (tester) async {
        _landscape(tester, device);
        await pumpPlayer(
          tester,
          Locale(code),
          gender: gender,
          characterMotion: true,
        );
        Future<void> shot(String frame) => expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/BK-132_character_${frame}_$suffix.png'),
        );
        await shot('greet');
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(milliseconds: 1600));
        await tester.tap(answerCard(currentOptions(tester).odd));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 325));
        await shot('hop');
        await waitFeedback(tester);
      });
    }
  });
}
