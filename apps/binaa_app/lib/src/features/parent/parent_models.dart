/// Data of the parent area P01 – P04 (BK-075 – BK-077; docs/08 FR-PA-01 –
/// FR-PA-09; D26 option C).
///
/// What a guardian may see, and nothing more (FR-PA-08, NFR-PRIV-13): the
/// child's home assignments with their parent guidance, done / not done per
/// day (from the game after sync, or reported by the guardian) and the
/// items the specialist released. No trial data, accuracy, hints, times,
/// staff suggestions, private observations or free-practice results ever
/// reach these classes: the server read `guardian_overview` does not return
/// them. The `toString` methods print no names or texts (NFR-PRIV-04).
library;

import 'package:binaa_core_models/binaa_core_models.dart'
    show HomeFeedbackAnswer;
import 'package:flutter/foundation.dart';

/// A text the center wrote per language (`{"ar": …, "en": …}`).
@immutable
class LocalizedText {
  const LocalizedText(this.byLocale);

  /// Reads a JSON object of language codes to strings; anything else
  /// gives null.
  static LocalizedText? fromJson(Object? json) {
    if (json is String && json.trim().isNotEmpty) {
      return LocalizedText({'ar': json});
    }
    if (json is! Map) return null;
    final map = <String, String>{
      for (final e in json.entries)
        if (e.key is String && e.value is String && '${e.value}'.trim() != '')
          e.key as String: (e.value as String).trim(),
    };
    return map.isEmpty ? null : LocalizedText(map);
  }

  final Map<String, String> byLocale;

  /// The text in [languageCode], else Arabic (the center's language),
  /// else any.
  String resolve(String languageCode) =>
      byLocale[languageCode] ?? byLocale['ar'] ?? byLocale.values.first;

  Map<String, String> toJson() => byLocale;

  @override
  bool operator ==(Object other) =>
      other is LocalizedText && mapEquals(other.byLocale, byLocale);

  @override
  int get hashCode => Object.hashAllUnordered(
    byLocale.entries.map((e) => Object.hash(e.key, e.value)),
  );

  @override
  String toString() => 'LocalizedText(${byLocale.keys.join(',')})';
}

/// "How to help" of one home assignment (FR-AS-06, curriculum §7).
@immutable
class ParentGuidance {
  const ParentGuidance({
    this.whatItTrains,
    this.howToHelp,
    this.howLong,
    this.ifFrustrated,
  });

  /// Reads `assignments.parent_guidance`: `{"whatItTrains": {ar, en}, …}`.
  static ParentGuidance? fromJson(Object? json) {
    if (json is! Map) return null;
    final g = ParentGuidance(
      whatItTrains: LocalizedText.fromJson(json['whatItTrains']),
      howToHelp: LocalizedText.fromJson(json['howToHelp']),
      howLong: LocalizedText.fromJson(json['howLong']),
      ifFrustrated: LocalizedText.fromJson(json['ifFrustrated']),
    );
    return g.isEmpty ? null : g;
  }

  final LocalizedText? whatItTrains;
  final LocalizedText? howToHelp;
  final LocalizedText? howLong;
  final LocalizedText? ifFrustrated;

  bool get isEmpty =>
      whatItTrains == null &&
      howToHelp == null &&
      howLong == null &&
      ifFrustrated == null;

  Map<String, Object?> toJson() => {
    if (whatItTrains != null) 'whatItTrains': whatItTrains!.toJson(),
    if (howToHelp != null) 'howToHelp': howToHelp!.toJson(),
    if (howLong != null) 'howLong': howLong!.toJson(),
    if (ifFrustrated != null) 'ifFrustrated': ifFrustrated!.toJson(),
  };
}

/// Kind of a home assignment.
enum AssignmentKind {
  /// A game of Skill Building, played in child mode.
  activity,

  /// A task away from the screen; the guardian marks it (FR-PA-07).
  offscreenTask;

  static AssignmentKind parse(Object? value) =>
      value == 'offscreen_task' ? offscreenTask : activity;

  String get wire => this == offscreenTask ? 'offscreen_task' : 'activity';
}

