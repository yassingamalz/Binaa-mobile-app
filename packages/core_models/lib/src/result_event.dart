import 'enums.dart';
import 'exceptions.dart';
import 'ids.dart';
import 'internal/json.dart';

final RegExp _appVersionPattern = RegExp(
  r'^\d+\.\d+\.\d+([-+][0-9A-Za-z.+-]+)?$',
);
final RegExp _offsetSuffix = RegExp(r'(Z|z|[+-]\d{2}:?\d{2})$');
final RegExp _hasTime = RegExp(r'^\d{4}-\d{2}-\d{2}[T ]');

/// Primary and secondary skill IDs of an event (docs/04 2.5 `skillIds`;
/// docs/11 `primary_skill_id`, `secondary_skill_ids`).
final class TargetSkills {
  /// Creates validated skill IDs: no duplicates, primary not repeated.
  TargetSkills({required this.primary, List<SkillId> secondary = const []})
    : secondary = List<SkillId>.unmodifiable(secondary) {
    check(
      !secondary.contains(primary),
      _m,
      'secondary',
      'must not repeat the primary skill',
    );
    check(
      secondary.toSet().length == secondary.length,
      _m,
      'secondary',
      'duplicate skill ID',
    );
  }

  /// Parses `{ "primary": "VIS.MEM", "secondary": ["ATT.VIS"] }`.
  factory TargetSkills.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw ModelValidationException(_m, 'value', 'expected a JSON object');
    }
    final r = JsonReader(json, _m);
    return TargetSkills(
      primary: r.field('primary', (v) => SkillId(asText(v))),
      secondary: r.field(
        'secondary',
        (v) => v == null
            ? const <SkillId>[]
            : [for (final s in asList(v)) SkillId(asText(s))],
      ),
    );
  }

  static const _m = 'TargetSkills';

  /// The primary (target) skill.
  final SkillId primary;

  /// Secondary skills.
  final List<SkillId> secondary;

  /// JSON form.
  Map<String, Object?> toJson() => {
    'primary': primary.value,
    'secondary': [for (final s in secondary) s.value],
  };

  @override
  bool operator ==(Object other) =>
      other is TargetSkills &&
      other.primary == primary &&
      listEquals(other.secondary, secondary);

  @override
  int get hashCode => Object.hash(primary, Object.hashAll(secondary));

  @override
  String toString() => 'TargetSkills($primary, $secondary)';
}

/// A result event emitted by a game engine: the wire format of the engine
/// contract (docs/04 2.5), sent from the device outbox to `ingest_events`
/// and stored in `result_events` (docs/11 10.2, 11.6).
///
/// JSON keys are camelCase as in docs/04. Common fields are top-level; the
/// type-specific fields of docs/04 2.5 go in [payload] (docs/11 10.2). For
/// `trial_result` the payload must parse as [TrialResultPayload].
///
/// Device time: [deviceTime] is the instant (UTC) and [deviceTzOffsetMin]
/// the device's time zone offset in minutes (docs/11 10.4,
/// `device_tz_offset_min`, −840…840). In JSON, `deviceTimestamp` is written
/// in the device's local time with its offset (as in the docs/04 example)
/// and `deviceTzOffsetMin` is written as well.
///
/// Server-side columns (`center_id`, `device_id`, `submitted_by`,
/// `server_received_at`, `clock_suspect`, `policy_late`) are not part of the
/// event: the ingest function sets them.
final class ResultEvent {
  /// Creates a validated event.
  ResultEvent({
    required String eventId,
    required this.eventType,
    required String childRef,
    required String sessionId,
    String? assignmentId,
    String? planVersionId,
    required this.activityId,
    required this.activityVersion,
    required this.engineId,
    required this.skillIds,
    this.source = ResultSource.game,
    required this.context,
    this.isFreePractice = false,
    required DateTime deviceTime,
    required this.deviceTzOffsetMin,
    this.queuedOffline = false,
    required this.appVersion,
    String? recordedByUserId,
    Map<String, Object?> payload = const {},
  }) : eventId = requireUuid(eventId, _m, 'eventId'),
       childRef = requireUuid(childRef, _m, 'childRef'),
       sessionId = requireUuid(sessionId, _m, 'sessionId'),
       assignmentId = optionalUuid(assignmentId, _m, 'assignmentId'),
       planVersionId = optionalUuid(planVersionId, _m, 'planVersionId'),
       deviceTime = utc(deviceTime),
       recordedByUserId = optionalUuid(
         recordedByUserId,
         _m,
         'recordedByUserId',
       ),
       payload = freezeObject(payload, _m, 'payload') {
    check(
      source == ResultSource.game,
      _m,
      'source',
      'result events always have source "game"',
    );
    check(activityVersion > 0, _m, 'activityVersion', 'must be positive');
    check(
      deviceTzOffsetMin >= -840 && deviceTzOffsetMin <= 840,
      _m,
      'deviceTzOffsetMin',
      'must be between -840 and 840',
    );
    check(
      this.assignmentId != null || isFreePractice,
      _m,
      'assignmentId',
      'required unless isFreePractice is true',
    );
    check(
      _appVersionPattern.hasMatch(appVersion),
      _m,
      'appVersion',
      'expected a semantic version like 0.1.0',
    );
    if (eventType == ResultEventType.trialResult) {
      try {
        TrialResultPayload.fromJson(this.payload);
      } on ModelValidationException catch (e) {
        throw e.nestedIn(_m, 'payload');
      }
    }
  }

