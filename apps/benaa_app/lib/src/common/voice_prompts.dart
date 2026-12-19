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
  Future<void> stop() async {}

  @override
  void dispose() {}
}

/// Plays the prompts with `just_audio`. The player is made on the first
/// prompt. A prompt that cannot play (missing file, no audio device) is
/// skipped silently: the screen works without sound.
class JustAudioVoicePrompts implements VoicePrompts {
  AudioPlayer? _player;

  @override
  Future<void> play(String name, Locale locale) =>
      playAsset(VoicePrompts.assetOf(name, locale));

  @override
  Future<void> playAsset(String assetPath) async {
    try {
      final player = _player ??= AudioPlayer();
      await player.stop();
      await player.setAsset(assetPath);
      await player.play();
    } on Object {
      // Sound is a help, never a requirement.
    }
  }

  @override
  Future<void> stop() async {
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
  Future<void> stop() => inner.stop();

  @override
  void dispose() => inner.dispose();
}

/// The voice prompts of the app; silent unless [BenaaApp] gets a player
/// (the real app does, tests do not).
final voicePromptsProvider = Provider<VoicePrompts>(
  (ref) => const SilentVoicePrompts(),
);