/// One home assignment of the plan (read only for guardians, FR-PA-09).
@immutable
class HomeAssignment {
  const HomeAssignment({
    required this.id,
    required this.kind,
    this.activityId,
    this.skillId,
    this.taskText,
    this.frequencyPerWeek,
    this.guidance,
  });

  static HomeAssignment? fromJson(Object? json) {
    if (json is! Map || json['id'] is! String) return null;
    final frequency = json['frequencyPerWeek'];
    return HomeAssignment(
      id: json['id'] as String,
      kind: AssignmentKind.parse(json['kind']),
      activityId: json['activityId'] as String?,
      skillId: json['skillId'] as String?,
      taskText: LocalizedText.fromJson(json['taskText']),
      frequencyPerWeek: frequency is num ? frequency.toInt() : null,
      guidance: ParentGuidance.fromJson(json['guidance']),
    );
  }

  final String id;
  final AssignmentKind kind;

  /// The game (kind activity).
  final String? activityId;

  /// Skill of the assignment, e.g. `COG.MEM`; its domain names the world.
  final String? skillId;

  /// What to do (kind offscreen task).
  final LocalizedText? taskText;

  /// Times per week the specialist planned; null = not set.
  final int? frequencyPerWeek;

  final ParentGuidance? guidance;

  /// Taxonomy domain code (`COG` of `COG.MEM`), or null.
  String? get domainCode {
    final s = skillId;
    if (s == null || s.isEmpty) return null;
    return s.split('.').first;
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.wire,
    if (activityId != null) 'activityId': activityId,
    if (skillId != null) 'skillId': skillId,
    if (taskText != null) 'taskText': taskText!.toJson(),
    if (frequencyPerWeek != null) 'frequencyPerWeek': frequencyPerWeek,
    if (guidance != null) 'guidance': guidance!.toJson(),
  };

  @override
  String toString() => 'HomeAssignment($id, ${kind.name})';
}

/// Where a done / not-done mark comes from; never summed together
/// (FR-RA-06).
enum CompletionSource {
  /// The game, automatically after sync (D26).
  game,

  /// The guardian's own mark (FR-PA-07).
  parentReport;

  static CompletionSource parse(Object? value) =>
      value == 'parent_report' ? parentReport : game;

  String get wire => this == parentReport ? 'parent_report' : 'game';
}

/// Done or not done for one assignment on one local day.
@immutable
class CompletionMark {
  const CompletionMark({
    required this.assignmentId,
    required this.day,
    required this.source,
    required this.done,
  });

  static CompletionMark? fromJson(Object? json) {
    if (json is! Map || json['assignmentId'] is! String) return null;
    final day = DateTime.tryParse('${json['day']}');
    if (day == null) return null;
    return CompletionMark(
      assignmentId: json['assignmentId'] as String,
      day: dateOnly(day),
      source: CompletionSource.parse(json['source']),
      done: json['done'] == true,
    );
  }

  final String assignmentId;

  /// Local date (no time).
  final DateTime day;
  final CompletionSource source;
  final bool done;

  Map<String, Object?> toJson() => {
    'assignmentId': assignmentId,
    'day': isoDate(day),
    'source': source.wire,
    'done': done,
  };
}

/// The parent's ready answers after one home activity on one day (D82,
/// BK-136). Said by the family, never a measurement.
@immutable
class HomeFeedback {
  const HomeFeedback({
    required this.assignmentId,
    required this.day,
    required this.answers,
  });

  static HomeFeedback? fromJson(Object? json) {
    if (json is! Map || json['assignmentId'] is! String) return null;
    final day = DateTime.tryParse('${json['day']}');
    final answers = HomeFeedbackAnswer.parseAll(json['answers']);
    if (day == null || answers.isEmpty) return null;
    return HomeFeedback(
      assignmentId: json['assignmentId'] as String,
      day: dateOnly(day),
      answers: answers,
    );
  }

  final String assignmentId;

  /// Local date (no time).
  final DateTime day;
  final Set<HomeFeedbackAnswer> answers;

