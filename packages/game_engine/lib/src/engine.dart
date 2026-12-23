/// Engine contract and registry (docs/12-architecture.md §8.2).
///
/// An engine preset plans the trials of an activity from its config and
/// content, judges a response, and draws the play area of one trial. It
/// never touches storage, the network or the router: the
/// [ActivityRunner] records the outcome and the app shows the screen.
library;

import 'dart:math';

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:material_ui/material_ui.dart';

import 'activity_config.dart';
import 'content_set.dart';
import 'json_reader.dart';
import 'runner.dart';

/// One trial (question) of an activity.
abstract class Trial {
  const Trial();

  /// Content item the trial is about (`trial_result.itemId`).
  String get itemId;
}

/// The engine's judgement of one response.
class TrialResponse {
  const TrialResponse.correct()
    : correct = true,
      errorType = null,
      errorDetail = null;
  const TrialResponse.incorrect(this.errorType, {this.errorDetail})
    : correct = false;

  final bool correct;

  /// Engine-specific error code (catalog §4), e.g. `chose_member`.
  final String? errorType;

  /// Optional content detail of the error, e.g. the emotion of the face
  /// chosen for `confused_with` (`sad`). A content value, never child data.
  final String? errorDetail;
}

/// What the play area of one trial shows and how it answers. Built by the
/// app's player from the runner's state; the preset casts [trial] to its
/// own trial type.
class PlayAreaProps {
  const PlayAreaProps({
    required this.trial,
    required this.phase,
    required this.hintLevel,
    required this.wrongOptionId,
    required this.content,
    required this.strings,
    required this.addressee,
    required this.onChoose,
    required this.targetSize,
    this.assetRoot = '',
    this.easternNumerals = false,
    this.onReplayPrompt,
    this.onShowWords,
    this.soundOn = true,
    this.hold = false,
  });

  /// The trial (the preset's own trial type).
  final Trial trial;
  final RunnerPhase phase;

  /// The question is being said or the game is paused: a demonstration
  /// that runs by itself waits, so the child can listen, then watch
  /// (BK-145).
  final bool hold;

  /// Highest hint level shown in this trial (0 = none; 4 while modelling).
  final int hintLevel;

  /// Option chosen by the last wrong attempt (gentle "try again" cue).
  final String? wrongOptionId;
  final ContentSet content;
  final ContentStrings strings;
  final Addressee addressee;

  /// The child chose [optionId].
  final ValueChanged<String> onChoose;

  /// Preferred size of one child target (D61 phone size, ×1.5 on
  /// tablets); the engine may shrink to fit, never below 64 dp
  /// (CLAUDE.md §9 [Suggestion]).
  final double targetSize;

  /// Folder of the content bundle in the app assets (pictures).
  final String assetRoot;

  /// Numbers drawn by the engine use Eastern Arabic digits (٠–٩): the
  /// child's numeral accommodation (D16, FR-CM-19) in Arabic.
  final bool easternNumerals;

  /// Plays the trial's prompt sound again ([EnginePreset.promptAudio] or
  /// [EnginePreset.promptWords]),
  /// e.g. from the "listen" button of ENG.SOUND_PICTURE; null when the
  /// player has no sound to replay.
  final VoidCallback? onReplayPrompt;

  /// The play area now shows other words of the same trial (another page of
  /// a story): the player reads them, and the replay button repeats them
  /// until the next change. The first words of a trial are
  /// [EnginePreset.promptWords].
  final ValueChanged<List<PromptWord>>? onShowWords;

  /// The app's sound switch (A06). When off, an engine that relies on a
  /// sound shows a visible notice for the adult instead (never a failure
  /// for the child).
  final bool soundOn;

  /// The child's addressee as the `gender` argument of the ARB selects
  /// (`female` or `other`, D70).
  String get genderArg => addressee == Addressee.girl ? 'female' : 'other';
}

/// [value] with Western (0–9) or Eastern Arabic (٠–٩) digits (D16).
String formatNumeral(int value, {required bool eastern}) {
  final text = '$value';
  if (!eastern) return text;
  const digits = '٠١٢٣٤٥٦٧٨٩';
  return text.replaceAllMapped(
    RegExp('[0-9]'),
    (m) => digits[int.parse(m[0]!)],
  );
}

/// A word or question a trial cannot be understood without (U01): most
/// children cannot read it, so it is spoken.
@immutable
class PromptWord {
  const PromptWord(this.textKey, {this.addressee, this.itemAudio = const {}});

  /// Key in the content strings; its recording is declared in
  /// [ActivityConfig.promptAudio].
  final String textKey;

