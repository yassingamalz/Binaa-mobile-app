/// Activity configuration of docs/04-game-engine-catalog.md §2.2: the
/// locale-neutral JSON of one exercise (D17, D28). No Flutter imports.
library;

import 'package:binaa_core_models/binaa_core_models.dart';

import 'content_set.dart' show Addressee;
import 'json_reader.dart';

/// Highest activity `schemaVersion` this framework reads.
const int activitySchemaVersion = 1;

/// The spoken and written instruction of one locale: a key of the
/// locale's content strings and an audio file of the content bundle.
class Instruction {
  const Instruction({required this.textKey, this.audio, this.audioGirl});

  /// Key in `content/<locale>/strings.json`.
  final String textKey;

  /// Audio file, relative to the content bundle (`ar/audio/…mp3`).
  final String? audio;

  /// Audio addressed to a girl (Arabic verbs change with the gender of
  /// the child, D70); [audio] when null.
  final String? audioGirl;

  factory Instruction.fromJson(JsonFields r) => Instruction(
    textKey: r.string('text'),
    audio: r.optString('audio'),
    audioGirl: r.optString('audioGirl'),
  );
}

/// The recording of one spoken word or question of an activity (U01),
/// relative to the content bundle.
class VoiceClip {
  const VoiceClip({required this.audio, this.audioGirl});

  final String audio;

  /// The feminine form (Arabic, D70); null when the words do not change.
  final String? audioGirl;

  /// The file for [addressee].
  String fileFor(Addressee addressee) =>
      addressee == Addressee.girl ? audioGirl ?? audio : audio;

  factory VoiceClip.fromJson(JsonFields r) =>
      VoiceClip(audio: r.string('audio'), audioGirl: r.optString('audioGirl'));
}

/// How the hint ladder works for this activity (§2.7). The levels and the
/// triggers are set by the specialist; none are built in.
class HintSettings {
  const HintSettings({
    this.levels = const [],
    this.button = false,
    this.afterWrongAttempts,
  });

  /// Hint levels offered, ascending, each 1–4 (§2.7).
  final List<int> levels;

  /// The hint button is shown.
  final bool button;

  /// The next hint comes by itself after this many wrong attempts in a
  /// trial; null = never.
  final int? afterWrongAttempts;

  bool get enabled => levels.isNotEmpty;

  factory HintSettings.fromJson(JsonFields r) {
    final raw = r.list('levels');
    final levels = <int>[];
    for (var i = 0; i < raw.length; i++) {
      final v = raw[i];
      if (v is! int || v < 1 || v > 4) {
        throw ActivityDataException(
          '${r.path('levels')}[$i]',
          'expected a hint level 1–4',
        );
      }
      if (levels.isNotEmpty && v <= levels.last) {
        throw ActivityDataException(
          '${r.path('levels')}[$i]',
          'levels must be ascending without repeats',
        );
      }
      levels.add(v);
    }
    final trigger = r.optObject('trigger');
    return HintSettings(
      levels: List.unmodifiable(levels),
      button: trigger?.boolean('button', defaultValue: false) ?? false,
      afterWrongAttempts: trigger?.optInt('afterWrongAttempts', min: 1),
    );
  }
}

/// Which content set the activity draws its items from.
class ContentRef {
  const ContentRef({required this.contentSetId, this.itemTags = const {}});

  final ContentSetId contentSetId;

  /// Only items whose tags contain all these values are used.
  final Map<String, String> itemTags;

  factory ContentRef.fromJson(JsonFields r) => ContentRef(
    contentSetId: r.field('contentSetId', (v) => ContentSetId(_text(v))),
    itemTags: r.stringMap('itemTags'),
  );
}

/// One parsed and validated activity configuration.
class ActivityConfig {
  ActivityConfig({
    required this.schemaVersion,
    required this.activityId,
    required this.version,
    required this.engineId,
    required this.locales,
    required this.domain,
    required this.targetSkills,
    required this.instructions,
    required this.questionCount,
    required this.hints,
    required this.attemptsBeforeModel,
    required this.engineParams,
    required this.contentRef,
    required this.reviewStatus,
    this.difficulty,
    this.topic,
    this.promptAudio = const {},
  });

