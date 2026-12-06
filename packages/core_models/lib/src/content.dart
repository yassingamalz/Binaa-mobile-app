import 'enums.dart';
import 'ids.dart';
import 'internal/json.dart';

final RegExp _sha256Pattern = RegExp(r'^[0-9a-f]{64}$');

/// A skill of the taxonomy: table `skills` (docs/11 6.5, 11.4; docs/03).
///
/// Names and definitions come from ARB files, not from this row (docs/03
/// section 1).
final class Skill {
  /// Creates a validated skill. [domainCode] must match the domain part of
  /// [id]; a sub-skill's [parentSkillId] must be its parent ID.
  Skill({
    required this.id,
    required this.domainCode,
    this.parentSkillId,
    this.status = SkillStatus.active,
    this.replacedBy,
    required this.displayOrder,
  }) {
    check(
      id.domain == domainCode,
      _m,
      'domain_code',
      'does not match the domain of $id',
    );
    final parent = parentSkillId;
    if (parent != null) {
      check(
        id.parent == parent,
        _m,
        'parent_skill_id',
        '$parent is not the parent of $id',
      );
    }
    check(replacedBy != id, _m, 'replaced_by', 'a skill cannot replace itself');
  }

  /// Parses a `skills` row.
  factory Skill.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json, _m);
    return Skill(
      id: r.field('id', (v) => SkillId(asText(v))),
      domainCode: r.field('domain_code', (v) => DomainCode(asText(v))),
      parentSkillId: r.field(
        'parent_skill_id',
        (v) => v == null ? null : SkillId(asText(v)),
      ),
      status: r.field(
        'status',
        (v) => v == null ? SkillStatus.active : SkillStatus.fromWire(v),
      ),
      replacedBy: r.field(
        'replaced_by',
        (v) => v == null ? null : SkillId(asText(v)),
      ),
      displayOrder: r.integer('display_order'),
    );
  }

  static const _m = 'Skill';

  /// Skill ID, e.g. `COG.MEM`.
  final SkillId id;

  /// Domain, e.g. `COG`.
  final DomainCode domainCode;

  /// Parent skill for a sub-skill.
  final SkillId? parentSkillId;

  /// Active or deprecated.
  final SkillStatus status;

  /// Replacement of a deprecated skill, if any.
  final SkillId? replacedBy;

  /// Display order (not part of the ID).
  final int displayOrder;

  /// JSON form (snake_case column names).
  Map<String, Object?> toJson() => {
    'id': id.value,
    'domain_code': domainCode.value,
    'parent_skill_id': parentSkillId?.value,
    'status': status.wire,
    'replaced_by': replacedBy?.value,
    'display_order': displayOrder,
  };

  @override
  bool operator ==(Object other) =>
      other is Skill &&
      other.id == id &&
      other.domainCode == domainCode &&
      other.parentSkillId == parentSkillId &&
      other.status == status &&
      other.replacedBy == replacedBy &&
      other.displayOrder == displayOrder;

  @override
  int get hashCode => Object.hash(
    id,
    domainCode,
    parentSkillId,
    status,
    replacedBy,
    displayOrder,
  );

  @override
  String toString() => 'Skill($id, ${status.wire})';
}

