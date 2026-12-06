import 'exceptions.dart';

/// Domain code of the skill taxonomy (docs/03-skill-taxonomy.md section 2):
/// three upper-case ASCII letters, e.g. `COG`.
///
/// Matches the `domains.code` check in docs/11-database-model.md 11.4
/// (`^[A-Z]{3}$`). The nine domains of the taxonomy are available as
/// constants; [isKnown] tells whether a code is one of them. A new domain is
/// approved by the clinical owner (D6) and added to the taxonomy first.
final class DomainCode implements Comparable<DomainCode> {
  /// Parses and validates [value]. Throws [ModelValidationException].
  factory DomainCode(String value) {
    if (!pattern.hasMatch(value)) {
      throw ModelValidationException(
        'DomainCode',
        'value',
        'expected three upper-case letters, got "$value"',
      );
    }
    return DomainCode._(value);
  }

  const DomainCode._(this.value);

  /// Returns null instead of throwing for an invalid [value].
  static DomainCode? tryParse(String value) =>
      pattern.hasMatch(value) ? DomainCode._(value) : null;

  /// Validation pattern (docs/11 11.4).
  static final RegExp pattern = RegExp(r'^[A-Z]{3}$');

  /// A – Cognitive skills.
  static const cog = DomainCode._('COG');

  /// B – Attention and concentration.
  static const att = DomainCode._('ATT');

  /// C – Visual perception.
  static const vis = DomainCode._('VIS');

  /// D – Auditory perception.
  static const aud = DomainCode._('AUD');

  /// E – Speech and language.
  static const lng = DomainCode._('LNG');

  /// F – Motor skills.
  static const mot = DomainCode._('MOT');

  /// G – Social and emotional skills.
  static const soc = DomainCode._('SOC');

  /// H – Academic readiness.
  static const aca = DomainCode._('ACA');

  /// I – Daily living skills.
  static const dls = DomainCode._('DLS');

  /// The nine domains of docs/03 section 2, in brief order (display only).
  static const List<DomainCode> known = [
    cog,
    att,
    vis,
    aud,
    lng,
    mot,
    soc,
    aca,
    dls,
  ];

  /// The code, e.g. `COG`.
  final String value;

  /// Whether this code is one of the nine taxonomy domains.
  bool get isKnown => known.contains(this);

  /// JSON form: the plain code.
  String toJson() => value;

  @override
  int compareTo(DomainCode other) => value.compareTo(other.value);

  @override
  bool operator ==(Object other) => other is DomainCode && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}

/// Skill ID of the taxonomy: `DOMAIN.SKILL`, e.g. `COG.MEM`, or a reserved
/// sub-skill `DOMAIN.SKILL.NN`, e.g. `COG.MEM.01` (docs/03 section 2).
///
/// Matches the `skills.id` check in docs/11 11.4:
/// `^[A-Z]{3}\.[A-Z]{3}(\.[0-9]{2})?$`. Whether the ID exists in the
/// `skills` table is checked by the database (foreign key), not here.
final class SkillId implements Comparable<SkillId> {
  /// Parses and validates [value]. Throws [ModelValidationException].
  factory SkillId(String value) {
    if (!pattern.hasMatch(value)) {
      throw ModelValidationException(
        'SkillId',
        'value',
        'expected DOMAIN.SKILL or DOMAIN.SKILL.NN, got "$value"',
      );
    }
    return SkillId._(value);
  }

  const SkillId._(this.value);

  /// Returns null instead of throwing for an invalid [value].
  static SkillId? tryParse(String value) =>
      pattern.hasMatch(value) ? SkillId._(value) : null;

  /// Validation pattern (docs/03 section 2, docs/11 11.4).
  static final RegExp pattern = RegExp(r'^[A-Z]{3}\.[A-Z]{3}(\.[0-9]{2})?$');

  /// The full ID, e.g. `COG.MEM`.
  final String value;

  /// The domain part, e.g. `COG`.
  DomainCode get domain => DomainCode._(value.substring(0, 3));

  /// The three-letter skill code, e.g. `MEM`.
  String get skillCode => value.substring(4, 7);

  /// Whether this is a sub-skill (`COG.MEM.01`).
  bool get isSubSkill => value.length > 7;

