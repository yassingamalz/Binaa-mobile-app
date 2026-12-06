import 'enums.dart';
import 'internal/json.dart';

/// Minimal child record: table `children` (docs/11 6.2, 11.2).
///
/// `id` is also the pseudonymous `childRef` used in result events (docs/11
/// 10.3). Only the fields docs/11 stores; no legal name, no exact birth date,
/// no diagnosis (docs/11 section 15). Field list
/// [Assumption – pending D7].
///
/// [toString] prints the ID only; [displayName] and [adminNote] never appear
/// in it (NFR-PRIV-04, docs/12 6.6).
final class Child {
  /// Creates a validated child record.
  Child({
    required String id,
    required String centerId,
    required this.displayName,
    this.birthYear,
    this.birthMonth,
    this.contentLocale = ContentLocale.ar,
    this.status = ChildStatus.active,
    this.adminNote,
    String? createdBy,
    required DateTime createdAt,
    DateTime? deactivatedAt,
  }) : id = requireUuid(id, _m, 'id'),
       centerId = requireUuid(centerId, _m, 'center_id'),
       createdBy = optionalUuid(createdBy, _m, 'created_by'),
       createdAt = utc(createdAt),
       deactivatedAt = optionalUtc(deactivatedAt) {
    requireNonBlank(displayName, _m, 'display_name');
    final year = birthYear;
    if (year != null) {
      check(year >= 2000 && year <= 2100, _m, 'birth_year', 'out of range');
    }
    final month = birthMonth;
    if (month != null) {
      check(month >= 1 && month <= 12, _m, 'birth_month', 'out of range');
    }
  }

  /// Parses a `children` row (snake_case keys).
  factory Child.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json, _m);
    return Child(
      id: r.string('id'),
      centerId: r.string('center_id'),
      displayName: r.string('display_name'),
      birthYear: r.optInt('birth_year'),
      birthMonth: r.optInt('birth_month'),
      contentLocale: r.field(
        'content_locale',
        (v) => v == null ? ContentLocale.ar : ContentLocale.fromWire(v),
      ),
      status: r.field(
        'status',
        (v) => v == null ? ChildStatus.active : ChildStatus.fromWire(v),
      ),
      adminNote: r.optString('admin_note'),
      createdBy: r.optString('created_by'),
      createdAt: r.dateTime('created_at'),
      deactivatedAt: r.optDateTime('deactivated_at'),
    );
  }

  static const _m = 'Child';

  /// Random UUID; also the pseudonymous `childRef`.
  final String id;

  /// Tenant.
  final String centerId;

  /// Nickname, not the legal name. Never log it.
  final String displayName;

  /// Birth year (2000–2100), optional.
  final int? birthYear;

  /// Birth month (1–12), optional.
  final int? birthMonth;

  /// Locale of the child's activities.
  final ContentLocale contentLocale;

  /// Record status.
  final ChildStatus status;

  /// Admin-only note (custody or consent exceptions). Never log it.
  final String? adminNote;

  /// Profile that created the record.
  final String? createdBy;

  /// Creation time (UTC).
  final DateTime createdAt;

  /// Deactivation time (UTC), if deactivated.
  final DateTime? deactivatedAt;

  /// The pseudonymous reference used in result events (= [id]).
  String get childRef => id;

  /// Copy with changed non-nullable fields.
  Child copyWith({
    String? displayName,
    ContentLocale? contentLocale,
    ChildStatus? status,
  }) => Child(
    id: id,
    centerId: centerId,
    displayName: displayName ?? this.displayName,
    birthYear: birthYear,
    birthMonth: birthMonth,
    contentLocale: contentLocale ?? this.contentLocale,
    status: status ?? this.status,
    adminNote: adminNote,
    createdBy: createdBy,
    createdAt: createdAt,
    deactivatedAt: deactivatedAt,
  );

  /// JSON form (snake_case column names of `children`).
  Map<String, Object?> toJson() => {
    'id': id,
    'center_id': centerId,
    'display_name': displayName,
    'birth_year': birthYear,
    'birth_month': birthMonth,
    'content_locale': contentLocale.wire,
    'status': status.wire,
    'admin_note': adminNote,
    'created_by': createdBy,
    'created_at': createdAt.toIso8601String(),
    'deactivated_at': deactivatedAt?.toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is Child &&
      other.id == id &&
      other.centerId == centerId &&
      other.displayName == displayName &&
      other.birthYear == birthYear &&
      other.birthMonth == birthMonth &&
      other.contentLocale == contentLocale &&
      other.status == status &&
      other.adminNote == adminNote &&
      other.createdBy == createdBy &&
      other.createdAt == createdAt &&
      other.deactivatedAt == deactivatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    centerId,
    displayName,
    birthYear,
    birthMonth,
    contentLocale,
    status,
    adminNote,
    createdBy,
    createdAt,
    deactivatedAt,
  );

  @override
  String toString() => 'Child(id: $id, <redacted>)';
}

