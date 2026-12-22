/// The switch of the soft game sounds (BK-132): one choice for the usual
/// look and one for low-stimulation mode, where they are off until an adult
/// switches them on.
///
/// The child's choice stays on this device: the server function
/// `set_child_comfort_settings` accepts only the settings it knows, so the
/// switch cannot travel with [PlanComfortSettings] yet.
library;

import 'dart:async';

import 'package:binaa_data/binaa_data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import 'child_data.dart';
import 'child_device_store.dart';

/// Game sounds on or off, normally and in low-stimulation mode.
@immutable
class GameSoundChoice {
  const GameSoundChoice({this.usual = true, this.calm = false});

  factory GameSoundChoice.fromJson(Object? json) => json is! Map
      ? const GameSoundChoice()
      : GameSoundChoice(
          usual: json['usual'] != false,
          calm: json['calm'] == true,
        );

  final bool usual;

  /// In low-stimulation mode: off by default.
  final bool calm;

  bool isOn({required bool lowStimulation}) => lowStimulation ? calm : usual;

  /// This choice with the switch of the current mode at [on].
  GameSoundChoice withSwitch({
    required bool on,
    required bool lowStimulation,
  }) => GameSoundChoice(
    usual: lowStimulation ? usual : on,
    calm: lowStimulation ? on : calm,
  );

  Map<String, Object?> toJson() => {'usual': usual, 'calm': calm};

  @override
  bool operator ==(Object other) =>
      other is GameSoundChoice && other.usual == usual && other.calm == calm;

  @override
  int get hashCode => Object.hash(usual, calm);
}

/// The adult switch of A06 (kept in memory, like the other app
/// preferences there).
final appGameSoundsProvider =
    NotifierProvider<AppGameSoundsController, GameSoundChoice>(
      AppGameSoundsController.new,
    );

class AppGameSoundsController extends Notifier<GameSoundChoice> {
  @override
  GameSoundChoice build() => const GameSoundChoice();

  void update(GameSoundChoice choice) => state = choice;
}

final gameSoundStoreProvider = Provider<ChildDeviceStore<GameSoundChoice>>(
  (ref) => ChildDeviceStore(
    ref.watch(optionalCacheProvider),
    prefix: 'game_sounds',
    fromJson: GameSoundChoice.fromJson,
    toJson: (choice) => choice.toJson(),
  ),
);

/// The switch of one child (P05).
final childGameSoundsProvider =
    AsyncNotifierProvider.family<
      ChildGameSoundsController,
      GameSoundChoice,
      String
    >(ChildGameSoundsController.new);

class ChildGameSoundsController extends AsyncNotifier<GameSoundChoice> {
  ChildGameSoundsController(this.childRef);

  final String childRef;

  @override
  Future<GameSoundChoice> build() async =>
      await ref.watch(gameSoundStoreProvider).load(childRef) ??
      const GameSoundChoice();

  void change(GameSoundChoice choice) {
    // The store answers with this choice from now on, also when the first
    // read is still under way.
    unawaited(ref.read(gameSoundStoreProvider).save(childRef, choice));
    state = AsyncData(choice);
  }
}

/// Game sounds are heard now: all sound is on, and both the adult switch
/// and the child's own switch allow them in the current mode.
final gameSoundsOnProvider = Provider<bool>((ref) {
  if (!ref.watch(effectiveSoundOnProvider)) return false;
  final appCalm = ref.watch(
    comfortSettingsProvider.select((c) => c.lowStimulation),
  );
  if (!ref.watch(appGameSoundsProvider).isOn(lowStimulation: appCalm)) {
    return false;
  }
  final comfort = ref.watch(childComfortProvider);
  // The demo child follows the adult settings only.
  if (comfort == null) return true;
  final childRef = ref.watch(currentChildProvider).childRef;
  final own =
      ref.watch(childGameSoundsProvider(childRef)).value ??
      const GameSoundChoice();
  return own.isOn(lowStimulation: comfort.lowStimulation);
});

/// How loud the game sounds are, 0 – 1: the volume of the child's comfort
/// settings.
final gameSoundsVolumeProvider = Provider<double>(
  (ref) =>
      (ref.watch(childComfortProvider) ?? const PlanComfortSettings())
          .soundVolume /
      100,
);