  /// Parses the wire format (camelCase keys, docs/04 2.5).
  factory ResultEvent.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json, _m);
    final timestamp = r.string('deviceTimestamp');
    final parsed = _parseDeviceTimestamp(timestamp);
    final explicitOffset = r.optInt('deviceTzOffsetMin');
    if (explicitOffset != null &&
        parsed.offsetMin != null &&
        explicitOffset != parsed.offsetMin) {
      throw ModelValidationException(
        _m,
        'deviceTzOffsetMin',
        'does not match the offset of deviceTimestamp',
      );
    }
    return ResultEvent(
      eventId: r.string('eventId'),
      eventType: r.field('eventType', ResultEventType.fromWire),
      childRef: r.string('childRef'),
      sessionId: r.string('sessionId'),
      assignmentId: r.optString('assignmentId'),
      planVersionId: r.optString('planVersionId'),
      activityId: r.field('activityId', (v) => ActivityId(asText(v))),
      activityVersion: r.integer('activityVersion'),
      engineId: r.field('engineId', (v) => EngineId(asText(v))),
      skillIds: r.field('skillIds', TargetSkills.fromJson),
      source: r.field('source', ResultSource.fromWire),
      context: r.field('context', PlayContext.fromWire),
      isFreePractice: r.boolean('isFreePractice', defaultValue: false),
      deviceTime: parsed.instant,
      deviceTzOffsetMin: explicitOffset ?? parsed.offsetMin ?? 0,
      queuedOffline: r.boolean('queuedOffline', defaultValue: false),
      appVersion: r.string('appVersion'),
      recordedByUserId: r.optString('recordedByUserId'),
      payload: r.optObject('payload') ?? const {},
    );
  }

  static const _m = 'ResultEvent';

  /// UUID generated on the device before queueing; idempotency key.
  final String eventId;

  /// Event type.
  final ResultEventType eventType;

  /// Pseudonymous child reference (= `children.id`, docs/11 10.3). No name.
  final String childRef;

  /// Play session (UUID generated on the device).
  final String sessionId;

  /// Assignment; null only for free practice (D27).
  final String? assignmentId;

  /// Plan version cached with the assignment (docs/11 9.1). docs/04 calls
  /// this `planId`.
  final String? planVersionId;

  /// Activity.
  final ActivityId activityId;

  /// Activity version actually played.
  final int activityVersion;

  /// Engine.
  final EngineId engineId;

  /// Primary and secondary skills.
  final TargetSkills skillIds;

  /// Always [ResultSource.game] (docs/11 check `source = 'game'`).
  final ResultSource source;

  /// Home or center session.
  final PlayContext context;

  /// Free-practice play (D27); still game data, not a fourth source.
  final bool isFreePractice;

  /// Device clock at the event, as a UTC instant.
  final DateTime deviceTime;

  /// Device time zone offset in minutes (−840…840).
  final int deviceTzOffsetMin;

  /// True if the event was stored in the outbox before sending.
  final bool queuedOffline;

  /// App version, e.g. `0.1.0` (NFR-REL-08).
  final String appVersion;

  /// Adult whose session recorded the event (D40: the recorder stays on
  /// each event; docs/12 9.2 `recordedByUserId`). Optional; not a docs/11
  /// column yet.
  final String? recordedByUserId;

  /// Type-specific fields (JSON, unmodifiable).
  final Map<String, Object?> payload;

  /// The device's local time at the event (UTC fields shifted by the offset).
  DateTime get deviceLocalTime =>
      deviceTime.add(Duration(minutes: deviceTzOffsetMin));

  /// `deviceTimestamp` in local time with offset, e.g.
  /// `2027-01-20T17:42:05+02:00`.
  String get deviceTimestamp {
    var base = deviceLocalTime.toIso8601String(); // ends with Z (UTC fields)
    base = base.substring(0, base.length - 1);
    if (base.endsWith('.000')) base = base.substring(0, base.length - 4);
    final sign = deviceTzOffsetMin < 0 ? '-' : '+';
    final abs = deviceTzOffsetMin.abs();
    final hh = (abs ~/ 60).toString().padLeft(2, '0');
    final mm = (abs % 60).toString().padLeft(2, '0');
    return '$base$sign$hh:$mm';
  }

  /// The typed `trial_result` payload, or null for other event types.
  TrialResultPayload? get trialResult =>
      eventType == ResultEventType.trialResult
      ? TrialResultPayload.fromJson(payload)
      : null;

  /// Copy with changed fields (e.g. [queuedOffline] when moved to the
  /// outbox).
  ResultEvent copyWith({bool? queuedOffline, Map<String, Object?>? payload}) =>
      ResultEvent(
        eventId: eventId,
        eventType: eventType,
        childRef: childRef,
        sessionId: sessionId,
        assignmentId: assignmentId,
        planVersionId: planVersionId,
        activityId: activityId,
        activityVersion: activityVersion,
        engineId: engineId,
        skillIds: skillIds,
        source: source,
        context: context,
        isFreePractice: isFreePractice,
        deviceTime: deviceTime,
        deviceTzOffsetMin: deviceTzOffsetMin,
        queuedOffline: queuedOffline ?? this.queuedOffline,
        appVersion: appVersion,
        recordedByUserId: recordedByUserId,
        payload: payload ?? this.payload,
      );

  /// Wire format (camelCase keys, docs/04 2.5).
  Map<String, Object?> toJson() => {
    'eventId': eventId,
    'eventType': eventType.wire,
    'childRef': childRef,
    'sessionId': sessionId,
    'assignmentId': assignmentId,
    'planVersionId': planVersionId,
    'activityId': activityId.value,
    'activityVersion': activityVersion,
    'engineId': engineId.value,
    'skillIds': skillIds.toJson(),
    'source': source.wire,
    'context': context.wire,
    'isFreePractice': isFreePractice,
    'deviceTimestamp': deviceTimestamp,
    'deviceTzOffsetMin': deviceTzOffsetMin,
    'queuedOffline': queuedOffline,
    'appVersion': appVersion,
    'recordedByUserId': recordedByUserId,
    'payload': payload,
  };

  @override
  bool operator ==(Object other) =>
      other is ResultEvent &&
      other.eventId == eventId &&
      other.eventType == eventType &&
      other.childRef == childRef &&
      other.sessionId == sessionId &&
      other.assignmentId == assignmentId &&
      other.planVersionId == planVersionId &&
      other.activityId == activityId &&
      other.activityVersion == activityVersion &&
      other.engineId == engineId &&
      other.skillIds == skillIds &&
      other.source == source &&
      other.context == context &&
      other.isFreePractice == isFreePractice &&
      other.deviceTime == deviceTime &&
      other.deviceTzOffsetMin == deviceTzOffsetMin &&
      other.queuedOffline == queuedOffline &&
      other.appVersion == appVersion &&
      other.recordedByUserId == recordedByUserId &&
      jsonEquals(other.payload, payload);

  @override
  int get hashCode => Object.hash(
    eventId,
    eventType,
    childRef,
    sessionId,
    assignmentId,
    planVersionId,
    activityId,
    activityVersion,
    engineId,
    skillIds,
    source,
    context,
    isFreePractice,
    deviceTime,
    deviceTzOffsetMin,
    queuedOffline,
    appVersion,
    recordedByUserId,
    jsonHash(payload),
  );

  @override
  String toString() =>
      'ResultEvent($eventId, ${eventType.wire}, $activityId v$activityVersion)';
}

