/// The adult session of the app and the child in child mode (BK-040 –
/// BK-043; docs/12-architecture.md §6.3 role guard).
///
/// Navigation guards built on this state are UX only; the server enforces
/// access with RLS (NFR-SEC-01).
library;

import 'dart:async';

import 'package:binaa_data/binaa_data.dart' show SessionTokens;
import 'package:binaa_l10n/binaa_l10n.dart' show lookupAppLocalizations;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../app/config/app_config.dart';
import '../../app/providers.dart';
import '../../child/world_activities.dart';
import '../../choice/child_gender.dart';
import '../../data/sync.dart';
import '../../demo/demo_child_profile.dart';
import '../../play/activity_catalog.dart';
import '../child/child_data.dart';
import 'auth_models.dart';
import 'auth_repository.dart';
import 'fake_auth_repository.dart';
import 'supabase_auth_repository.dart';

/// The Supabase session JSON in the platform's secure storage.
class SecureSessionStore implements SessionStore {
  const SecureSessionStore(this._storage);

  final FlutterSecureStorage _storage;

  static const String key = 'binaa.auth.session.v1';

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: key);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(String value) async {
    try {
      await _storage.write(key: key, value: value);
    } on Object {
      // Not kept: the next launch asks for sign-in again.
    }
  }

  @override
  Future<void> delete() async {
    try {
      await _storage.delete(key: key);
    } on Object {
      // Nothing stored.
    }
  }
}

/// The identity backend of this build: Supabase when the flavor has a
/// backend, otherwise the fictional in-memory accounts.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.authMode == BinaaAuthMode.supabase) {
    final repository = SupabaseAuthRepository(
      url: config.backendUrl,
      anonKey: config.backendAnonKey,
      sessionStore: const SecureSessionStore(FlutterSecureStorage()),
    );
    ref.onDispose(() => unawaited(repository.dispose()));
    return repository;
  }
  return FakeAuthRepository();
});

/// The auth session for the result sync (BK-050): access token and
/// refresh of the [AuthRepository].
class AuthSessionTokens implements SessionTokens {
  const AuthSessionTokens(this._repository);

  final AuthRepository _repository;

  @override
  Future<String?> accessToken() => _repository.accessToken();

  @override
  Future<String?> refresh() => _repository.refreshAccessToken();
}

/// Override of [sessionTokensProvider] (data/sync.dart): tokens of the
/// real Supabase session only; demo and fake sessions send nothing.
final authSessionTokensOverride = sessionTokensProvider.overrideWith((ref) {
  if (ref.watch(appConfigProvider).authMode != BinaaAuthMode.supabase) {
    return null;
  }
  return AuthSessionTokens(ref.watch(authRepositoryProvider));
});

/// Who opened child mode (D11): the gate asks a guardian for the parental
/// gate and a specialist for the PIN.
enum ChildModeOwner { demo, guardian, specialist }

/// The session on this device.
@immutable
class SessionState {
  const SessionState({
    this.account,
    this.activeChild,
    this.owner,
    this.specialistUnlocked = false,
  });

  /// Signed-in account; null when signed out (or in the demo build).
  final AuthAccount? account;

  /// The child in child mode; null outside child mode.
  final LinkedChild? activeChild;

  /// Who started child mode for [activeChild].
  final ChildModeOwner? owner;

  /// The specialist entered the PIN on this tablet (S01).
  final bool specialistUnlocked;

  bool get signedIn => account != null;

  SessionState copyWith({
    AuthAccount? account,
    LinkedChild? activeChild,
    ChildModeOwner? owner,
    bool? specialistUnlocked,
    bool clearChild = false,
  }) => SessionState(
    account: account ?? this.account,
    activeChild: clearChild ? null : activeChild ?? this.activeChild,
    owner: clearChild ? null : owner ?? this.owner,
    specialistUnlocked: specialistUnlocked ?? this.specialistUnlocked,
  );

  @override
  String toString() =>
      'SessionState(signedIn: $signedIn, childMode: ${activeChild != null})';
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(
  SessionController.new,
);

/// Sign-in, invitation, consent, PIN and child mode for the session.
class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() => const SessionState();

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  String? _lastChildRef;

  /// Restores a stored session (A01, FR-ID-11). Never throws.
  Future<AuthAccount?> restore() async {
    try {
      final account = await _repo.restoreSession();
      if (account != null) {
        state = SessionState(account: account);
        _sessionChanged();
      }
      return account;
    } on Object {
      return null;
    }
  }

  Future<AuthAccount> signIn({
    required String email,
    required String password,
  }) async {
    final account = await _repo.signIn(email: email, password: password);
    state = SessionState(account: account);
    _sessionChanged();
    _log('signed_in');
    return account;
  }

  Future<AuthAccount> acceptInvitation({
    required InvitationLink link,
    required String email,
    required String password,
  }) async {
    final account = await _repo.acceptInvitation(
      link: link,
      email: email,
      password: password,
    );
    state = SessionState(account: account);
    _sessionChanged();
    _log('invitation_accepted');
    return account;
  }

