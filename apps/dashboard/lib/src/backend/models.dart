/// View models of the staff dashboard (BK-045 – BK-048).
///
/// They mirror the tables and RPC results of `backend/supabase` (docs/11)
/// but hold only what the W screens show. Names of children are fictional
/// in every seed and test (NFR-PRIV-11) and are never logged.
library;

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:flutter/foundation.dart';

/// The signed-in staff member and the center they work in.
@immutable
class StaffUser {
  const StaffUser({
    required this.userId,
    required this.displayName,
    required this.email,
    required this.uiLocale,
    required this.roles,
    required this.centerId,
    required this.centerName,
  });

  final String userId;
  final String displayName;
  final String email;

  /// `ar` or `en` (profiles.ui_locale).
  final String uiLocale;

  /// Active roles in [centerId] (FR-ID-04: one account, several roles).
  final Set<AppRole> roles;
  final String centerId;
  final String centerName;

  bool get isAdmin => roles.contains(AppRole.admin);
  bool get isSpecialist => roles.contains(AppRole.specialist);

  /// Whether the account may use the dashboard at all (guardians use the
  /// app, FR-ID-05 mirrored).
  bool get isStaff => isAdmin || isSpecialist;

  StaffUser copyWith({
    String? displayName,
    String? uiLocale,
    String? centerName,
  }) => StaffUser(
    userId: userId,
    displayName: displayName ?? this.displayName,
    email: email,
    uiLocale: uiLocale ?? this.uiLocale,
    roles: roles,
    centerId: centerId,
    centerName: centerName ?? this.centerName,
  );

  @override
  String toString() => 'StaffUser($userId, roles: ${roles.map((r) => r.wire)})';
}

/// One account of the center in W08.
@immutable
class AccountSummary {
  const AccountSummary({
    required this.userId,
    required this.displayName,
    required this.email,
    required this.roles,
    required this.active,
    this.since,
  });

  final String userId;
  final String displayName;
  final String? email;

  /// Active roles; empty when deactivated.
  final Set<AppRole> roles;
  final bool active;
  final DateTime? since;
}

/// State of an invitation at a moment in time.
enum InvitationState { pending, expired, used }

/// One invitation row in W08.
@immutable
class InvitationInfo {
  const InvitationInfo({
    required this.id,
    required this.email,
    required this.role,
    required this.createdAt,
    required this.expiresAt,
    this.usedAt,
  });

  final String id;

  /// Cleared once the invitation is used.
  final String? email;
  final AppRole role;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? usedAt;

  InvitationState stateAt(DateTime now) {
    if (usedAt != null) return InvitationState.used;
    if (!expiresAt.isAfter(now)) return InvitationState.expired;
    return InvitationState.pending;
  }
}

/// A new invitation link: the token is shown once (only its hash is stored).
@immutable
class InvitationTicket {
  const InvitationTicket({
    required this.invitationId,
    required this.token,
    required this.email,
    required this.role,
    required this.expiresAt,
  });

  final String invitationId;
  final String token;
  final String email;
  final AppRole role;
  final DateTime expiresAt;
}

/// A child in W02 / W09 lists.
@immutable
class ChildSummary {
  const ChildSummary({
    required this.id,
    required this.displayName,
    required this.status,
    required this.contentLocale,
    this.birthYear,
    this.birthMonth,
  });

  final String id;

  /// Nickname, never the legal name (FR-CP-01). Never logged.
  final String displayName;
  final ChildStatus status;
  final ContentLocale contentLocale;
  final int? birthYear;
  final int? birthMonth;

  bool get isActive => status == ChildStatus.active;

  @override
  String toString() => 'ChildSummary($id)';
}

/// Input of "add child" in W09 (FR-CP-01 minimal fields).
@immutable
class NewChild {
  const NewChild({
    required this.displayName,
    required this.contentLocale,
    required this.numeralStyle,
    this.birthYear,
    this.birthMonth,
  });

  final String displayName;
  final ContentLocale contentLocale;
  final NumeralStyle numeralStyle;
  final int? birthYear;
  final int? birthMonth;
}