  Map<String, Object?> toJson() => {
    'assignmentId': assignmentId,
    'day': isoDate(day),
    'answers': [for (final a in answers) a.wire],
  };
}

/// What the specialist released (D26, FR-PA-03 – FR-PA-05).
enum ReleaseKind {
  skillSummary,
  goalProgress,
  observation,
  recommendation;

  static ReleaseKind? parse(Object? value) => switch (value) {
    'skill_summary' => skillSummary,
    'goal_progress' => goalProgress,
    'observation' => observation,
    'recommendation' => recommendation,
    _ => null,
  };

  String get wire => switch (this) {
    skillSummary => 'skill_summary',
    goalProgress => 'goal_progress',
    observation => 'observation',
    recommendation => 'recommendation',
  };

  /// Shown in P03 (progress); the others in P04 (notes and advice).
  bool get isProgress => this == skillSummary || this == goalProgress;
}

/// One released, not revoked item: frozen parent-facing text.
@immutable
class ReleasedItem {
  const ReleasedItem({
    required this.id,
    required this.kind,
    required this.text,
    required this.releasedAt,
    this.skillId,
    this.periodFrom,
    this.periodTo,
  });

  static ReleasedItem? fromJson(Object? json) {
    if (json is! Map || json['id'] is! String) return null;
    final kind = ReleaseKind.parse(json['kind']);
    final content = json['content'];
    final text = LocalizedText.fromJson(
      content is Map && content['text'] != null ? content['text'] : content,
    );
    final at = DateTime.tryParse('${json['releasedAt']}');
    if (kind == null || text == null || at == null) return null;
    final from = DateTime.tryParse('${json['periodFrom']}');
    final to = DateTime.tryParse('${json['periodTo']}');
    return ReleasedItem(
      id: json['id'] as String,
      kind: kind,
      text: text,
      releasedAt: at,
      skillId: json['skillId'] as String?,
      periodFrom: from == null ? null : dateOnly(from),
      periodTo: to == null ? null : dateOnly(to),
    );
  }

  final String id;
  final ReleaseKind kind;
  final LocalizedText text;
  final DateTime releasedAt;
  final String? skillId;
  final DateTime? periodFrom;
  final DateTime? periodTo;

  String? get domainCode => skillId?.split('.').first;

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.wire,
    'content': text.toJson(),
    'releasedAt': releasedAt.toUtc().toIso8601String(),
    if (skillId != null) 'skillId': skillId,
    if (periodFrom != null) 'periodFrom': isoDate(periodFrom!),
    if (periodTo != null) 'periodTo': isoDate(periodTo!),
  };

  @override
  String toString() => 'ReleasedItem($id, ${kind.name})';
}

/// The parent read of one child for one week.
@immutable
class ParentOverview {
  const ParentOverview({
    required this.childRef,
    required this.from,
    required this.to,
    required this.assignments,
    required this.completion,
    required this.releases,
    required this.fetchedAt,
    this.feedback = const [],
    this.fromCache = false,
  });

  /// Reads the JSON of `guardian_overview` (or of the cache).
  static ParentOverview fromJson(
    Map<String, Object?> json, {
    required DateTime fetchedAt,
    bool fromCache = false,
  }) {
    List<T> list<T>(Object? raw, T? Function(Object?) read) => [
      if (raw is List)
        for (final e in raw)
          if (read(e) case final T v) v,
    ];
    final from = DateTime.tryParse('${json['from']}');
    final to = DateTime.tryParse('${json['to']}');
    if (json['childRef'] is! String || from == null || to == null) {
      throw const FormatException('parent overview');
    }
    return ParentOverview(
      childRef: json['childRef'] as String,
      from: dateOnly(from),
      to: dateOnly(to),
      assignments: list(json['assignments'], HomeAssignment.fromJson),
      completion: list(json['completion'], CompletionMark.fromJson),
      releases: list(json['releases'], ReleasedItem.fromJson),
      feedback: list(json['feedback'], HomeFeedback.fromJson),
      fetchedAt: fetchedAt,
      fromCache: fromCache,
    );
  }