  /// The parent skill of a sub-skill (`COG.MEM` for `COG.MEM.01`), else null.
  SkillId? get parent => isSubSkill ? SkillId._(value.substring(0, 7)) : null;

  /// JSON form: the plain ID.
  String toJson() => value;

  @override
  int compareTo(SkillId other) => value.compareTo(other.value);

  @override
  bool operator ==(Object other) => other is SkillId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}

/// Engine ID, e.g. `ENG.MEMORY_CARDS` (docs/04 section 4; docs/11 11.4 check
/// `^ENG\.[A-Z_]+$`).
final class EngineId implements Comparable<EngineId> {
  /// Parses and validates [value]. Throws [ModelValidationException].
  factory EngineId(String value) {
    if (!pattern.hasMatch(value)) {
      throw ModelValidationException(
        'EngineId',
        'value',
        'expected ENG.<NAME>, got "$value"',
      );
    }
    return EngineId._(value);
  }

  const EngineId._(this.value);

  /// Returns null instead of throwing for an invalid [value].
  static EngineId? tryParse(String value) =>
      pattern.hasMatch(value) ? EngineId._(value) : null;

  /// Validation pattern (docs/11 11.4).
  static final RegExp pattern = RegExp(r'^ENG\.[A-Z_]+$');

  /// The ID, e.g. `ENG.MEMORY_CARDS`.
  final String value;

  /// JSON form: the plain ID.
  String toJson() => value;

  @override
  int compareTo(EngineId other) => value.compareTo(other.value);

  @override
  bool operator ==(Object other) => other is EngineId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}

/// Activity ID, e.g. `ACT-MEM-0001`.
///
/// Format `ACT-<ENG>-<nnnn>` from docs/17-content-production.md (IDs row),
/// examples in docs/04 2.10. docs/11 stores it as `text` without a check;
/// this pattern is an [Assumption] based on docs/17.
final class ActivityId implements Comparable<ActivityId> {
  /// Parses and validates [value]. Throws [ModelValidationException].
  factory ActivityId(String value) {
    if (!pattern.hasMatch(value)) {
      throw ModelValidationException(
        'ActivityId',
        'value',
        'expected ACT-<CODE>-<nnnn>, got "$value"',
      );
    }
    return ActivityId._(value);
  }

  const ActivityId._(this.value);

  /// Returns null instead of throwing for an invalid [value].
  static ActivityId? tryParse(String value) =>
      pattern.hasMatch(value) ? ActivityId._(value) : null;

  /// Validation pattern (docs/17).
  static final RegExp pattern = RegExp(r'^ACT-[A-Z0-9_]+-[0-9]{4}$');

  /// The ID, e.g. `ACT-MEM-0001`.
  final String value;

  /// JSON form: the plain ID.
  String toJson() => value;

  @override
  int compareTo(ActivityId other) => value.compareTo(other.value);

  @override
  bool operator ==(Object other) => other is ActivityId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}

/// Content set ID, e.g. `CS-ANIMALS-01` (format `CS-<SET>-<nn>`, docs/17;
/// [Assumption] as docs/11 has no check).
final class ContentSetId implements Comparable<ContentSetId> {
  /// Parses and validates [value]. Throws [ModelValidationException].
  factory ContentSetId(String value) {
    if (!pattern.hasMatch(value)) {
      throw ModelValidationException(
        'ContentSetId',
        'value',
        'expected CS-<SET>-<nn>, got "$value"',
      );
    }
    return ContentSetId._(value);
  }

  const ContentSetId._(this.value);

  /// Returns null instead of throwing for an invalid [value].
  static ContentSetId? tryParse(String value) =>
      pattern.hasMatch(value) ? ContentSetId._(value) : null;

  /// Validation pattern (docs/17).
  static final RegExp pattern = RegExp(r'^CS-[A-Z0-9_]+-[0-9]{2}$');

  /// The ID, e.g. `CS-ANIMALS-01`.
  final String value;

  /// JSON form: the plain ID.
  String toJson() => value;

  @override
  int compareTo(ContentSetId other) => value.compareTo(other.value);

  @override
  bool operator ==(Object other) =>
      other is ContentSetId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}