/// A person linked to a child: guardian link or case assignment.
@immutable
class LinkedPerson {
  const LinkedPerson({
    required this.userId,
    required this.displayName,
    required this.since,
  });

  final String userId;
  final String displayName;
  final DateTime since;
}

/// Latest consent action of one linked guardian (FR-AD-03).
enum ConsentAction { given, withdrawn, none }

@immutable
class ConsentEntry {
  const ConsentEntry({
    required this.guardianUserId,
    required this.guardianName,
    required this.action,
    this.version,
    this.recordedAt,
    this.onPaper = false,
  });

  final String guardianUserId;
  final String guardianName;
  final ConsentAction action;
  final String? version;
  final DateTime? recordedAt;

  /// Recorded by the admin from a paper form.
  final bool onPaper;
}

/// Everything W09 shows for one child.
@immutable
class ChildAdminDetail {
  const ChildAdminDetail({
    required this.child,
    required this.guardians,
    required this.specialists,
    required this.consent,
    required this.numeralStyle,
    this.adminNote,
    this.deletionRequested = false,
  });

  final ChildSummary child;
  final List<LinkedPerson> guardians;
  final List<LinkedPerson> specialists;
  final List<ConsentEntry> consent;
  final NumeralStyle numeralStyle;
  final String? adminNote;
  final bool deletionRequested;

  /// FR-AD-03: no linked guardian has given consent.
  bool get missingConsent =>
      !consent.any((c) => c.action == ConsentAction.given);
}

/// What W01 counts as "new home results" (D78, BK-118).
enum NewResultsWindow {
  /// Since the specialist's last "mark reviewed" (default).
  sinceLastReview('since_last_review'),

  /// Home sessions of the last 7 days.
  last7Days('last_7_days');

  const NewResultsWindow(this.wire);
  final String wire;

  static NewResultsWindow fromWire(Object? value) =>
      value == last7Days.wire ? last7Days : sinceLastReview;
}

/// Center defaults (FR-AD-05, D16).
@immutable
class CenterSettings {
  const CenterSettings({
    required this.centerName,
    required this.defaultLocale,
    required this.defaultNumeralStyle,
    required this.unsyncedThresholdHours,
    this.newResultsWindow = NewResultsWindow.sinceLastReview,
  });

  final String centerName;
  final ContentLocale defaultLocale;
  final NumeralStyle defaultNumeralStyle;
  final int unsyncedThresholdHours;

  /// D78: how W01 counts new home results.
  final NewResultsWindow newResultsWindow;

  CenterSettings copyWith({
    String? centerName,
    ContentLocale? defaultLocale,
    NumeralStyle? defaultNumeralStyle,
    int? unsyncedThresholdHours,
    NewResultsWindow? newResultsWindow,
  }) => CenterSettings(
    centerName: centerName ?? this.centerName,
    defaultLocale: defaultLocale ?? this.defaultLocale,
    defaultNumeralStyle: defaultNumeralStyle ?? this.defaultNumeralStyle,
    unsyncedThresholdHours:
        unsyncedThresholdHours ?? this.unsyncedThresholdHours,
    newResultsWindow: newResultsWindow ?? this.newResultsWindow,
  );
}

/// Purposes of an admin clinical read (D41; table clinical_read_purposes).
enum ClinicalReadPurpose {
  caseReview('case_review'),
  specialistAbsence('specialist_absence'),
  guardianRequest('guardian_request'),
  qualityReview('quality_review'),
  safeguarding('safeguarding'),
  dataRightsRequest('data_rights_request'),
  other('other');

  const ClinicalReadPurpose(this.code);

  final String code;

  bool get requiresNote => this == other;
}

/// Why an admin opens a child profile (D32, D41).
@immutable
class AccessPurpose {
  const AccessPurpose(this.purpose, {this.note});

  final ClinicalReadPurpose purpose;
  final String? note;
}

/// One strength or difficulty of the developmental profile (FR-CP-04).
enum ProfileEntryKind { strength, difficulty }