  final String childRef;
  final DateTime from;
  final DateTime to;
  final List<HomeAssignment> assignments;
  final List<CompletionMark> completion;
  final List<ReleasedItem> releases;

  /// The guardian's own ready answers of this period (D82).
  final List<HomeFeedback> feedback;

  /// When the server answered (the cache keeps the original time).
  final DateTime fetchedAt;

  /// Shown from this phone's copy because the server could not be reached.
  final bool fromCache;

  Map<String, Object?> toJson() => {
    'childRef': childRef,
    'from': isoDate(from),
    'to': isoDate(to),
    'assignments': [for (final a in assignments) a.toJson()],
    'completion': [for (final c in completion) c.toJson()],
    'releases': [for (final r in releases) r.toJson()],
    'feedback': [for (final f in feedback) f.toJson()],
  };

  ParentOverview copyWith({
    List<CompletionMark>? completion,
    bool? fromCache,
  }) => ParentOverview(
    childRef: childRef,
    from: from,
    to: to,
    assignments: assignments,
    completion: completion ?? this.completion,
    releases: releases,
    feedback: feedback,
    fetchedAt: fetchedAt,
    fromCache: fromCache ?? this.fromCache,
  );

  /// The days of the week shown (from … to).
  List<DateTime> get days => [
    for (var d = from; !d.isAfter(to); d = DateTime(d.year, d.month, d.day + 1))
      d,
  ];

  /// Whether [assignmentId] counts as done on [day]: any source says done.
  /// Sources stay separate in the data; a day counts once (FR-RA-06).
  bool doneOn(String assignmentId, DateTime day) => completion.any(
    (c) => c.assignmentId == assignmentId && c.done && sameDay(c.day, day),
  );

  /// The guardian's own mark for [assignmentId] on [day], or null.
  bool? reportedOn(String assignmentId, DateTime day) {
    for (final c in completion) {
      if (c.assignmentId == assignmentId &&
          c.source == CompletionSource.parentReport &&
          sameDay(c.day, day)) {
        return c.done;
      }
    }
    return null;
  }

  /// The guardian's ready answers for [assignmentId] on [day].
  Set<HomeFeedbackAnswer> feedbackOn(String assignmentId, DateTime day) => {
    for (final f in feedback)
      if (f.assignmentId == assignmentId && sameDay(f.day, day)) ...f.answers,
  };

  /// Days of this week on which [assignmentId] was done.
  int doneDays(String assignmentId) =>
      days.where((d) => doneOn(assignmentId, d)).length;

  /// Home activities done this week: assignment-days done (P01 summary).
  int get doneThisWeek => assignments.fold(0, (sum, a) => sum + doneDays(a.id));

  /// Times planned this week (frequency; an assignment without one counts
  /// once).
  int get plannedThisWeek =>
      assignments.fold(0, (sum, a) => sum + (a.frequencyPerWeek ?? 1));

  /// Released per-skill summaries and goal progress (P03).
  List<ReleasedItem> get progressReleases => [
    for (final r in releases)
      if (r.kind.isProgress) r,
  ];

  /// Released notes and recommendations (P04).
  List<ReleasedItem> get noteReleases => [
    for (final r in releases)
      if (!r.kind.isProgress) r,
  ];

  @override
  String toString() =>
      'ParentOverview($childRef, ${assignments.length} assignments, '
      '${releases.length} releases, cache: $fromCache)';
}

/// The date of [t] without time.
DateTime dateOnly(DateTime t) => DateTime(t.year, t.month, t.day);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// `YYYY-MM-DD`.
String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// First day of the week of [now]: Saturday, as weeks start in Egypt
/// **[Assumption – pending D6/center calendar]**.
DateTime weekStart(DateTime now) {
  final d = dateOnly(now);
  final offset = (d.weekday - DateTime.saturday) % 7;
  return DateTime(d.year, d.month, d.day - offset);
}

/// Last day of the week of [now] (Friday).
DateTime weekEnd(DateTime now) {
  final s = weekStart(now);
  return DateTime(s.year, s.month, s.day + 6);
}