/// One immutable, published version of an activity: table
/// `activity_versions` (docs/11 6.5, 8.2, 11.4).
///
/// [config] is the locale-neutral activity configuration of docs/04 2.2 as
/// published (D28), kept as unmodifiable JSON. Parsing it into a typed
/// activity config belongs to `game_engine` (docs/12 8.1).
final class ActivityVersion {
  /// Creates a validated activity version.
  ActivityVersion({
    required this.activityId,
    required this.version,
    String? centerId,
    required this.schemaVersion,
    required this.engineId,
    required this.domainCode,
    this.developmentalLevelId,
    this.difficultyLabel,
    required List<ContentLocale> locales,
    this.suitableForHome = true,
    this.contentSetId,
    this.contentSetVersion,
    required Map<String, Object?> config,
    required this.configSha256,
    this.reviewStatus = ReviewStatus.draft,
    this.aiGenerated = false,
    this.authoredByRef,
    String? approvedBy,
    DateTime? approvedAt,
    String? publishedBy,
    DateTime? publishedAt,
  }) : centerId = optionalUuid(centerId, _m, 'center_id'),
       locales = List<ContentLocale>.unmodifiable(locales),
       config = freezeObject(config, _m, 'config'),
       approvedBy = optionalUuid(approvedBy, _m, 'approved_by'),
       approvedAt = optionalUtc(approvedAt),
       publishedBy = optionalUuid(publishedBy, _m, 'published_by'),
       publishedAt = optionalUtc(publishedAt) {
    check(version > 0, _m, 'version', 'must be positive');
    check(locales.isNotEmpty, _m, 'locales', 'at least one locale');
    check(
      locales.toSet().length == locales.length,
      _m,
      'locales',
      'duplicate locale',
    );
    check(
      (contentSetId == null) == (contentSetVersion == null),
      _m,
      'content_set_version',
      'content_set_id and content_set_version go together',
    );
    final csv = contentSetVersion;
    if (csv != null) {
      check(csv > 0, _m, 'content_set_version', 'must be positive');
    }
    check(
      _sha256Pattern.hasMatch(configSha256),
      _m,
      'config_sha256',
      'expected 64 lower-case hex characters',
    );
    check(
      !(reviewStatus == ReviewStatus.approved ||
              reviewStatus == ReviewStatus.published ||
              reviewStatus == ReviewStatus.retired) ||
          (this.approvedBy != null && this.approvedAt != null),
      _m,
      'approved_by',
      'an approved, published or retired version needs approved_by and '
          'approved_at',
    );
    check(
      (reviewStatus != ReviewStatus.published &&
              reviewStatus != ReviewStatus.retired) ||
          this.publishedAt != null,
      _m,
      'published_at',
      'a published or retired version needs published_at (BK-036)',
    );
  }

  /// Parses an `activity_versions` row.
  factory ActivityVersion.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json, _m);
    return ActivityVersion(
      activityId: r.field('activity_id', (v) => ActivityId(asText(v))),
      version: r.integer('version'),
      centerId: r.optString('center_id'),
      schemaVersion: r.integer('schema_version'),
      engineId: r.field('engine_id', (v) => EngineId(asText(v))),
      domainCode: r.field('domain_code', (v) => DomainCode(asText(v))),
      developmentalLevelId: r.optString('developmental_level_id'),
      difficultyLabel: r.optString('difficulty_label'),
      locales: r.field(
        'locales',
        (v) => [for (final l in asList(v)) ContentLocale.fromWire(l)],
      ),
      suitableForHome: r.boolean('suitable_for_home', defaultValue: true),
      contentSetId: r.field(
        'content_set_id',
        (v) => v == null ? null : ContentSetId(asText(v)),
      ),
      contentSetVersion: r.optInt('content_set_version'),
      config: r.object('config'),
      configSha256: r.string('config_sha256'),
      reviewStatus: r.field(
        'review_status',
        (v) => v == null ? ReviewStatus.draft : ReviewStatus.fromWire(v),
      ),
      aiGenerated: r.boolean('ai_generated', defaultValue: false),
      authoredByRef: r.optString('authored_by_ref'),
      approvedBy: r.optString('approved_by'),
      approvedAt: r.optDateTime('approved_at'),
      publishedBy: r.optString('published_by'),
      publishedAt: r.optDateTime('published_at'),
    );
  }

  static const _m = 'ActivityVersion';

  /// Activity identity, e.g. `ACT-MEM-0001`.
  final ActivityId activityId;

  /// Version (> 0). Result events carry it as `activityVersion`.
  final int version;

  /// Tenant; null for the global library.
  final String? centerId;

  /// Config schema version.
  final int schemaVersion;

  /// Engine, e.g. `ENG.MEMORY_CARDS`.
  final EngineId engineId;

  /// Domain of the activity.
  final DomainCode domainCode;

  /// Developmental level, e.g. `COG.MEM:L1` [Assumption – pending D6].
  final String? developmentalLevelId;

  /// Difficulty label, e.g. `D2`.
  final String? difficultyLabel;

  /// Locales the activity exists in (FR-LIB-08).
  final List<ContentLocale> locales;

  /// Whether it may be assigned for home.
  final bool suitableForHome;

  /// Content set used by this version.
  final ContentSetId? contentSetId;

  /// Version of the content set.
  final int? contentSetVersion;

  /// Locale-neutral config JSON (docs/04 2.2), unmodifiable.
  final Map<String, Object?> config;

  /// SHA-256 of the published config.
  final String configSha256;

  /// Review lifecycle status.
  final ReviewStatus reviewStatus;

  /// Whether the content was AI-generated (needs the same approval).
  final bool aiGenerated;

  /// Author reference from the repository commit.
  final String? authoredByRef;

  /// Approver.
  final String? approvedBy;

  /// Approval time (UTC).
  final DateTime? approvedAt;

  /// Publisher.
  final String? publishedBy;

  /// Publication time (UTC).
  final DateTime? publishedAt;

  /// Whether the version is currently published. Under D48 only published
  /// versions can be assigned; the database rule is
  /// `review_status = 'published'` (BK-036).
  bool get isPublished => reviewStatus == ReviewStatus.published;

  /// JSON form (snake_case column names).
  Map<String, Object?> toJson() => {
    'activity_id': activityId.value,
    'version': version,
    'center_id': centerId,
    'schema_version': schemaVersion,
    'engine_id': engineId.value,
    'domain_code': domainCode.value,
    'developmental_level_id': developmentalLevelId,
    'difficulty_label': difficultyLabel,
    'locales': [for (final l in locales) l.wire],
    'suitable_for_home': suitableForHome,
    'content_set_id': contentSetId?.value,
    'content_set_version': contentSetVersion,
    'config': config,
    'config_sha256': configSha256,
    'review_status': reviewStatus.wire,
    'ai_generated': aiGenerated,
    'authored_by_ref': authoredByRef,
    'approved_by': approvedBy,
    'approved_at': approvedAt?.toIso8601String(),
    'published_by': publishedBy,
    'published_at': publishedAt?.toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is ActivityVersion &&
      other.activityId == activityId &&
      other.version == version &&
      other.centerId == centerId &&
      other.schemaVersion == schemaVersion &&
      other.engineId == engineId &&
      other.domainCode == domainCode &&
      other.developmentalLevelId == developmentalLevelId &&
      other.difficultyLabel == difficultyLabel &&
      listEquals(other.locales, locales) &&
      other.suitableForHome == suitableForHome &&
      other.contentSetId == contentSetId &&
      other.contentSetVersion == contentSetVersion &&
      jsonEquals(other.config, config) &&
      other.configSha256 == configSha256 &&
      other.reviewStatus == reviewStatus &&
      other.aiGenerated == aiGenerated &&
      other.authoredByRef == authoredByRef &&
      other.approvedBy == approvedBy &&
      other.approvedAt == approvedAt &&
      other.publishedBy == publishedBy &&
      other.publishedAt == publishedAt;

  @override
  int get hashCode => Object.hashAll([
    activityId,
    version,
    centerId,
    schemaVersion,
    engineId,
    domainCode,
    developmentalLevelId,
    difficultyLabel,
    Object.hashAll(locales),
    suitableForHome,
    contentSetId,
    contentSetVersion,
    jsonHash(config),
    configSha256,
    reviewStatus,
    aiGenerated,
    authoredByRef,
    approvedBy,
    approvedAt,
    publishedBy,
    publishedAt,
  ]);

  @override
  String toString() =>
      'ActivityVersion($activityId v$version, ${reviewStatus.wire})';
}