/// Comfort settings a guardian or specialist may change (D33): table
/// `child_comfort_settings` (docs/11 6.2, 11.2).
final class ChildComfortSettings {
  /// Creates validated settings. Defaults are the DDL defaults.
  ChildComfortSettings({
    required String childId,
    required String centerId,
    this.soundOn = true,
    this.soundVolume = 70,
    this.animationOn = true,
    this.lowStimulation = false,
    this.highContrast = false,
    this.rowVersion = 1,
    String? updatedBy,
    required DateTime updatedAt,
  }) : childId = requireUuid(childId, _m, 'child_id'),
       centerId = requireUuid(centerId, _m, 'center_id'),
       updatedBy = optionalUuid(updatedBy, _m, 'updated_by'),
       updatedAt = utc(updatedAt) {
    check(
      soundVolume >= 0 && soundVolume <= 100,
      _m,
      'sound_volume',
      'must be 0–100',
    );
    check(rowVersion >= 1, _m, 'row_version', 'must be at least 1');
  }

  /// Parses a `child_comfort_settings` row.
  factory ChildComfortSettings.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json, _m);
    return ChildComfortSettings(
      childId: r.string('child_id'),
      centerId: r.string('center_id'),
      soundOn: r.boolean('sound_on', defaultValue: true),
      soundVolume: r.optInt('sound_volume', defaultValue: 70)!,
      animationOn: r.boolean('animation_on', defaultValue: true),
      lowStimulation: r.boolean('low_stimulation', defaultValue: false),
      highContrast: r.boolean('high_contrast', defaultValue: false),
      rowVersion: r.optInt('row_version', defaultValue: 1)!,
      updatedBy: r.optString('updated_by'),
      updatedAt: r.dateTime('updated_at'),
    );
  }

  static const _m = 'ChildComfortSettings';

  /// The child (= `childRef`).
  final String childId;

  /// Tenant.
  final String centerId;

  /// Sound on or off.
  final bool soundOn;

  /// Volume 0–100.
  final int soundVolume;

  /// Animations on or off.
  final bool animationOn;

  /// Low-stimulation mode.
  final bool lowStimulation;

  /// High-contrast mode.
  final bool highContrast;

  /// Optimistic-lock version.
  final int rowVersion;

  /// Last editor.
  final String? updatedBy;

  /// Last change (UTC).
  final DateTime updatedAt;

  /// Copy with changed fields.
  ChildComfortSettings copyWith({
    bool? soundOn,
    int? soundVolume,
    bool? animationOn,
    bool? lowStimulation,
    bool? highContrast,
    int? rowVersion,
    DateTime? updatedAt,
  }) => ChildComfortSettings(
    childId: childId,
    centerId: centerId,
    soundOn: soundOn ?? this.soundOn,
    soundVolume: soundVolume ?? this.soundVolume,
    animationOn: animationOn ?? this.animationOn,
    lowStimulation: lowStimulation ?? this.lowStimulation,
    highContrast: highContrast ?? this.highContrast,
    rowVersion: rowVersion ?? this.rowVersion,
    updatedBy: updatedBy,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  /// JSON form (snake_case column names).
  Map<String, Object?> toJson() => {
    'child_id': childId,
    'center_id': centerId,
    'sound_on': soundOn,
    'sound_volume': soundVolume,
    'animation_on': animationOn,
    'low_stimulation': lowStimulation,
    'high_contrast': highContrast,
    'row_version': rowVersion,
    'updated_by': updatedBy,
    'updated_at': updatedAt.toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is ChildComfortSettings &&
      other.childId == childId &&
      other.centerId == centerId &&
      other.soundOn == soundOn &&
      other.soundVolume == soundVolume &&
      other.animationOn == animationOn &&
      other.lowStimulation == lowStimulation &&
      other.highContrast == highContrast &&
      other.rowVersion == rowVersion &&
      other.updatedBy == updatedBy &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    childId,
    centerId,
    soundOn,
    soundVolume,
    animationOn,
    lowStimulation,
    highContrast,
    rowVersion,
    updatedBy,
    updatedAt,
  );

  @override
  String toString() => 'ChildComfortSettings(childId: $childId)';
}

