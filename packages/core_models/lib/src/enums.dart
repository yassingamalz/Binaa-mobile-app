// Enums with the exact string values of the Postgres enums and check
// constraints in docs/11-database-model.md. Do not rename a wire value
// without a migration.

import 'exceptions.dart';

/// An enum that is stored and sent as a fixed string ([wire]).
abstract interface class WireEnum {
  /// The value stored in the database and used in JSON.
  String get wire;
}

T _fromWire<T extends WireEnum>(List<T> values, Object? wire, String type) {
  for (final value in values) {
    if (value.wire == wire) return value;
  }
  throw ModelValidationException(
    type,
    'value',
    'unknown value "$wire"; expected one of '
        '${values.map((v) => v.wire).join(', ')}',
  );
}

/// Role of a user in a center: Postgres enum `app_role` (docs/11 11.1, section 3). The child is not a database principal; see [ClientRole].
enum AppRole implements WireEnum {
  /// `admin`
  admin('admin'),

  /// `specialist`
  specialist('specialist'),

  /// `guardian`
  guardian('guardian');

  const AppRole(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static AppRole fromWire(Object? wire) => _fromWire(values, wire, 'AppRole');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Source of a result or observation: Postgres enum `result_source` (docs/11 11.1, section 7; docs/04 2.5). Figures from different sources are never summed.
enum ResultSource implements WireEnum {
  /// `game`
  game('game'),

  /// `specialist_observation`
  specialistObservation('specialist_observation'),

  /// `parent_report`
  parentReport('parent_report');

  const ResultSource(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static ResultSource fromWire(Object? wire) =>
      _fromWire(values, wire, 'ResultSource');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Where play happened: Postgres enum `play_context` (docs/11 11.1; docs/04 2.5 `context`).
enum PlayContext implements WireEnum {
  /// `home`
  home('home'),

  /// `center_session`
  centerSession('center_session');

  const PlayContext(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static PlayContext fromWire(Object? wire) =>
      _fromWire(values, wire, 'PlayContext');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Context of a specialist observation: `observations.context` check (docs/11 11.6). Wider than [PlayContext]: adds `other`.
enum ObservationContext implements WireEnum {
  /// `center_session`
  centerSession('center_session'),

  /// `home`
  home('home'),

  /// `other`
  other('other');

  const ObservationContext(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static ObservationContext fromWire(Object? wire) =>
      _fromWire(values, wire, 'ObservationContext');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Review lifecycle of content: Postgres enum `review_status` (docs/11 11.1, 8.2).
enum ReviewStatus implements WireEnum {
  /// `draft`
  draft('draft'),

  /// `in_review`
  inReview('in_review'),

  /// `changes_requested` (docs/18 §2.2, BK-036)
  changesRequested('changes_requested'),

  /// `approved`
  approved('approved'),

  /// `published` – the only assignable state (D48)
  published('published'),

  /// `retired`
  retired('retired');

  const ReviewStatus(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static ReviewStatus fromWire(Object? wire) =>
      _fromWire(values, wire, 'ReviewStatus');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// What a game is about (BK-143): the optional `topic` of an activity
/// configuration (docs/04 2.2). Only for finding a game: a world with many
/// games shows its topics first. Not a skill, not part of any result. The
/// order is the order of the tiles.
enum ActivityTopic implements WireEnum {
  /// `animals` – Animals: kinds, parts of the body, animal characters.
  animals('animals'),

  /// `animal_life` – What animals eat and where they live.
  animalLife('animal_life'),

  /// `birds` – Birds.
  birds('birds'),

  /// `transport` – Vehicles and where they move.
  transport('transport'),

  /// `home` – Rooms and things of the home.
  home('home'),

  /// `food` – Food and fruit.
  food('food'),

  /// `colours_shapes` – Colours, shapes and patterns.
  coloursShapes('colours_shapes'),

  /// `relations` – Things that belong together.
  relations('relations'),

  /// `around_us` – Everyday things of several kinds.
  aroundUs('around_us');

  const ActivityTopic(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static ActivityTopic fromWire(Object? wire) =>
      _fromWire(values, wire, 'ActivityTopic');

  /// The topic named [wire], or null: newer content with a topic this app
  /// version does not know stays playable.
  static ActivityTopic? tryFromWire(Object? wire) {
    for (final t in values) {
      if (t.wire == wire) return t;
    }
    return null;
  }

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Where an assignment is done: Postgres enum `assignment_place` (docs/11 11.1, 9.3).
enum AssignmentPlace implements WireEnum {
  /// `center`
  center('center'),

  /// `home`
  home('home'),

  /// `both`
  both('both');

  const AssignmentPlace(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static AssignmentPlace fromWire(Object? wire) =>
      _fromWire(values, wire, 'AssignmentPlace');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Status of an assignment: Postgres enum `assignment_status` (docs/11 11.1, 9.3).
enum AssignmentStatus implements WireEnum {
  /// `active`
  active('active'),

  /// `paused`
  paused('paused'),

  /// `ended`
  ended('ended'),

  /// `replaced`
  replaced('replaced');

  const AssignmentStatus(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static AssignmentStatus fromWire(Object? wire) =>
      _fromWire(values, wire, 'AssignmentStatus');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Kind of assignment: `assignments.kind` check (docs/11 11.5).
enum AssignmentKind implements WireEnum {
  /// `activity`
  activity('activity'),

  /// `offscreen_task`
  offscreenTask('offscreen_task');

  const AssignmentKind(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static AssignmentKind fromWire(Object? wire) =>
      _fromWire(values, wire, 'AssignmentKind');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Difficulty adaptation mode: `assignments.difficulty_mode` check (docs/11 11.5; docs/04 2.6).
enum DifficultyMode implements WireEnum {
  /// `fixed`
  fixed('fixed'),

  /// `recommend`
  recommend('recommend'),

  /// `auto_within_bounds`
  autoWithinBounds('auto_within_bounds');

  const DifficultyMode(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static DifficultyMode fromWire(Object? wire) =>
      _fromWire(values, wire, 'DifficultyMode');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Status of a plan: `plans.status` check (docs/11 11.5).
enum PlanStatus implements WireEnum {
  /// `draft`
  draft('draft'),

  /// `active`
  active('active'),

  /// `closed`
  closed('closed');

  const PlanStatus(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static PlanStatus fromWire(Object? wire) =>
      _fromWire(values, wire, 'PlanStatus');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Whether the specialist has set mastery criteria: `goals.criteria_state` check (docs/11 11.5).
enum GoalCriteriaState implements WireEnum {
  /// `not_set`
  notSet('not_set'),

  /// `set`
  set('set');

  const GoalCriteriaState(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static GoalCriteriaState fromWire(Object? wire) =>
      _fromWire(values, wire, 'GoalCriteriaState');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Status of a goal: `goals.status` check (docs/11 11.5).
enum GoalStatus implements WireEnum {
  /// `active`
  active('active'),

  /// `criteria_met_pending_review`
  criteriaMetPendingReview('criteria_met_pending_review'),

  /// `closed`
  closed('closed');

  const GoalStatus(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static GoalStatus fromWire(Object? wire) =>
      _fromWire(values, wire, 'GoalStatus');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Status of a child record: `children.status` check (docs/11 11.2).
enum ChildStatus implements WireEnum {
  /// `active`
  active('active'),

  /// `deactivated`
  deactivated('deactivated'),

  /// `deletion_pending`
  deletionPending('deletion_pending'),

  /// `anonymised`
  anonymised('anonymised');

  const ChildStatus(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static ChildStatus fromWire(Object? wire) =>
      _fromWire(values, wire, 'ChildStatus');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Content and UI locale: `children.content_locale` and other locale checks (docs/11 11.2–11.4).
enum ContentLocale implements WireEnum {
  /// `ar`
  ar('ar'),

  /// `en`
  en('en');

  const ContentLocale(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static ContentLocale fromWire(Object? wire) =>
      _fromWire(values, wire, 'ContentLocale');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Numeral style (D16): `child_accommodations.numeral_style` check (docs/11 11.2).
enum NumeralStyle implements WireEnum {
  /// `western`
  western('western'),

  /// `eastern_arabic`
  easternArabic('eastern_arabic');

  const NumeralStyle(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static NumeralStyle fromWire(Object? wire) =>
      _fromWire(values, wire, 'NumeralStyle');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Status of a skill or domain: `skills.status` check (docs/11 11.4). Deprecated IDs are never reused (docs/03 section 2).
enum SkillStatus implements WireEnum {
  /// `active`
  active('active'),

  /// `deprecated`
  deprecated('deprecated');

  const SkillStatus(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static SkillStatus fromWire(Object? wire) =>
      _fromWire(values, wire, 'SkillStatus');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Role of a skill in an activity version: `activity_version_skills.role` check (docs/11 11.4).
enum SkillRole implements WireEnum {
  /// `primary`
  primary('primary'),

  /// `secondary`
  secondary('secondary');

  const SkillRole(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static SkillRole fromWire(Object? wire) =>
      _fromWire(values, wire, 'SkillRole');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Type of a result event: `result_events.event_type` check (docs/11 11.6; docs/04 2.5).
enum ResultEventType implements WireEnum {
  /// `activity_started`
  activityStarted('activity_started'),

  /// `trial_result`
  trialResult('trial_result'),

  /// `hint_shown`
  hintShown('hint_shown'),

  /// `adult_assist`
  adultAssist('adult_assist'),

  /// `difficulty_recommendation`
  difficultyRecommendation('difficulty_recommendation'),

  /// `activity_ended`
  activityEnded('activity_ended');

  const ResultEventType(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static ResultEventType fromWire(Object? wire) =>
      _fromWire(values, wire, 'ResultEventType');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Outcome of one trial: `trial_result` payload `outcome` (docs/04 2.5; docs/11 `trial_facts.outcome`).
enum TrialOutcome implements WireEnum {
  /// `correct`
  correct('correct'),

  /// `incorrect`
  incorrect('incorrect'),

  /// `timed_out`
  timedOut('timed_out'),

  /// `modelled`
  modelled('modelled');

  const TrialOutcome(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static TrialOutcome fromWire(Object? wire) =>
      _fromWire(values, wire, 'TrialOutcome');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Outcome of an off-screen task reported by a guardian: `parent_reports.outcome` check (docs/11 11.6).
enum ParentReportOutcome implements WireEnum {
  /// `done`
  done('done'),

  /// `not_done`
  notDone('not_done');

  const ParentReportOutcome(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static ParentReportOutcome fromWire(Object? wire) =>
      _fromWire(values, wire, 'ParentReportOutcome');

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Ready answer of the parent about how a home activity went (D82, BK-136): `home_feedback.answers`
/// check (docs/11 11.6). Said by the family; never a measurement.
enum HomeFeedbackAnswer implements WireEnum {
  /// `liked`
  liked('liked'),

  /// `tired`
  tired('tired'),

  /// `too_easy`
  tooEasy('too_easy'),

  /// `too_difficult`
  tooDifficult('too_difficult'),

  /// `needed_help`
  neededHelp('needed_help');

  const HomeFeedbackAnswer(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static HomeFeedbackAnswer fromWire(Object? wire) =>
      _fromWire(values, wire, 'HomeFeedbackAnswer');

  /// The answers of a wire list, in the order of [values]; anything unknown
  /// (a later version) is left out.
  static Set<HomeFeedbackAnswer> parseAll(Object? wires) => {
    if (wires is Iterable)
      for (final a in values)
        if (wires.contains(a.wire)) a,
  };

  /// JSON form: [wire].
  String toJson() => wire;
}

/// Whether an observation may be released to guardians: `observations.visibility` check (docs/11 11.6).
enum ObservationVisibility implements WireEnum {
  /// `private`
  private('private'),

  /// `releasable`
  releasable('releasable');

  const ObservationVisibility(this.wire);

  @override
  final String wire;

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static ObservationVisibility fromWire(Object? wire) =>
      _fromWire(values, wire, 'ObservationVisibility');

  /// JSON form: [wire].
  String toJson() => wire;
}
