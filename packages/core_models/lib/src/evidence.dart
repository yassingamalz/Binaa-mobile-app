import 'enums.dart';
import 'ids.dart';
import 'internal/json.dart';

/// A guardian's report on an off-screen task: table `parent_reports`
/// (docs/11 7, 11.6). Source is always `parent_report`, context always
/// `home`. The ID is generated on the device (idempotent push).
final class ParentReport {
  /// Creates a validated report.
  ParentReport({
    required String id,
    required String centerId,
    required String childId,
    required String assignmentId,
    this.source = ResultSource.parentReport,
    this.context = PlayContext.home,
    required this.outcome,
    required DateTime reportedForDate,
    required String reportedBy,
    required DateTime deviceTime,
    DateTime? serverReceivedAt,
  }) : id = requireUuid(id, _m, 'id'),
       centerId = requireUuid(centerId, _m, 'center_id'),
       childId = requireUuid(childId, _m, 'child_id'),
       assignmentId = requireUuid(assignmentId, _m, 'assignment_id'),
       reportedForDate = dateOnly(reportedForDate),
       reportedBy = requireUuid(reportedBy, _m, 'reported_by'),
       deviceTime = utc(deviceTime),
       serverReceivedAt = optionalUtc(serverReceivedAt) {
    check(
      source == ResultSource.parentReport,
      _m,
      'source',
      'parent reports always have source "parent_report"',
    );
    check(
      context == PlayContext.home,
      _m,
      'context',
      'parent reports always have context "home"',
    );
  }

  /// Parses a `parent_reports` row.
  factory ParentReport.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json, _m);
    return ParentReport(
      id: r.string('id'),
      centerId: r.string('center_id'),
      childId: r.string('child_id'),
      assignmentId: r.string('assignment_id'),
      source: r.field(
        'source',
        (v) => v == null ? ResultSource.parentReport : ResultSource.fromWire(v),
      ),
      context: r.field(
        'context',
        (v) => v == null ? PlayContext.home : PlayContext.fromWire(v),
      ),
      outcome: r.field('outcome', ParentReportOutcome.fromWire),
      reportedForDate: r.date('reported_for_date'),
      reportedBy: r.string('reported_by'),
      deviceTime: r.dateTime('device_time'),
      serverReceivedAt: r.optDateTime('server_received_at'),
    );
  }

  static const _m = 'ParentReport';

  /// Client-generated UUID.
  final String id;

  /// Tenant.
  final String centerId;

  /// The child.
  final String childId;

  /// The off-screen task assignment.
  final String assignmentId;

  /// Always `parent_report`.
  final ResultSource source;

  /// Always `home`.
  final PlayContext context;

  /// Done or not done.
  final ParentReportOutcome outcome;

  /// Day the report is for (calendar date).
  final DateTime reportedForDate;

  /// Guardian who reported.
  final String reportedBy;

  /// Device time of the report (UTC).
  final DateTime deviceTime;

  /// Set by the server; null before upload.
  final DateTime? serverReceivedAt;

  /// JSON form (snake_case column names).
  Map<String, Object?> toJson() => {
    'id': id,
    'center_id': centerId,
    'child_id': childId,
    'assignment_id': assignmentId,
    'source': source.wire,
    'context': context.wire,
    'outcome': outcome.wire,
    'reported_for_date': formatDate(reportedForDate),
    'reported_by': reportedBy,
    'device_time': deviceTime.toIso8601String(),
    'server_received_at': serverReceivedAt?.toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is ParentReport &&
      other.id == id &&
      other.centerId == centerId &&
      other.childId == childId &&
      other.assignmentId == assignmentId &&
      other.source == source &&
      other.context == context &&
      other.outcome == outcome &&
      other.reportedForDate == reportedForDate &&
      other.reportedBy == reportedBy &&
      other.deviceTime == deviceTime &&
      other.serverReceivedAt == serverReceivedAt;

  @override
  int get hashCode => Object.hash(
    id,
    centerId,
    childId,
    assignmentId,
    source,
    context,
    outcome,
    reportedForDate,
    reportedBy,
    deviceTime,
    serverReceivedAt,
  );

  @override
  String toString() => 'ParentReport(id: $id, ${outcome.wire})';
}