  final int schemaVersion;
  final ActivityId activityId;
  final int version;
  final EngineId engineId;
  final List<ContentLocale> locales;
  final DomainCode domain;
  final TargetSkills targetSkills;

  /// Instruction per locale (one entry for each of [locales]).
  final Map<ContentLocale, Instruction> instructions;

  /// Recordings of the words and questions the trials ask with (U01), per
  /// locale and content-string key. A file may still be missing: the
  /// validator lists it and the app then asks for an adult reader.
  final Map<ContentLocale, Map<String, VoiceClip>> promptAudio;

  /// Trials per activity.
  final int questionCount;
  final HintSettings hints;

  /// After this many wrong attempts in a trial the engine shows the answer
  /// and the child taps it (outcome `modelled`); null = never (§2.4).
  final int? attemptsBeforeModel;

  /// Engine-specific parameters, checked by the engine preset.
  final Map<String, Object?> engineParams;
  final ContentRef contentRef;
  final ReviewStatus reviewStatus;

  /// Ordinal difficulty label, e.g. `D1`.
  final String? difficulty;

  /// What the game is about (BK-143), for the topic tiles of a world with
  /// many games; null when it has none or one this app does not know.
  final ActivityTopic? topic;

  /// Parses [json] (one activity file). Throws [ActivityDataException]
  /// with the path of the first wrong field.
  factory ActivityConfig.fromJson(Object? json) {
    final r = JsonFields(json, '');
    final schemaVersion = r.integer('schemaVersion', min: 1);
    if (schemaVersion > activitySchemaVersion) {
      throw r.error(
        'schemaVersion',
        'this app reads schema version $activitySchemaVersion at most',
      );
    }
    final locales = <ContentLocale>[];
    final rawLocales = r.list('locales', minLength: 1);
    for (var i = 0; i < rawLocales.length; i++) {
      final ContentLocale locale;
      try {
        locale = ContentLocale.fromWire(rawLocales[i]);
      } on Object {
        throw ActivityDataException('locales[$i]', 'unknown locale');
      }
      if (locales.contains(locale)) {
        throw ActivityDataException('locales[$i]', 'duplicate locale');
      }
      locales.add(locale);
    }
    final instructionFields = r.object('instructions');
    final instructions = {
      for (final l in locales)
        l: Instruction.fromJson(instructionFields.object(l.wire)),
    };
    final promptFields = r.optObject('promptAudio');
    final promptAudio = <ContentLocale, Map<String, VoiceClip>>{};
    for (final l in locales) {
      final clips = promptFields?.optObject(l.wire);
      if (clips == null) continue;
      promptAudio[l] = Map.unmodifiable({
        for (final key in clips.raw.keys)
          key: VoiceClip.fromJson(clips.object(key)),
      });
    }
    final review = r.optObject('review');
    return ActivityConfig(
      schemaVersion: schemaVersion,
      activityId: r.field('activityId', (v) => ActivityId(_text(v))),
      version: r.integer('version', min: 1),
      engineId: r.field('engineId', (v) => EngineId(_text(v))),
      locales: List.unmodifiable(locales),
      domain: r.field('domain', (v) => DomainCode(_text(v))),
      targetSkills: r.field('targetSkills', (v) {
        return TargetSkills.fromJson(JsonFields(v, 'targetSkills').raw);
      }),
      instructions: Map.unmodifiable(instructions),
      questionCount: r.integer('questionCount', min: 1, max: 50),
      hints: r.has('hints')
          ? HintSettings.fromJson(r.object('hints'))
          : const HintSettings(),
      attemptsBeforeModel: r.optInt('attemptsBeforeModel', min: 1),
      engineParams: Map.unmodifiable(r.object('engineParams').raw),
      contentRef: ContentRef.fromJson(r.object('contentRef')),
      reviewStatus: review == null
          ? ReviewStatus.draft
          : review.field('status', ReviewStatus.fromWire),
      difficulty: r.optString('difficulty'),
      topic: ActivityTopic.tryFromWire(r.optString('topic')),
      promptAudio: Map.unmodifiable(promptAudio),
    );
  }

  /// Skill IDs of the activity, primary first.
  List<SkillId> get skillIds => [
    targetSkills.primary,
    ...targetSkills.secondary,
  ];
}

String _text(Object? v) => v is String ? v : throw 'expected a string';
