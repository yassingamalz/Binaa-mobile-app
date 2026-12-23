import 'auth_models.dart';

/// Everything the app asks the identity backend (BK-040 – BK-043;
/// docs/12-architecture.md §6.4 `AuthRepository`).
///
/// Implementations: [FakeAuthRepository] (fictional accounts in memory:
/// tests, goldens and the `BINAA_AUTH=fake` dev build) and
/// `SupabaseAuthRepository` (the flavor's Supabase project). Errors are
/// thrown as [AuthException] with an [AuthFailure]; nothing is logged.
abstract interface class AuthRepository {
  /// The account of a stored, still valid session (FR-ID-11), or null.
  Future<AuthAccount?> restoreSession();

  /// E-mail and password sign-in (FR-ID-02).
  Future<AuthAccount> signIn({required String email, required String password});

  /// Accepts [link] for the invited [email] and sets [password]
  /// (FR-ID-01). A used, expired or unknown invitation is rejected.
  Future<AuthAccount> acceptInvitation({
    required InvitationLink link,
    required String email,
    required String password,
  });

  /// Sends a password-recovery e-mail. Says nothing about whether the
  /// address has an account (FR-ID-02).
  Future<void> requestPasswordReset(String email);

  /// Roles and children of the signed-in account, read again.
  Future<AuthAccount> reloadAccount();

  /// Ends the session on this device.
  Future<void> signOut();

  /// Access token of the current session, for the sync service (BK-050);
  /// null when nobody is signed in or in demo / fake mode.
  Future<String?> accessToken();

  /// Refreshes the session and returns the new access token, or null.
  Future<String?> refreshAccessToken();

  /// The current consent text for [languageCode] (A05, FR-ID-09).
  Future<ConsentText> consentText(String languageCode);

  /// Records consent given or withdrawn for [childRef] (append-only).
  Future<void> recordConsent({
    required String childRef,
    required ConsentText text,
    required bool given,
  });

  /// Whether the signed-in specialist already chose a PIN (BK-150). Asking
  /// is not a try.
  Future<bool> hasStaffPin();

  /// Sets the specialist's PIN for center tablets (D42).
  Future<void> setStaffPin(String pin);

  /// Checks the specialist's PIN (D42).
  Future<PinCheck> verifyStaffPin(String pin);
}