/// A specialist observation: table `observations` (docs/11 6.4, 7, 11.6).
/// Source is always `specialist_observation`. [toString] never prints
/// [body] or [rating].
final class Observation {
  /// Creates a validated observation.
  Observation({
    required String id,
    required String centerId,
    required String childId,
    this.skillId,
    this.source = ResultSource.specialistObservation,
    required this.context,
    this.visibility = ObservationVisibility.private,
    required DateTime observedOn,
    this.rating,
    required this.body,
    required String authorId,
    required DateTime createdAt,
  }) : id = requireUuid(id, _m, 'id'),
       centerId = requireUuid(centerId, _m, 'center_id'),
       childId = requireUuid(childId, _m, 'child_id'),
       observedOn = dateOnly(observedOn),
       authorId = requireUuid(authorId, _m, 'author_id'),
       createdAt = utc(createdAt) {
    check(
      source == ResultSource.specialistObservation,
      _m,
      'source',
      'observations always have source "specialist_observation"',
    );
    requireNonBlank(body, _m, 'body');
  }

  /// Parses an `observations` row.
  factory Observation.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json, _m);
    return Observation(
      id: r.string('id'),
      centerId: r.string('center_id'),
      childId: r.string('child_id'),
      skillId: r.field(
        'skill_id',
        (v) => v == null ? null : SkillId(asText(v)),
      ),
      source: r.field(
        'source',
        (v) => v == null
            ? ResultSource.specialistObservation
            : ResultSource.fromWire(v),
      ),
      context: r.field('context', ObservationContext.fromWire),
      visibility: r.field(
        'visibility',
        (v) => v == null
            ? ObservationVisibility.private
            : ObservationVisibility.fromWire(v),
      ),
      observedOn: r.date('observed_on'),
      rating: r.optString('rating'),
      body: r.string('body'),
      authorId: r.string('author_id'),
      createdAt: r.dateTime('created_at'),
    );
  }

  static const _m = 'Observation';

  /// Observation ID.
  final String id;

  /// Tenant.
  final String centerId;

  /// The child.
  final String childId;

  /// Skill observed, if any.
  final SkillId? skillId;

  /// Always `specialist_observation`.
  final ResultSource source;

  /// Center session, home (reported by the family) or other.
  final ObservationContext context;

  /// Private or releasable to guardians (FR-CP-08).
  final ObservationVisibility visibility;

  /// Day of the observation (calendar date).
  final DateTime observedOn;

  /// Rating on the clinical owner's scale [Assumption – pending D6].
  final String? rating;

  /// Staff free text. Never log it.
  final String body;

  /// Specialist who wrote it.
  final String authorId;

  /// Creation time (UTC).
  final DateTime createdAt;

  /// JSON form (snake_case column names).
  Map<String, Object?> toJson() => {
    'id': id,
    'center_id': centerId,
    'child_id': childId,
    'skill_id': skillId?.value,
    'source': source.wire,
    'context': context.wire,
    'visibility': visibility.wire,
    'observed_on': formatDate(observedOn),
    'rating': rating,
    'body': body,
    'author_id': authorId,
    'created_at': createdAt.toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is Observation &&
      other.id == id &&
      other.centerId == centerId &&
      other.childId == childId &&
      other.skillId == skillId &&
      other.source == source &&
      other.context == context &&
      other.visibility == visibility &&
      other.observedOn == observedOn &&
      other.rating == rating &&
      other.body == body &&
      other.authorId == authorId &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(
    id,
    centerId,
    childId,
    skillId,
    source,
    context,
    visibility,
    observedOn,
    rating,
    body,
    authorId,
    createdAt,
  );

  @override
  String toString() =>
      'Observation(id: $id, ${skillId ?? '-'}, ${visibility.wire})';
}