  /// Who the word is about when it is not the child (the face shown by
  /// ENG.EMOTION_FACES: سعيد / سعيدة); null = the child.
  final Addressee? addressee;

  /// Recordings that belong to the content item itself
  /// ([ContentItem.audio]); used when the activity declares none.
  final Map<ContentLocale, String> itemAudio;

  /// File of this word in [config] for [locale], relative to the content
  /// bundle, or null when no recording is declared. The file may still
  /// have to be recorded.
  String? fileIn(
    ActivityConfig config,
    ContentLocale locale,
    Addressee child,
  ) =>
      config.promptAudio[locale]?[textKey]?.fileFor(addressee ?? child) ??
      itemAudio[locale];

  @override
  bool operator ==(Object other) =>
      other is PromptWord &&
      other.textKey == textKey &&
      other.addressee == addressee;

  @override
  int get hashCode => Object.hash(textKey, addressee);
}

/// One engine preset (catalog §4): a family mechanic with its own
/// parameters.
abstract class EnginePreset<T extends Trial> {
  const EnginePreset();

  EngineId get engineId;

  /// Family code, e.g. `F1_CHOICE` (catalog §5.1).
  String get familyId;

  /// Highest activity schema version supported.
  int get maxSchemaVersion => activitySchemaVersion;

  /// Primary skills an activity of this preset may target (catalog §4.1).
  Set<SkillId> get eligibleSkills;

  /// Checks the activity's engine parameters and that the content set can
  /// fill its trials. Throws [ActivityDataException].
  void validate(ActivityConfig config, ContentSet content);

  /// The trials of one play session (random order and options from
  /// [random]).
  List<T> planTrials(ActivityConfig config, ContentSet content, Random random);

  /// Judges the response [optionId] to [trial].
  TrialResponse evaluate(T trial, String optionId);

  /// Option the engine shows when it models the answer (hint level 4).
  String answerOf(T trial);

  /// Sound the player plays at the start of [trial] (after the
  /// instruction on the first one), on hint level 1 and on replay: the
  /// file of [locale], relative to the content bundle
  /// ([ContentItem.audio]), or null when the trial has no sound of its
  /// own (or none in [locale]).
  String? promptAudio(T trial, ContentSet content, ContentLocale locale) =>
      null;

  /// The words [trial] asks with, in the order they are spoken after the
  /// instruction (U01). The player plays the recordings that exist.
  List<PromptWord> promptWords(T trial) => const [];

  /// Every word the trials of [config] may ask with. While one of them has
  /// no recording, a child playing alone is not offered the activity.
  Set<PromptWord> allPromptWords(ActivityConfig config, ContentSet content) =>
      const {};

  /// Draws the play area.
  Widget buildPlayArea(BuildContext context, PlayAreaProps props);
}

/// Thrown when an activity cannot be played on this app version
/// (docs/12 §8.2: it is then not offered).
class UnsupportedActivityException implements Exception {
  UnsupportedActivityException(this.message);
  final String message;

  @override
  String toString() => 'UnsupportedActivityException($message)';
}

/// Maps engine IDs to presets. The app registers the families at start-up.
class EngineRegistry {
  final Map<EngineId, EnginePreset<Trial>> _presets = {};

  void register(EnginePreset<Trial> preset) {
    if (_presets.containsKey(preset.engineId)) {
      throw StateError('engine ${preset.engineId} registered twice');
    }
    _presets[preset.engineId] = preset;
  }

  Iterable<EngineId> get engineIds => _presets.keys;

  /// The preset for [config], after the contract checks of §8.2 and §8.4:
  /// the engine exists, reads the schema version, accepts the primary
  /// skill, and the parameters and content fit.
  EnginePreset<Trial> resolve(ActivityConfig config, ContentSet content) {
    final preset = _presets[config.engineId];
    if (preset == null) {
      throw UnsupportedActivityException('engine ${config.engineId} unknown');
    }
    if (config.schemaVersion > preset.maxSchemaVersion) {
      throw UnsupportedActivityException(
        'schema ${config.schemaVersion} needs a newer app',
      );
    }
    if (!preset.eligibleSkills.contains(config.targetSkills.primary)) {
      throw ActivityDataException(
        'targetSkills.primary',
        '${config.targetSkills.primary} is not eligible for ${preset.engineId}',
      );
    }
    if (content.contentSetId != config.contentRef.contentSetId) {
      throw ActivityDataException(
        'contentRef.contentSetId',
        'content set ${content.contentSetId} does not match',
      );
    }
    preset.validate(config, content);
    return preset;
  }
}