  /// Records consent given or withdrawn for [child] (A05, A06) and
  /// updates the account. Withdrawing consent for the child in child mode
  /// ends child mode.
  ///
  /// Giving consent is refused ([AuthFailure.consentNotOpen]) while the
  /// legal text is not signed off, wherever it is asked from (UX U18);
  /// withdrawing always works.
  Future<void> recordConsent(LinkedChild child, {required bool given}) async {
    final account = state.account;
    if (account == null) return;
    final locale = ref.read(localeProvider).languageCode;
    final text = given
        ? await openConsentText()
        : await _repo.consentText(locale);
    await _repo.recordConsent(
      childRef: child.childRef,
      text: text,
      given: given,
    );
    final updated = account.copyWith(
      guardianChildren: [
        for (final c in account.guardianChildren)
          c.childRef == child.childRef ? c.copyWith(consentGiven: given) : c,
      ],
    );
    final endChildMode =
        !given && state.activeChild?.childRef == child.childRef;
    state = state.copyWith(account: updated, clearChild: endChildMode);
    if (endChildMode) await clearChildState();
    _log(given ? 'consent_given' : 'consent_withdrawn');
  }

  /// The consent text a guardian may agree to now, in the app language;
  /// throws [AuthFailure.consentNotOpen] while there is none
  /// ([ConsentText.isOpenIn]).
  Future<ConsentText> openConsentText() async {
    final locale = ref.read(localeProvider);
    final text = await _repo.consentText(locale.languageCode);
    if (!text.isOpenIn(
      ref.read(appConfigProvider).flavor,
      shownVersion: lookupAppLocalizations(locale).consentSummaryVersion,
    )) {
      throw const AuthException(AuthFailure.consentNotOpen);
    }
    return text;
  }

  /// Starts child mode for [child] (FR-ID-06). A guardian's child needs
  /// consent (FR-ID-09). Switching to another child first clears the
  /// previous child's state (NFR-SEC-06).
  Future<bool> startChildMode(LinkedChild child, ChildModeOwner owner) async {
    if (owner == ChildModeOwner.guardian) {
      final linked = state.account?.guardianChildren.where(
        (c) => c.childRef == child.childRef,
      );
      if (linked == null ||
          linked.isEmpty ||
          linked.first.consentGiven != true) {
        return false;
      }
    }
    if (owner == ChildModeOwner.specialist &&
        !(state.account?.specialistChildren.any(
              (c) => c.childRef == child.childRef,
            ) ??
            false)) {
      return false;
    }
    // The last child of this device session, even after child mode
    // ended (a specialist leaves through the PIN, then picks another).
    final previous = _lastChildRef;
    if (previous != null && previous != child.childRef) {
      await clearChildState();
    }
    _lastChildRef = child.childRef;
    state = state.copyWith(activeChild: child, owner: owner);
    return true;
  }

  /// Leaves child mode (after the adult gate).
  void endChildMode() => state = state.copyWith(clearChild: true);

  void setSpecialistUnlocked(bool unlocked) =>
      state = state.copyWith(specialistUnlocked: unlocked);

  /// Forgets everything of the child that was in child mode: the boy /
  /// girl choice, results kept in memory, "played today" (NFR-SEC-06).
  Future<void> clearChildState() async {
    await ref.read(childGenderStoreProvider).clear();
    ref.invalidate(childGenderProvider);
    ref.invalidate(resultSinkProvider);
    ref.invalidate(playedTodayProvider);
    ref.invalidate(worldActivitiesProvider);
    // The child's plan, progress, stars and avatar kept in memory (the
    // copies on the device are purged at sign-out, device_data.dart).
    // childPlanProvider and childProgressProvider watch the current child,
    // which watches this session: they rebuild when the child changes, and
    // invalidating them from here is a circular dependency in Riverpod.
    ref.invalidate(childProgressStoreProvider);
  }

  /// Ends the session: the caller purged the device data first (A06).
  Future<void> signOut() async {
    _lastChildRef = null;
    await clearChildState();
    await _repo.signOut();
    state = const SessionState();
    _log('signed_out');
  }

  /// Tells the result sync (BK-050) that a session is there: it registers
  /// the device and sends what waits. Only with the real backend session.
  void _sessionChanged() {
    if (ref.read(appConfigProvider).authMode != BinaaAuthMode.supabase) {
      return;
    }
    try {
      unawaited(
        ref.read(syncServiceProvider).onSignedIn().catchError((Object _) {}),
      );
    } on Object {
      // No local database: nothing to send.
    }
  }

  void _log(String action) =>
      ref.read(loggerProvider).info('auth', action, const {});
}

/// The child-mode profile of a [LinkedChild]: the nickname from the
/// center; journey numbers start at zero until results sync (D23).
DemoChildProfile childProfileFor(
  LinkedChild child, {
  int todayActivityCount = dailySessionSize,
}) => DemoChildProfile(
  childRef: child.childRef,
  nameAr: child.displayName,
  nameEn: child.displayName,
  gender: 'other',
  journeyStage: 1,
  stageProgress: 0,
  activitiesCompleted: 0,
  stars: 0,
  badges: 0,
  todayActivityCount: todayActivityCount,
);