/// Clinical accommodations set by the specialist (D16, D33): table
/// `child_accommodations` (docs/11 11.2). Guardians read only.
///
/// `ignore_repeat_ms` (docs/11 6.2, Later) is not in the DDL and not modelled.
final class ChildAccommodations {
  /// Creates validated accommodations.
  ChildAccommodations({
    required String childId,
    required String centerId,
    this.tapToPlace = false,
    required this.numeralStyle,
    this.reinforcementDensity,
    Map<String, Object?> hintDefaults = const {},
    this.rowVersion = 1,
    String? updatedBy,
    required DateTime updatedAt,
  }) : childId = requireUuid(childId, _m, 'child_id'),
       centerId = requireUuid(centerId, _m, 'center_id'),
       hintDefaults = freezeObject(hintDefaults, _m, 'hint_defaults'),
       updatedBy = optionalUuid(updatedBy, _m, 'updated_by'),
       updatedAt = utc(updatedAt) {
    check(rowVersion >= 1, _m, 'row_version', 'must be at least 1');
  }

  /// Parses a `child_accommodations` row.
  factory ChildAccommodations.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json, _m);
    return ChildAccommodations(
      childId: r.string('child_id'),
      centerId: r.string('center_id'),
      tapToPlace: r.boolean('tap_to_place', defaultValue: false),
      numeralStyle: r.field('numeral_style', NumeralStyle.fromWire),
      reinforcementDensity: r.optString('reinforcement_density'),
      hintDefaults: r.optObject('hint_defaults') ?? const {},
      rowVersion: r.optInt('row_version', defaultValue: 1)!,
      updatedBy: r.optString('updated_by'),
      updatedAt: r.dateTime('updated_at'),
    );
  }

  static const _m = 'ChildAccommodations';

  /// The child.
  final String childId;

  /// Tenant.
  final String centerId;

  /// Tap item then target instead of dragging.
  final bool tapToPlace;

  /// Numeral style (D16).
  final NumeralStyle numeralStyle;

  /// Values set with the clinical owner [Assumption – pending D6].
  final String? reinforcementDensity;

  /// Hint defaults (JSON, unmodifiable).
  final Map<String, Object?> hintDefaults;

  /// Optimistic-lock version.
  final int rowVersion;

  /// Last editor.
  final String? updatedBy;

  /// Last change (UTC).
  final DateTime updatedAt;

  /// JSON form (snake_case column names).
  Map<String, Object?> toJson() => {
    'child_id': childId,
    'center_id': centerId,
    'tap_to_place': tapToPlace,
    'numeral_style': numeralStyle.wire,
    'reinforcement_density': reinforcementDensity,
    'hint_defaults': hintDefaults,
    'row_version': rowVersion,
    'updated_by': updatedBy,
    'updated_at': updatedAt.toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is ChildAccommodations &&
      other.childId == childId &&
      other.centerId == centerId &&
      other.tapToPlace == tapToPlace &&
      other.numeralStyle == numeralStyle &&
      other.reinforcementDensity == reinforcementDensity &&
      jsonEquals(other.hintDefaults, hintDefaults) &&
      other.rowVersion == rowVersion &&
      other.updatedBy == updatedBy &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    childId,
    centerId,
    tapToPlace,
    numeralStyle,
    reinforcementDensity,
    jsonHash(hintDefaults),
    rowVersion,
    updatedBy,
    updatedAt,
  );

  @override
  String toString() => 'ChildAccommodations(childId: $childId)';
}