/// Offset is null for a `Z` (UTC) timestamp: the offset then comes from
/// `deviceTzOffsetMin`.
({DateTime instant, int? offsetMin}) _parseDeviceTimestamp(String value) {
  Never fail(String reason) =>
      throw ModelValidationException('ResultEvent', 'deviceTimestamp', reason);
  if (!_hasTime.hasMatch(value)) fail('expected an ISO-8601 date-time');
  final match = _offsetSuffix.firstMatch(value);
  if (match == null) fail('must carry a time zone offset or Z');
  final instant = DateTime.tryParse(value);
  if (instant == null) fail('expected an ISO-8601 date-time');
  final suffix = match.group(1)!;
  int? offsetMin;
  if (suffix != 'Z' && suffix != 'z') {
    final digits = suffix.substring(1).replaceAll(':', '');
    offsetMin =
        int.parse(digits.substring(0, 2)) * 60 + int.parse(digits.substring(2));
    if (suffix.startsWith('-')) offsetMin = -offsetMin;
    // Offsets like +05:7 are caught by the pattern; minutes must be < 60.
    if (int.parse(digits.substring(2)) >= 60) fail('invalid offset');
  }
  return (instant: instant.toUtc(), offsetMin: offsetMin);
}

/// First and final response times of a trial in milliseconds (docs/04 2.5
/// `responseTimeMs`). Null when there was no response (e.g. timed out).
final class ResponseTimes {
  /// Creates validated response times (non-negative).
  ResponseTimes({this.first, this.last}) {
    check((first ?? 0) >= 0, _m, 'first', 'must be >= 0');
    check((last ?? 0) >= 0, _m, 'final', 'must be >= 0');
  }

