/// What the child app needs to play offline, as pulled from the server by
/// `child_device_plan` (BK-050, FR-SY-01, FR-SY-05; migration
/// `20261219600001_child_device_plan.sql`).
///
/// JSON shapes follow the RPC reply (camelCase). Parsing is tolerant:
/// unknown keys are ignored, missing optional parts get their defaults and
/// a malformed assignment or activity is skipped instead of failing the
/// whole snapshot. No names and no clinical text are part of it
/// (CLAUDE.md section 10).
library;

bool _listEq<T>(List<T>? a, List<T>? b) {
  if (identical(a, b)) return true;
  if (a == null || b == null || a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _mapEq(Map<String, String> a, Map<String, String> b) {
  if (a.length != b.length) return false;
  for (final e in a.entries) {
    if (b[e.key] != e.value) return false;
  }
  return true;
}

bool _deepEq(Object? a, Object? b) {
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final k in a.keys) {
      if (!b.containsKey(k) || !_deepEq(a[k], b[k])) return false;
    }
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_deepEq(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}

Map<String, Object?> _map(Object? v) =>
    v is Map ? {for (final e in v.entries) '${e.key}': e.value} : const {};

int? _int(Object? v) => v is int
    ? v
    : v is num && v == v.truncate()
    ? v.toInt()
    : null;

bool _bool(Object? v, bool fallback) => v is bool ? v : fallback;

List<String> _strings(Object? v) => [
  if (v is List)
    for (final s in v)
      if (s is String) s,
];

/// The child's active plan (`plans.id`, `current_version_no`).
final class PlanRef {
  const PlanRef({required this.id, required this.versionNo});

  final String id;
  final int versionNo;

  /// Null when [json] is not a valid plan reference.
  static PlanRef? tryFromJson(Object? json) {
    final m = _map(json);
    final id = m['id'];
    final no = _int(m['versionNo']);
    if (id is! String || no == null) return null;
    return PlanRef(id: id, versionNo: no);
  }

  Map<String, Object?> toJson() => {'id': id, 'versionNo': versionNo};

  @override
  bool operator ==(Object other) =>
      other is PlanRef && other.id == id && other.versionNo == versionNo;

  @override
  int get hashCode => Object.hash(id, versionNo);
}

/// One active activity assignment of the plan.
final class PlanAssignment {
  const PlanAssignment({
    required this.assignmentId,
    required this.activityId,
    required this.activityVersion,
    required this.place,
    this.days,
    this.frequencyPerWeek,
    this.orderIndex = 0,
    this.status = 'active',
  });

  final String assignmentId;
  final String activityId;
  final int activityVersion;

  /// `home`, `center` or `both`.
  final String place;

  /// ISO weekdays (1 = Monday … 7 = Sunday, as `DateTime.weekday`); null
  /// or empty = every day.
  final List<int>? days;

  final int? frequencyPerWeek;
  final int orderIndex;
  final String status;

  /// Null when [json] lacks a required field.
  static PlanAssignment? tryFromJson(Object? json) {
    final m = _map(json);
    final id = m['assignmentId'];
    final activity = m['activityId'];
    final version = _int(m['activityVersion']);
    final place = m['place'];
    if (id is! String ||
        activity is! String ||
        version == null ||
        place is! String) {
      return null;
    }
    final rawDays = m['days'];
    return PlanAssignment(
      assignmentId: id,
      activityId: activity,
      activityVersion: version,
      place: place,
      days: rawDays is List
          ? [
              for (final d in rawDays)
                if (_int(d) case final n? when n >= 1 && n <= 7) n,
            ]
          : null,
      frequencyPerWeek: _int(m['frequencyPerWeek']),
      orderIndex: _int(m['orderIndex']) ?? 0,
      status: m['status'] is String ? m['status']! as String : 'active',
    );
  }

  Map<String, Object?> toJson() => {
    'assignmentId': assignmentId,
    'activityId': activityId,
    'activityVersion': activityVersion,
    'place': place,
    'days': days,
    'frequencyPerWeek': frequencyPerWeek,
    'orderIndex': orderIndex,
    'status': status,
  };

  /// True when the assignment is scheduled on [localDay] (its weekday).
  bool isDueOn(DateTime localDay) {
    final d = days;
    return d == null || d.isEmpty || d.contains(localDay.weekday);
  }

  /// True when it may be played in [context]: `home` → place home|both,
  /// `center_session` → place center|both.
  bool playableIn(String context) => switch (context) {
    'home' => place == 'home' || place == 'both',
    'center_session' => place == 'center' || place == 'both',
    _ => false,
  };

  @override
  bool operator ==(Object other) =>
      other is PlanAssignment &&
      other.assignmentId == assignmentId &&
      other.activityId == activityId &&
      other.activityVersion == activityVersion &&
      other.place == place &&
      _listEq(other.days, days) &&
      other.frequencyPerWeek == frequencyPerWeek &&
      other.orderIndex == orderIndex &&
      other.status == status;

  @override
  int get hashCode => Object.hash(
    assignmentId,
    activityId,
    activityVersion,
    place,
    days == null ? null : Object.hashAll(days!),
    frequencyPerWeek,
    orderIndex,
    status,
  );
}

/// A published (or retired) activity version referenced by an assignment.
final class ActivityVersionRecord {
  const ActivityVersionRecord({
    required this.activityId,
    required this.version,
    required this.engineId,
    required this.domainCode,
    this.locales = const [],
    this.config = const {},
    this.contentSetId,
    this.contentSetVersion,
    this.reviewStatus = 'published',
  });

  final String activityId;
  final int version;
  final String engineId;
  final String domainCode;
  final List<String> locales;

  /// The engine configuration (JSON object, data-driven engines).
  final Map<String, Object?> config;
  final String? contentSetId;
  final int? contentSetVersion;
  final String reviewStatus;

  /// Null when [json] lacks a required field.
  static ActivityVersionRecord? tryFromJson(Object? json) {
    final m = _map(json);
    final id = m['activityId'];
    final version = _int(m['version']);
    final engine = m['engineId'];
    final domain = m['domainCode'];
    if (id is! String ||
        version == null ||
        engine is! String ||
        domain is! String) {
      return null;
    }
    final set = m['contentSetId'];
    final status = m['reviewStatus'];
    return ActivityVersionRecord(
      activityId: id,
      version: version,
      engineId: engine,
      domainCode: domain,
      locales: _strings(m['locales']),
      config: _map(m['config']),
      contentSetId: set is String ? set : null,
      contentSetVersion: _int(m['contentSetVersion']),
      reviewStatus: status is String ? status : 'published',
    );
  }

  Map<String, Object?> toJson() => {
    'activityId': activityId,
    'version': version,
    'engineId': engineId,
    'domainCode': domainCode,
    'locales': locales,
    'config': config,
    'contentSetId': contentSetId,
    'contentSetVersion': contentSetVersion,
    'reviewStatus': reviewStatus,
  };

  @override
  bool operator ==(Object other) =>
      other is ActivityVersionRecord &&
      other.activityId == activityId &&
      other.version == version &&
      other.engineId == engineId &&
      other.domainCode == domainCode &&
      _listEq(other.locales, locales) &&
      _deepEq(other.config, config) &&
      other.contentSetId == contentSetId &&
      other.contentSetVersion == contentSetVersion &&
      other.reviewStatus == reviewStatus;

  @override
  int get hashCode => Object.hash(
    activityId,
    version,
    engineId,
    domainCode,
    Object.hashAll(locales),
    contentSetId,
    contentSetVersion,
    reviewStatus,
  );
}

/// Comfort settings (D33): guardians and assigned specialists edit them.
/// [rowVersion] is the server row version (0 = no row yet), sent back as
/// the expected version when saving (optimistic concurrency, NFR-OFF-06).
final class PlanComfortSettings {
  const PlanComfortSettings({
    this.soundOn = true,
    this.soundVolume = 70,
    this.animationOn = true,
    this.lowStimulation = false,
    this.highContrast = false,
    this.rowVersion = 0,
  });

  factory PlanComfortSettings.fromJson(Object? json) {
    final m = _map(json);
    final volume = _int(m['soundVolume']);
    return PlanComfortSettings(
      soundOn: _bool(m['soundOn'], true),
      soundVolume: volume == null ? 70 : volume.clamp(0, 100),
      animationOn: _bool(m['animationOn'], true),
      lowStimulation: _bool(m['lowStimulation'], false),
      highContrast: _bool(m['highContrast'], false),
      rowVersion: _int(m['rowVersion']) ?? 0,
    );
  }

  final bool soundOn;

  /// 0 – 100.
  final int soundVolume;
  final bool animationOn;
  final bool lowStimulation;
  final bool highContrast;
  final int rowVersion;

  PlanComfortSettings copyWith({
    bool? soundOn,
    int? soundVolume,
    bool? animationOn,
    bool? lowStimulation,
    bool? highContrast,
    int? rowVersion,
  }) => PlanComfortSettings(
    soundOn: soundOn ?? this.soundOn,
    soundVolume: soundVolume ?? this.soundVolume,
    animationOn: animationOn ?? this.animationOn,
    lowStimulation: lowStimulation ?? this.lowStimulation,
    highContrast: highContrast ?? this.highContrast,
    rowVersion: rowVersion ?? this.rowVersion,
  );

  /// The editable fields only (`p_settings` of `set_child_comfort_settings`).
  Map<String, Object?> settingsJson() => {
    'soundOn': soundOn,
    'soundVolume': soundVolume,
    'animationOn': animationOn,
    'lowStimulation': lowStimulation,
    'highContrast': highContrast,
  };

  Map<String, Object?> toJson() => {
    ...settingsJson(),
    'rowVersion': rowVersion,
  };

  @override
  bool operator ==(Object other) =>
      other is PlanComfortSettings &&
      other.soundOn == soundOn &&
      other.soundVolume == soundVolume &&
      other.animationOn == animationOn &&
      other.lowStimulation == lowStimulation &&
      other.highContrast == highContrast &&
      other.rowVersion == rowVersion;

  @override
  int get hashCode => Object.hash(
    soundOn,
    soundVolume,
    animationOn,
    lowStimulation,
    highContrast,
    rowVersion,
  );
}

/// Accommodations (D33: set by the specialist; read-only in the app for
/// guardians). [numeralStyle] is `western` or `eastern_arabic` (D16).
///
/// Motor access (BK-094, NFR-A11Y-10, NFR-A11Y-14), all off by default:
/// [ignoreRepeatMs] drops repeated taps within that interval,
/// [wholeHandTaps] lets only the first finger of a hand count,
/// [switchScan] is `off`, `auto` (one switch, moving highlight) or `step`
/// (two switches), [scanIntervalMs] is the pace of the moving highlight
/// (null = the app's default [Assumption – pending D6]).
final class PlanAccommodations {
  const PlanAccommodations({
    this.tapToPlace = false,
    this.numeralStyle = 'western',
    this.ignoreRepeatMs = 0,
    this.wholeHandTaps = false,
    this.switchScan = 'off',
    this.scanIntervalMs,
  });

  factory PlanAccommodations.fromJson(Object? json) {
    final m = _map(json);
    final style = m['numeralStyle'];
    final scan = m['switchScan'];
    final repeat = _int(m['ignoreRepeatMs']);
    final interval = _int(m['scanIntervalMs']);
    return PlanAccommodations(
      tapToPlace: _bool(m['tapToPlace'], false),
      numeralStyle: style is String ? style : 'western',
      ignoreRepeatMs: repeat != null && repeat > 0 ? repeat : 0,
      wholeHandTaps: _bool(m['wholeHandTaps'], false),
      switchScan: switchScanModes.contains(scan) ? scan! as String : 'off',
      scanIntervalMs: interval != null && interval > 0 ? interval : null,
    );
  }

  /// Values of [switchScan].
  static const List<String> switchScanModes = ['off', 'auto', 'step'];

  final bool tapToPlace;
  final String numeralStyle;
  final int ignoreRepeatMs;
  final bool wholeHandTaps;
  final String switchScan;
  final int? scanIntervalMs;

  bool get easternArabicNumerals => numeralStyle == 'eastern_arabic';

  /// True when any motor-access accommodation is on.
  bool get motorAccessOn =>
      ignoreRepeatMs > 0 || wholeHandTaps || switchScan != 'off';

  Map<String, Object?> toJson() => {
    'tapToPlace': tapToPlace,
    'numeralStyle': numeralStyle,
    'ignoreRepeatMs': ignoreRepeatMs,
    'wholeHandTaps': wholeHandTaps,
    'switchScan': switchScan,
    'scanIntervalMs': scanIntervalMs,
  };

  @override
  bool operator ==(Object other) =>
      other is PlanAccommodations &&
      other.tapToPlace == tapToPlace &&
      other.numeralStyle == numeralStyle &&
      other.ignoreRepeatMs == ignoreRepeatMs &&
      other.wholeHandTaps == wholeHandTaps &&
      other.switchScan == switchScan &&
      other.scanIntervalMs == scanIntervalMs;

  @override
  int get hashCode => Object.hash(
    tapToPlace,
    numeralStyle,
    ignoreRepeatMs,
    wholeHandTaps,
    switchScan,
    scanIntervalMs,
  );
}

/// Free practice (D27, off by default): allowed domain codes.
final class FreePractice {
  const FreePractice({this.enabled = false, this.allowedDomains = const []});

  factory FreePractice.fromJson(Object? json) {
    final m = _map(json);
    return FreePractice(
      enabled: _bool(m['enabled'], false),
      allowedDomains: _strings(m['allowedDomains']),
    );
  }

  final bool enabled;
  final List<String> allowedDomains;

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'allowedDomains': allowedDomains,
  };

  @override
  bool operator ==(Object other) =>
      other is FreePractice &&
      other.enabled == enabled &&
      _listEq(other.allowedDomains, allowedDomains);

  @override
  int get hashCode => Object.hash(enabled, Object.hashAll(allowedDomains));
}

/// Everything the child app keeps for one child (cache key
/// `plan:<childId>`). [fetchedAt] is the server time of the pull
/// (`serverTime`), or the device time for a snapshot made locally.
final class ChildPlanSnapshot {
  ChildPlanSnapshot({
    required this.childId,
    required this.fetchedAt,
    this.plan,
    List<PlanAssignment> assignments = const [],
    List<ActivityVersionRecord> activities = const [],
    this.comfort = const PlanComfortSettings(),
    this.accommodations = const PlanAccommodations(),
    this.freePractice = const FreePractice(),
    Map<String, String> avatar = const {},
    this.starsTotal = 0,
    this.journeyStage = 0,
    List<String> unlockedRewards = const [],
  }) : assignments = List.unmodifiable(assignments),
       activities = List.unmodifiable(activities),
       avatar = Map.unmodifiable(avatar),
       unlockedRewards = List.unmodifiable(unlockedRewards);

  /// Parses the `child_device_plan` reply (or a cached copy). Throws
  /// [FormatException] only when `childId` is missing.
  factory ChildPlanSnapshot.fromJson(Object? json) {
    final m = _map(json);
    final childId = m['childId'];
    if (childId is! String || childId.isEmpty) {
      throw const FormatException('childId missing');
    }
    final time = m['serverTime'];
    final progress = _map(m['progress']);
    final rawAvatar = _map(m['avatar']);
    return ChildPlanSnapshot(
      childId: childId,
      fetchedAt:
          (time is String ? DateTime.tryParse(time)?.toUtc() : null) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      plan: PlanRef.tryFromJson(m['plan']),
      assignments: [
        if (m['assignments'] case final List<Object?> list)
          for (final a in list) ?PlanAssignment.tryFromJson(a),
      ],
      activities: [
        if (m['activities'] case final List<Object?> list)
          for (final a in list) ?ActivityVersionRecord.tryFromJson(a),
      ],
      comfort: PlanComfortSettings.fromJson(m['comfort']),
      accommodations: PlanAccommodations.fromJson(m['accommodations']),
      freePractice: FreePractice.fromJson(m['freePractice']),
      avatar: {
        for (final e in rawAvatar.entries)
          if (e.value is String) e.key: e.value! as String,
      },
      starsTotal: _int(progress['starsTotal']) ?? 0,
      journeyStage: _int(progress['journeyStage']) ?? 0,
      unlockedRewards: _strings(m['unlockedRewards']),
    );
  }

  final String childId;
  final DateTime fetchedAt;
  final PlanRef? plan;
  final List<PlanAssignment> assignments;
  final List<ActivityVersionRecord> activities;
  final PlanComfortSettings comfort;
  final PlanAccommodations accommodations;
  final FreePractice freePractice;

  /// Avatar preset IDs (never a photo).
  final Map<String, String> avatar;
  final int starsTotal;
  final int journeyStage;
  final List<String> unlockedRewards;

  /// The activity version an assignment points to, if it was pulled.
  ActivityVersionRecord? activityFor(PlanAssignment a) {
    for (final v in activities) {
      if (v.activityId == a.activityId && v.version == a.activityVersion) {
        return v;
      }
    }
    return null;
  }

  ChildPlanSnapshot copyWith({
    PlanComfortSettings? comfort,
    Map<String, String>? avatar,
  }) => ChildPlanSnapshot(
    childId: childId,
    fetchedAt: fetchedAt,
    plan: plan,
    assignments: assignments,
    activities: activities,
    comfort: comfort ?? this.comfort,
    accommodations: accommodations,
    freePractice: freePractice,
    avatar: avatar ?? this.avatar,
    starsTotal: starsTotal,
    journeyStage: journeyStage,
    unlockedRewards: unlockedRewards,
  );

  Map<String, Object?> toJson() => {
    'childId': childId,
    'serverTime': fetchedAt.toUtc().toIso8601String(),
    'plan': plan?.toJson(),
    'assignments': [for (final a in assignments) a.toJson()],
    'activities': [for (final a in activities) a.toJson()],
    'comfort': comfort.toJson(),
    'accommodations': accommodations.toJson(),
    'freePractice': freePractice.toJson(),
    'avatar': avatar,
    'progress': {'starsTotal': starsTotal, 'journeyStage': journeyStage},
    'unlockedRewards': unlockedRewards,
  };

  @override
  bool operator ==(Object other) =>
      other is ChildPlanSnapshot &&
      other.childId == childId &&
      other.fetchedAt == fetchedAt &&
      other.plan == plan &&
      _listEq(other.assignments, assignments) &&
      _listEq(other.activities, activities) &&
      other.comfort == comfort &&
      other.accommodations == accommodations &&
      other.freePractice == freePractice &&
      _mapEq(other.avatar, avatar) &&
      other.starsTotal == starsTotal &&
      other.journeyStage == journeyStage &&
      _listEq(other.unlockedRewards, unlockedRewards);

  @override
  int get hashCode => Object.hash(
    childId,
    fetchedAt,
    plan,
    Object.hashAll(assignments),
    Object.hashAll(activities),
    comfort,
    accommodations,
    freePractice,
    Object.hashAllUnordered([
      for (final e in avatar.entries) Object.hash(e.key, e.value),
    ]),
    starsTotal,
    journeyStage,
    Object.hashAll(unlockedRewards),
  );
}