/// Primary or secondary skill of an activity version: table
/// `activity_version_skills` (docs/11 11.4). Exactly one primary per version
/// is enforced by the database.
final class ActivityVersionSkill {
  /// Creates a validated row.
  ActivityVersionSkill({
    required this.activityId,
    required this.version,
    required this.skillId,
    required this.role,
  }) {
    check(version > 0, _m, 'version', 'must be positive');
  }

  /// Parses an `activity_version_skills` row.
  factory ActivityVersionSkill.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json, _m);
    return ActivityVersionSkill(
      activityId: r.field('activity_id', (v) => ActivityId(asText(v))),
      version: r.integer('version'),
      skillId: r.field('skill_id', (v) => SkillId(asText(v))),
      role: r.field('role', SkillRole.fromWire),
    );
  }

  static const _m = 'ActivityVersionSkill';

  /// Activity.
  final ActivityId activityId;

  /// Activity version.
  final int version;

  /// Skill.
  final SkillId skillId;

  /// Primary or secondary.
  final SkillRole role;

  /// JSON form (snake_case column names).
  Map<String, Object?> toJson() => {
    'activity_id': activityId.value,
    'version': version,
    'skill_id': skillId.value,
    'role': role.wire,
  };

  @override
  bool operator ==(Object other) =>
      other is ActivityVersionSkill &&
      other.activityId == activityId &&
      other.version == version &&
      other.skillId == skillId &&
      other.role == role;

  @override
  int get hashCode => Object.hash(activityId, version, skillId, role);

  @override
  String toString() =>
      'ActivityVersionSkill($activityId v$version, $skillId, ${role.wire})';
}