  /// Parses `{ "first": 3400, "final": 7900 }`.
  factory ResponseTimes.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw ModelValidationException(_m, 'value', 'expected a JSON object');
    }
    final r = JsonReader(json, _m);
    return ResponseTimes(first: r.optInt('first'), last: r.optInt('final'));
  }

  static const _m = 'ResponseTimes';

  /// Time to the first response.
  final int? first;

  /// Time to the final response (JSON key `final`).
  final int? last;

  /// JSON form.
  Map<String, Object?> toJson() => {'first': first, 'final': last};

  @override
  bool operator ==(Object other) =>
      other is ResponseTimes && other.first == first && other.last == last;

  @override
  int get hashCode => Object.hash(first, last);

  @override
  String toString() => 'ResponseTimes($first, $last)';
}

/// Typed view of the `trial_result` payload (docs/04 2.5; docs/11
/// `trial_facts`).
///
/// Engines report outcomes, not raw input (docs/11 section 15).
/// `independent` must equal `!assisted` (docs/04 2.5). Which hint levels
/// exist is set per activity by the clinical owner, so only `>= 0` is
/// checked here.
final class TrialResultPayload {
  /// Creates a validated payload.
  TrialResultPayload({
    required this.trialIndex,
    required this.itemId,
    required this.outcome,
    required this.attempts,
    required this.responseTimeMs,
    required this.hintsUsed,
    required this.highestHintLevel,
    required this.assisted,
    required this.independent,
    this.chosenOptionId,
    this.errorType,
    this.errorDetail,
  }) {
    check(trialIndex >= 0, _m, 'trialIndex', 'must be >= 0');
    requireNonBlank(itemId, _m, 'itemId');
    check(attempts >= 0, _m, 'attempts', 'must be >= 0');
    check(hintsUsed >= 0, _m, 'hintsUsed', 'must be >= 0');
    check(highestHintLevel >= 0, _m, 'highestHintLevel', 'must be >= 0');
    check(
      independent == !assisted,
      _m,
      'independent',
      'must be the opposite of assisted',
    );
  }

