import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

/// Spoken guidance of the app (BK-109, D64): short sentences recorded as
/// audio files in the app, one per language (D49), in
/// `assets/audio/<language>/<name>.mp3`. Played from the files only: no
/// network, no child data.
abstract class VoicePrompts {
  /// Plays the prompt [name] in the language of [locale]; a prompt that is
  /// still playing stops first.
  Future<void> play(String name, Locale locale);

  /// Plays the audio file at [assetPath] (content audio, D17: e.g. an
  /// activity's instruction); a prompt that is still playing stops first.
  Future<void> playAsset(String assetPath);

  /// Plays the audio files [assetPaths] one after the other, each to its
  /// end (BK-056: the instruction, then the word to find). A prompt that
  /// is still playing stops first; a later prompt or [stop] cuts the rest
  /// of the list. A file that cannot play is skipped.
  Future<void> playAssets(List<String> assetPaths);

  /// Stops the prompt that is playing, if any.
  Future<void> stop();

  /// Frees the player.
  void dispose();

  /// Asset path of the prompt [name] in [locale].
  static String assetOf(String name, Locale locale) =>
      'assets/audio/${locale.languageCode}/$name.mp3';
}

/// No sound (tests, and builds without a player).
class SilentVoicePrompts implements VoicePrompts {
  const SilentVoicePrompts();

  @override
  Future<void> play(String name, Locale locale) async {}

  @override
  Future<void> playAsset(String assetPath) async {}

  @override
  Future<void> playAssets(List<String> assetPaths) async {}

  @override
  Future<void> stop() async {}

  @override
  void dispose() {}
}

/// Plays the prompts with `just_audio`. The player is made on the first
/// prompt. A prompt that cannot play (missing file, no audio device) is
/// skipped silently: the screen works without sound.
class JustAudioVoicePrompts implements VoicePrompts {
  AudioPlayer? _player;

  /// Bumped by every new prompt and by [stop]: a list that is playing
  /// stops when it sees a newer number.
  int _generation = 0;

  @override
  Future<void> play(String name, Locale locale) =>
      playAsset(VoicePrompts.assetOf(name, locale));

  @override
  Future<void> playAsset(String assetPath) => playAssets([assetPath]);

  @override
  Future<void> playAssets(List<String> assetPaths) async {
    final generation = ++_generation;
    for (final path in assetPaths) {
      if (generation != _generation) return;
      try {
        final player = _player ??= AudioPlayer();
        await player.stop();
        if (generation != _generation) return;
        await player.setAsset(path);
        if (generation != _generation) return;
        // Completes when the file has played to its end (or is stopped).
        await player.play();
      } on Object {
        // Sound is a help, never a requirement: skip this file.
      }
    }
  }

  @override
  Future<void> stop() async {
    _generation++;
    try {
      await _player?.stop();
    } on Object {
      // Nothing to stop.
    }
  }

  @override
  void dispose() {
    _player?.dispose();
    _player = null;
  }
}

/// [inner] while [isOn] says so; silent otherwise (sound switch of A06,
/// BK-044).
class SwitchableVoicePrompts implements VoicePrompts {
  SwitchableVoicePrompts(this.inner, {required this.isOn});

  final VoicePrompts inner;
  final bool Function() isOn;

  @override
  Future<void> play(String name, Locale locale) =>
      isOn() ? inner.play(name, locale) : Future<void>.value();

  @override
  Future<void> playAsset(String assetPath) =>
      isOn() ? inner.playAsset(assetPath) : Future<void>.value();

  @override
  Future<void> playAssets(List<String> assetPaths) =>
      isOn() ? inner.playAssets(assetPaths) : Future<void>.value();

  @override
  Future<void> stop() => inner.stop();

  @override
  void dispose() => inner.dispose();
}

/// The voice of one screen. Its [stop] ends only what this screen said: a
/// screen that closes after the next one has started speaking does not cut
/// that voice (BK-145, C66).
class ScreenVoice {
  ScreenVoice(this._voices, this._floor);

  final VoicePrompts _voices;
  final VoiceFloor _floor;

  Future<void> play(String name, Locale locale) {
    _floor._speaker = this;
    return _voices.play(name, locale);
  }

  Future<void> playAsset(String assetPath) {
    _floor._speaker = this;
    return _voices.playAsset(assetPath);
  }

  Future<void> playAssets(List<String> assetPaths) {
    _floor._speaker = this;
    return _voices.playAssets(assetPaths);
  }

  Future<void> stop() async {
    if (identical(_floor._speaker, this)) await _voices.stop();
  }
}

/// Which screen spoke last.
class VoiceFloor {
  ScreenVoice? _speaker;
}

final voiceFloorProvider = Provider<VoiceFloor>((ref) => VoiceFloor());

/// The voice prompts of the app; silent unless [BinaaApp] gets a player
/// (the real app does, tests do not).
final voicePromptsProvider = Provider<VoicePrompts>(
  (ref) => const SilentVoicePrompts(),
);
