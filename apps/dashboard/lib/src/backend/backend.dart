/// The dashboard talks to its backend only through [DashboardBackend]
/// (docs/12-architecture.md: the UI never calls Supabase directly).
///
/// Two implementations: [SupabaseDashboardBackend] (real project, URL and
/// anon key from the build config, never in the repository) and
/// [DemoDashboardBackend] (in memory, fictional seed data; used by tests
/// and by the demo mode when no backend is configured).
library;

import 'package:binaa_core_models/binaa_core_models.dart';

import 'builder_backend.dart';
import 'comm_backend.dart';
import 'models.dart';
import 'reports_backend.dart';
import 'specialist_backend.dart';

export 'builder_backend.dart';
export 'comm_backend.dart';
export 'comm_models.dart';
export 'reports_backend.dart';
export 'reports_models.dart';
export 'results_models.dart';
export 'specialist_backend.dart';
export 'specialist_models.dart';

/// Failure kinds the screens turn into localized messages.
enum BackendErrorKind {
  invalidCredentials,
  notStaff,
  accountDeactivated,
  notAllowed,
  notFound,
  invitationNotFound,
  invitationUsed,
  invitationExpired,
  invitationEmailMismatch,
  cannotChangeSelf,

  /// An admin must give a purpose before a clinical read (D41).
  purposeRequired,
  invalidInput,

  /// Someone else saved first (FR-PL-07); reload, nothing was overwritten.
  conflict,

  /// TTS audio or assets without origin/licence notes (FR-LIB-10).
  publishBlocked,

  /// Only published activity versions can be assigned (D48).
  notAssignable,

  /// The family has not given consent, or withdrew it: nothing new is sent
  /// about the child (BK-030).
  consentMissing,

  /// The file did not arrive at the server (BK-030).
  uploadFailed,
  network,
  unknown,
}

/// An error of the backend, without personal data in its message.
class BackendException implements Exception {
  const BackendException(this.kind, [this.detail]);

  final BackendErrorKind kind;

  /// Technical detail for developers (never names or e-mails).
  final String? detail;

  @override
  String toString() =>
      'BackendException(${kind.name}${detail == null ? '' : ': $detail'})';
}

abstract interface class DashboardBackend
    implements SpecialistBackend, BuilderBackend, ReportsBackend, CommBackend {
  // --- Session (BK-045) ---------------------------------------------------

  /// Signs in with e-mail and password (FR-ID-02). Throws
  /// [BackendErrorKind.invalidCredentials], [BackendErrorKind.notStaff] or
  /// [BackendErrorKind.accountDeactivated].
  Future<StaffUser> signIn(String email, String password);

  /// The user of a session that is still valid (page reload), or null.
  Future<StaffUser?> restoreSession();

  Future<void> signOut();

  /// Sends a password recovery e-mail (FR-ID-02). Never reveals whether
  /// the address exists.
  Future<void> requestPasswordReset(String email);

  /// W11: display name and interface language of the signed-in user.
  Future<StaffUser> updateOwnProfile({String? displayName, String? uiLocale});

  /// W11: new password for the signed-in user.
  Future<void> changePassword(String newPassword);

  /// Redeems an invitation link (FR-ID-01): creates the account (or adds the
  /// role to an existing one) and signs in. Throws the invitation kinds.
  Future<StaffUser?> acceptInvitation({
    required String token,
    required String email,
    required String password,
    required String displayName,
  });

  // --- Users and invitations (BK-046, W08) --------------------------------

  Future<List<AccountSummary>> listAccounts();

  Future<List<InvitationInfo>> listInvitations();

  Future<InvitationTicket> createInvitation(String email, AppRole role);

  Future<InvitationTicket> resendInvitation(String invitationId);

  Future<void> cancelInvitation(String invitationId);

  /// Sets the fixed roles of an account (no role editor, D22).
  Future<void> setAccountRoles(String userId, Set<AppRole> roles);

  Future<void> deactivateAccount(String userId);

  // --- Children, guardians, assignment, settings (BK-047, W09) -------------

  /// All children of the center (admin).
  Future<List<ChildSummary>> listCenterChildren();

  Future<ChildSummary> createChild(NewChild child);

  Future<ChildAdminDetail> childAdminDetail(String childId);

  Future<void> linkGuardian(String childId, String guardianUserId);

  Future<void> unlinkGuardian(String childId, String guardianUserId);

  Future<void> assignSpecialist(String childId, String specialistUserId);

  Future<void> endAssignment(String childId, String specialistUserId);

  Future<void> setChildActive(String childId, {required bool active});

  /// Deletion on request, MVP part [Assumption – pending D7].
  Future<void> requestChildDeletion(String childId);

  /// Children whose consent overview shows no consent (FR-AD-03).
  Future<Set<String>> childrenWithoutConsent();

  Future<CenterSettings> centerSettings();

  Future<CenterSettings> updateCenterSettings(CenterSettings settings);

  // --- Children list and profile (BK-048, W02, W03) ------------------------

  /// W02: the children assigned to the signed-in specialist only.
  Future<List<ChildSummary>> listAssignedChildren();

  /// W03 overview. Specialists: logs `profile.opened`; admins must give a
  /// [purpose] (D32, D41) and get a read-only profile.
  Future<ChildProfile> openChildProfile(
    String childId, {
    AccessPurpose? purpose,
  });

  /// Skill IDs the developmental profile can refer to (docs/03).
  Future<List<String>> skillIds();

  Future<ProfileEntry> addProfileEntry(
    String childId, {
    required String skillId,
    required ProfileEntryKind kind,
    String? note,
  });

  Future<void> removeProfileEntry(String childId, String entryId);

  Future<void> updateComfort(String childId, ComfortSettings comfort);

  Future<void> updateAccommodations(String childId, Accommodations value);
}