  /// Parses the payload object.
  factory TrialResultPayload.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json, _m);
    return TrialResultPayload(
      trialIndex: r.integer('trialIndex'),
      itemId: r.string('itemId'),
      outcome: r.field('outcome', TrialOutcome.fromWire),
      attempts: r.integer('attempts'),
      responseTimeMs: r.field(
        'responseTimeMs',
        (v) => v == null ? ResponseTimes() : ResponseTimes.fromJson(v),
      ),
      hintsUsed: r.integer('hintsUsed'),
      highestHintLevel: r.integer('highestHintLevel'),
      assisted: r.boolean('assisted'),
      independent: r.boolean('independent'),
      chosenOptionId: r.optString('chosenOptionId'),
      errorType: r.optString('errorType'),
      errorDetail: r.optString('errorDetail'),
    );
  }

  static const _m = 'TrialResultPayload';

  /// Index of the trial in the activity.
  final int trialIndex;

  /// Content item of the trial.
  final String itemId;

  /// Outcome.
  final TrialOutcome outcome;

  /// Number of attempts.
  final int attempts;

  /// First and final response times.
  final ResponseTimes responseTimeMs;

  /// Number of hints shown.
  final int hintsUsed;

  /// Highest hint level reached (docs/04 2.7).
  final int highestHintLevel;

  /// True if any hint or adult assist was used.
  final bool assisted;

  /// `!assisted`.
  final bool independent;

  /// Option the child chose.
  final String? chosenOptionId;

  /// Engine-specific error code (docs/04 section 4).
  final String? errorType;

  /// Optional content detail of [errorType], e.g. the emotion of the face
  /// chosen for `confused_with`. A content value, never child data.
  final String? errorDetail;

  /// JSON form (payload object).
  Map<String, Object?> toJson() => {
    'trialIndex': trialIndex,
    'itemId': itemId,
    'outcome': outcome.wire,
    'attempts': attempts,
    'responseTimeMs': responseTimeMs.toJson(),
    'hintsUsed': hintsUsed,
    'highestHintLevel': highestHintLevel,
    'assisted': assisted,
    'independent': independent,
    'chosenOptionId': chosenOptionId,
    'errorType': errorType,
    if (errorDetail != null) 'errorDetail': errorDetail,
  };

  @override
  bool operator ==(Object other) =>
      other is TrialResultPayload &&
      other.trialIndex == trialIndex &&
      other.itemId == itemId &&
      other.outcome == outcome &&
      other.attempts == attempts &&
      other.responseTimeMs == responseTimeMs &&
      other.hintsUsed == hintsUsed &&
      other.highestHintLevel == highestHintLevel &&
      other.assisted == assisted &&
      other.independent == independent &&
      other.chosenOptionId == chosenOptionId &&
      other.errorType == errorType &&
      other.errorDetail == errorDetail;

  @override
  int get hashCode => Object.hash(
    trialIndex,
    itemId,
    outcome,
    attempts,
    responseTimeMs,
    hintsUsed,
    highestHintLevel,
    assisted,
    independent,
    chosenOptionId,
    errorType,
    errorDetail,
  );

  @override
  String toString() =>
      'TrialResultPayload(#$trialIndex, ${outcome.wire}, assisted: $assisted)';
}