@immutable
class ProfileEntry {
  const ProfileEntry({
    required this.id,
    required this.skillId,
    required this.kind,
    required this.authorName,
    required this.createdAt,
    this.note,
  });

  final String id;

  /// Skill ID of the taxonomy (docs/03), e.g. `COG.MEM`.
  final String skillId;
  final ProfileEntryKind kind;
  final String? note;
  final String authorName;
  final DateTime createdAt;
}

/// Comfort settings (D33): guardians and specialists.
@immutable
class ComfortSettings {
  const ComfortSettings({
    this.soundOn = true,
    this.soundVolume = 70,
    this.animationOn = true,
    this.lowStimulation = false,
    this.highContrast = false,
  });

  final bool soundOn;
  final int soundVolume;
  final bool animationOn;
  final bool lowStimulation;
  final bool highContrast;

  ComfortSettings copyWith({
    bool? soundOn,
    int? soundVolume,
    bool? animationOn,
    bool? lowStimulation,
    bool? highContrast,
  }) => ComfortSettings(
    soundOn: soundOn ?? this.soundOn,
    soundVolume: soundVolume ?? this.soundVolume,
    animationOn: animationOn ?? this.animationOn,
    lowStimulation: lowStimulation ?? this.lowStimulation,
    highContrast: highContrast ?? this.highContrast,
  );
}

/// Clinical accommodations (D33): specialists only.
@immutable
class Accommodations {
  const Accommodations({
    this.tapToPlace = false,
    this.numeralStyle = NumeralStyle.western,
    this.reinforcementDensity,
  });

  final bool tapToPlace;
  final NumeralStyle numeralStyle;

  /// Values come from the clinical owner [Assumption – pending D6].
  final String? reinforcementDensity;

  Accommodations copyWith({bool? tapToPlace, NumeralStyle? numeralStyle}) =>
      Accommodations(
        tapToPlace: tapToPlace ?? this.tapToPlace,
        numeralStyle: numeralStyle ?? this.numeralStyle,
        reinforcementDensity: reinforcementDensity,
      );
}

/// Share of home and center play (FR-CP-10).
@immutable
class ContextMix {
  const ContextMix({required this.home, required this.center});

  final int home;
  final int center;

  int get total => home + center;
}

/// W03 overview of one child (FR-CP-04, FR-CP-06, FR-CP-09, FR-CP-10).
@immutable
class ChildProfile {
  const ChildProfile({
    required this.child,
    required this.entries,
    required this.comfort,
    required this.accommodations,
    required this.contextMix,
    this.planStatus,
    this.lastActivityAt,
    this.lastSyncAt,
    this.readOnly = false,
  });

  final ChildSummary child;
  final List<ProfileEntry> entries;
  final ComfortSettings comfort;
  final Accommodations accommodations;
  final ContextMix contextMix;

  /// Null when the child has no plan yet (D19: still fine).
  final PlanStatus? planStatus;
  final DateTime? lastActivityAt;
  final DateTime? lastSyncAt;

  /// True for an admin (D32: reads through the audited path, no edits).
  final bool readOnly;

  ChildProfile copyWith({
    List<ProfileEntry>? entries,
    ComfortSettings? comfort,
    Accommodations? accommodations,
  }) => ChildProfile(
    child: child,
    entries: entries ?? this.entries,
    comfort: comfort ?? this.comfort,
    accommodations: accommodations ?? this.accommodations,
    contextMix: contextMix,
    planStatus: planStatus,
    lastActivityAt: lastActivityAt,
    lastSyncAt: lastSyncAt,
    readOnly: readOnly,
  );
}

/// One audit row as the demo backend keeps it (tests check NFR-SEC-09).
@immutable
class AuditEntry {
  const AuditEntry({
    required this.action,
    required this.actorId,
    required this.at,
    this.targetId,
    this.childId,
    this.purpose,
  });

  final String action;
  final String? actorId;
  final DateTime at;
  final String? targetId;
  final String? childId;
  final String? purpose;

  @override
  String toString() => 'AuditEntry($action, target: $targetId)';
}
