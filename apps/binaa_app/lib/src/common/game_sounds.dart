import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

/// The soft sounds of the games (BK-132): short synthesised tones, far
/// quieter than the voice, made by
/// `design/explorations/2026-12-22_game_sounds/make_sounds.py`.
enum GameSound {
  /// The finger landed on something that answers.
  touch('touch', Duration.zero),

  /// Right answer.
  match('match', Duration(milliseconds: 380)),

  /// Not this one: one neutral tone, never a buzzer.
  tryAgain('try_again', Duration(milliseconds: 260)),

  /// The game is finished.
  gameEnd('game_end', Duration(milliseconds: 900)),

  /// The finished game opened a new sticker.
  sticker('sticker', Duration(milliseconds: 900));

  const GameSound(this.fileName, this.lead);

  final String fileName;

  /// How long a spoken sentence waits after the start of this sound, so
  /// the notes are heard before the words; only the soft end overlaps.
  final Duration lead;

  String get assetPath => 'assets/audio/sfx/$fileName.mp3';
}

/// Plays [GameSound]s beside the voice (`VoicePrompts`), which it never
/// stops or covers.
abstract class GameSounds {
  /// Starts [sound] and returns at once with the time a spoken sentence
  /// should wait: zero when nothing is played. [volume] is 0 – 1.
  Duration play(GameSound sound, {double volume = 1});

  /// Frees the players.
  void dispose();
}

/// No sound (tests, and builds without a player).
class SilentGameSounds implements GameSounds {
  const SilentGameSounds();

  @override
  Duration play(GameSound sound, {double volume = 1}) => Duration.zero;

  @override
  void dispose() {}
}

/// Plays the sounds with `just_audio`, one small player per sound that
/// stays loaded, so a touch is answered at once. The players leave the
/// audio session alone: the voice keeps it. A sound that cannot play
/// (missing file, no audio device) is skipped silently.
class JustAudioGameSounds implements GameSounds {
  final Map<GameSound, Future<AudioPlayer>> _players = {};
  bool _disposed = false;

  @override
  Duration play(GameSound sound, {double volume = 1}) {
    unawaited(_play(sound, volume));
    return sound.lead;
  }

  Future<void> _play(GameSound sound, double volume) async {
    try {
      final player = await (_players[sound] ??= _load(sound));
      if (_disposed) return;
      await player.setVolume(volume);
      await player.seek(Duration.zero);
      // Still sounding from the touch before: it started again just now.
      if (player.playing) return;
      await player.play();
      // Ended: ready for the next time.
      await player.pause();
    } on Object {
      // Sound is an extra, never a requirement: the game goes on.
    }
  }

  Future<AudioPlayer> _load(GameSound sound) async {
    final player = AudioPlayer(
      handleInterruptions: false,
      handleAudioSessionActivation: false,
    );
    await player.setAsset(sound.assetPath);
    return player;
  }

  @override
  void dispose() {
    _disposed = true;
    for (final player in _players.values) {
      player.then((p) => p.dispose()).ignore();
    }
    _players.clear();
  }
}

/// [inner] while [isOn] says so, at the child's [volume]; silent otherwise.
class SwitchableGameSounds implements GameSounds {
  SwitchableGameSounds(this.inner, {required this.isOn, required this.volume});

  final GameSounds inner;
  final bool Function() isOn;

  /// 0 – 1.
  final double Function() volume;

  @override
  Duration play(GameSound sound, {double volume = 1}) => isOn()
      ? inner.play(sound, volume: volume * this.volume())
      : Duration.zero;

  @override
  void dispose() => inner.dispose();
}

/// The game sounds of the app; silent unless [BinaaApp] gets a player (the
/// real app does, tests do not).
final gameSoundsProvider = Provider<GameSounds>(
  (ref) => const SilentGameSounds(),
);
