/// Identity of the adults who use the app (BK-040 – BK-043; docs/08
/// FR-ID-01 – FR-ID-11; D11, D22).
///
/// Children have no account and no credentials (FR-ID-06): a child is only
/// ever a [LinkedChild] of a signed-in adult. Nothing here is logged; the
/// `toString` methods never print names or e-mail addresses (NFR-PRIV-04).
library;

import 'package:flutter/foundation.dart';

import '../../app/config/app_config.dart' show BinaaFlavor;
import '../../choice/child_gender.dart' show ChildGender;

/// The adult roles of an account (D20, D22). The child profile is not a
/// role: it has no login.
enum AdultRole {
  guardian,
  specialist,
  admin;

  /// Parses a server role name; unknown names give null.
  static AdultRole? parse(String value) {
    for (final role in values) {
      if (role.name == value) return role;
    }
    return null;
  }
}

/// A child the account may open: linked to a guardian (guardian_links) or
/// assigned to a specialist (case_assignments).
@immutable
class LinkedChild {
  const LinkedChild({
    required this.childRef,
    required this.displayName,
    this.consentGiven,
    this.gender,
  });

  /// Pseudonymous child id (route parameter, never derived from the name).
  final String childRef;

  /// Nickname given by the center (not the legal name).
  final String displayName;

  /// The signed-in guardian's latest consent for this child (FR-ID-09):
  /// true = given, false = none or withdrawn. Null for specialists (they
  /// do not give consent).
  final bool? consentGiven;

  /// Boy or girl, when the account says it: only the fictional children do
  /// today. The center does not store it (D86); see `childGenderOfProvider`.
  final ChildGender? gender;

  LinkedChild copyWith({bool? consentGiven}) => LinkedChild(
    childRef: childRef,
    displayName: displayName,
    consentGiven: consentGiven ?? this.consentGiven,
    gender: gender,
  );

  @override
  bool operator ==(Object other) =>
      other is LinkedChild &&
      other.childRef == childRef &&
      other.displayName == displayName &&
      other.consentGiven == consentGiven &&
      other.gender == gender;

  @override
  int get hashCode => Object.hash(childRef, displayName, consentGiven, gender);

  @override
  String toString() => 'LinkedChild($childRef)';
}

/// The signed-in account: roles and children from the server (D22).
@immutable
class AuthAccount {
  const AuthAccount({
    required this.userId,
    required this.displayName,
    required this.email,
    required this.roles,
    this.guardianChildren = const [],
    this.specialistChildren = const [],
  });

  final String userId;
  final String displayName;
  final String email;

  /// Roles held, not revoked (FR-ID-03, FR-ID-04).
  final Set<AdultRole> roles;

  /// Children linked to this guardian, with consent state (A04, A05).
  final List<LinkedChild> guardianChildren;

  /// Children assigned to this specialist (S01, FR-CS-01).
  final List<LinkedChild> specialistChildren;

  bool has(AdultRole role) => roles.contains(role);

  /// Admin only: the app shows "use the web dashboard" (FR-ID-05).
  bool get isAdminOnly =>
      roles.contains(AdultRole.admin) &&
      !roles.contains(AdultRole.guardian) &&
      !roles.contains(AdultRole.specialist);

  /// Linked children without a given consent (A05 at sign-in).
  List<LinkedChild> get childrenWithoutConsent => [
    for (final c in guardianChildren)
      if (c.consentGiven != true) c,
  ];

  AuthAccount copyWith({List<LinkedChild>? guardianChildren}) => AuthAccount(
    userId: userId,
    displayName: displayName,
    email: email,
    roles: roles,
    guardianChildren: guardianChildren ?? this.guardianChildren,
    specialistChildren: specialistChildren,
  );

  @override
  String toString() =>
      'AuthAccount(roles: ${roles.map((r) => r.name).join(',')}, '
      'children: ${guardianChildren.length + specialistChildren.length})';
}

/// An invitation link (FR-ID-01): `binaa://invite?token=…`, opened by the
/// "open in the app" button of the dashboard's invitation page (BK-046).
/// `token_hash` and `email` are optional.
///
/// - `token`: the center's invitation token (only its hash is stored);
/// - `token_hash`: the Supabase Auth invite hash that signs the invitee in,
///   when the invitation was sent by e-mail through Supabase Auth;
/// - `email`: the invited address, shown pre-filled.
@immutable
class InvitationLink {
  const InvitationLink({required this.token, this.tokenHash, this.email});

  /// Reads the query parameters of an invitation link or of the A03 route.
  static InvitationLink? fromQuery(Map<String, String> query) {
    final token = query['invite'] ?? query['token'];
    if (token == null || token.trim().isEmpty) return null;
    return InvitationLink(
      token: token.trim(),
      tokenHash: query['token_hash'],
      email: query['email'],
    );
  }

  /// Scheme and host of the links the platforms pass to the app (Android
  /// manifest, iOS Info.plist, dashboard invitation page).
  static const String scheme = 'binaa';
  static const String host = 'invite';

  /// Whether [uri] is a link passed by the platform with our [scheme].
  static bool isAppLink(Uri uri) => uri.scheme == scheme;

  /// The invitation of a platform link, or null for any other link.
  static InvitationLink? fromAppLink(Uri uri) =>
      isAppLink(uri) && uri.host == host
      ? fromQuery(uri.queryParameters)
      : null;

  /// Query parameters of the A03 route for this invitation.
  Map<String, String> toQuery() => {
    'invite': token,
    'token_hash': ?tokenHash,
    'email': ?email,
  };

  final String token;
  final String? tokenHash;
  final String? email;

  @override
  String toString() => 'InvitationLink(…)';
}

/// The consent text shown in A05 (FR-ID-09). **[Assumption – pending D7]**
/// the legal text: until the legal check the body is a clearly marked
/// placeholder from the ARB files; only the version is stored.
@immutable
class ConsentText {
  const ConsentText({required this.id, required this.version});

  /// Server id of the consent text (consent_texts.id).
  final String id;

  /// Text version recorded with each consent.
  final String version;

  /// Whether the text is not signed off yet: placeholder and draft versions
  /// say so in their id (docs/legal/README.md, "Versioning"). An empty
  /// version counts as a draft.
  bool get isDraft {
    final v = version.trim().toLowerCase();
    return v.isEmpty || v.contains('draft') || v.contains('placeholder');
  }

  /// Whether consent to this text may be collected in a build of [flavor]
  /// (UX U18). Dev and staging hold fictional data only: always. Prod has
  /// real families: only a signed-off text, and only when it is the one
  /// this build shows ([shownVersion], `consentSummaryVersion` in the ARB
  /// files). Closed whenever something is missing.
  bool isOpenIn(BinaaFlavor flavor, {required String shownVersion}) =>
      flavor != BinaaFlavor.prod ||
      (!isDraft && version.trim() == shownVersion.trim());
}

/// Why sign-in, invitation or PIN failed. The UI maps each to a calm,
/// non-revealing message (FR-ID-02).
enum AuthFailure {
  /// Wrong e-mail or password (never says which).
  invalidCredentials,

  /// Unknown or malformed invitation.
  invitationInvalid,

  /// Invitation already used (single use, FR-ID-01).
  invitationUsed,

  /// Invitation expired (FR-ID-01).
  invitationExpired,

  /// Invitation is for another e-mail address.
  invitationEmailMismatch,

  /// Password too short (at least [minPasswordLength] characters).
  weakPassword,

  /// No connection to the server.
  network,

  /// The account may not do this.
  notAllowed,

  /// Consent cannot be given yet: no signed-off text (UX U18, D7).
  consentNotOpen,

  /// Anything else.
  unknown,
}

/// Minimum password length for new passwords [Suggestion] (Supabase Auth
/// default is 6; the center may raise it).
const int minPasswordLength = 8;

/// A failed identity call.
class AuthException implements Exception {
  const AuthException(this.failure);

  final AuthFailure failure;

  @override
  String toString() => 'AuthException(${failure.name})';
}

/// Result of a specialist PIN check (D42: 4–8 digits, locked after 5 wrong
/// tries, unlocked by setting a new PIN).
enum PinStatus { ok, wrong, locked, notSet }

@immutable
class PinCheck {
  const PinCheck(this.status, {this.attemptsLeft});

  final PinStatus status;

  /// Tries left after a wrong PIN.
  final int? attemptsLeft;

  bool get ok => status == PinStatus.ok;
}

/// True for a PIN the server accepts: 4–8 digits, not one repeated digit.
bool isValidStaffPin(String pin) =>
    RegExp(r'^[0-9]{4,8}$').hasMatch(pin) && !RegExp(r'^(.)\1+$').hasMatch(pin);
