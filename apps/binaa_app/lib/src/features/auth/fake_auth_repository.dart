import '../../choice/child_gender.dart' show ChildGender;
import 'auth_models.dart';
import 'auth_repository.dart';

/// One FICTIONAL account of [FakeAuthRepository].
class FakeAccount {
  FakeAccount({
    required this.userId,
    required this.email,
    required this.password,
    required this.displayName,
    required this.roles,
    this.guardianChildren = const [],
    this.specialistChildren = const [],
  });

  final String userId;
  final String email;
  String password;
  final String displayName;
  final Set<AdultRole> roles;
  final List<LinkedChild> guardianChildren;
  final List<LinkedChild> specialistChildren;
}

/// One FICTIONAL invitation of [FakeAuthRepository].
class FakeInvitation {
  FakeInvitation({
    required this.email,
    required this.role,
    required this.expiresAt,
    this.used = false,
  });

  final String email;
  final AdultRole role;
  final DateTime expiresAt;
  bool used;
}

/// [AuthRepository] with FICTIONAL accounts in memory (CLAUDE.md §2: no
/// real data). Behaves like the server: invitations single-use and
/// expiring, consent append-only per guardian and child, the PIN rule of
/// D42 (4–8 digits, 5 wrong tries lock it, a new PIN unlocks it).
///
/// Used by tests, goldens and the dev build with `BINAA_AUTH=fake`.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    List<FakeAccount>? accounts,
    Map<String, FakeInvitation>? invitations,
    DateTime Function()? now,
    this.restoredEmail,
  }) : _accounts = {
         for (final a in accounts ?? demoAccounts()) a.email.toLowerCase(): a,
       },
       invitations = invitations ?? demoInvitations(),
       _now = now ?? DateTime.now;

  /// Fictional accounts of the demo (passwords are test values).
  static List<FakeAccount> demoAccounts() => [
    FakeAccount(
      userId: 'u-guardian-1',
      email: 'guardian@example.test',
      password: demoPassword,
      displayName: 'ولي أمر تجريبي',
      roles: {AdultRole.guardian},
      guardianChildren: const [
        LinkedChild(
          childRef: 'c-demo-0001',
          displayName: 'سارة',
          gender: ChildGender.girl,
          consentGiven: true,
        ),
        LinkedChild(
          childRef: 'c-demo-0002',
          displayName: 'يوسف',
          gender: ChildGender.boy,
          consentGiven: false,
        ),
      ],
    ),
    FakeAccount(
      userId: 'u-specialist-1',
      email: 'specialist@example.test',
      password: demoPassword,
      displayName: 'أخصائية تجريبية',
      roles: {AdultRole.specialist},
      specialistChildren: const [
        LinkedChild(
          childRef: 'c-demo-0001',
          displayName: 'سارة',
          gender: ChildGender.girl,
        ),
        LinkedChild(
          childRef: 'c-demo-0003',
          displayName: 'ليلى',
          gender: ChildGender.girl,
        ),
        LinkedChild(
          childRef: 'c-demo-0004',
          displayName: 'آدم',
          gender: ChildGender.boy,
        ),
      ],
    ),
    FakeAccount(
      userId: 'u-admin-1',
      email: 'admin@example.test',
      password: demoPassword,
      displayName: 'مدير تجريبي',
      roles: {AdultRole.admin},
    ),
    FakeAccount(
      userId: 'u-both-1',
      email: 'both@example.test',
      password: demoPassword,
      displayName: 'حساب بدورين',
      roles: {AdultRole.guardian, AdultRole.specialist},
      guardianChildren: const [
        LinkedChild(
          childRef: 'c-demo-0005',
          displayName: 'نور',
          consentGiven: true,
        ),
      ],
      specialistChildren: const [
        LinkedChild(
          childRef: 'c-demo-0003',
          displayName: 'ليلى',
          gender: ChildGender.girl,
        ),
      ],
    ),
    FakeAccount(
      userId: 'u-lead-1',
      email: 'lead@example.test',
      password: demoPassword,
      displayName: 'حساب أخصائي ومدير',
      roles: {AdultRole.specialist, AdultRole.admin},
      specialistChildren: const [
        LinkedChild(
          childRef: 'c-demo-0004',
          displayName: 'آدم',
          gender: ChildGender.boy,
        ),
      ],
    ),
  ];

  /// Test password of every fictional account (a test value, never a real
  /// password).
  static const String demoPassword = 'binaa-demo';

  /// Fictional invitation tokens: one valid, one used, one expired.
  static const String validInvitation = 'demo-invite-valid-0001';
  static const String usedInvitation = 'demo-invite-used-0002';
  static const String expiredInvitation = 'demo-invite-expired-0003';

  static Map<String, FakeInvitation> demoInvitations() => {
    validInvitation: FakeInvitation(
      email: 'new.guardian@example.test',
      role: AdultRole.guardian,
      expiresAt: DateTime.utc(2100),
    ),
    usedInvitation: FakeInvitation(
      email: 'used@example.test',
      role: AdultRole.guardian,
      expiresAt: DateTime.utc(2100),
      used: true,
    ),
    expiredInvitation: FakeInvitation(
      email: 'late@example.test',
      role: AdultRole.guardian,
      expiresAt: DateTime.utc(2000),
    ),
  };

  final Map<String, FakeAccount> _accounts;
  final Map<String, FakeInvitation> invitations;
  final DateTime Function() _now;

  /// E-mail of a session "stored on the device" at start (FR-ID-11).
  final String? restoredEmail;

  FakeAccount? _current;
  bool _restored = false;

  /// Consent records per (user, child): latest action wins.
  final Map<(String, String), bool> _consent = {};

  /// Every consent record written, oldest first (tests).
  final List<({String childRef, bool given, String version})> consentLog = [];

  final Map<String, String> _pins = {};
  final Map<String, int> _failedPins = {};
  final Set<String> _lockedPins = {};

  /// Addresses that asked for a password reset (tests).
  final List<String> resetRequests = [];

  /// Number of sign-outs (tests).
  int signOuts = 0;

  /// When set, every call fails with this (e.g. [AuthFailure.network]).
  AuthFailure? failWith;

  void _check() {
    final f = failWith;
    if (f != null) throw AuthException(f);
  }

  FakeAccount get _me {
    final me = _current;
    if (me == null) throw const AuthException(AuthFailure.notAllowed);
    return me;
  }

  AuthAccount _toAccount(FakeAccount a) => AuthAccount(
    userId: a.userId,
    displayName: a.displayName,
    email: a.email,
    roles: a.roles,
    guardianChildren: [
      for (final c in a.guardianChildren)
        c.copyWith(
          consentGiven: _consent[(a.userId, c.childRef)] ?? c.consentGiven,
        ),
    ],
    specialistChildren: a.specialistChildren,
  );

  @override
  Future<AuthAccount?> restoreSession() async {
    _check();
    if (!_restored) {
      _restored = true;
      final email = restoredEmail;
      if (email != null) _current = _accounts[email.toLowerCase()];
    }
    final me = _current;
    return me == null ? null : _toAccount(me);
  }

  @override
  Future<AuthAccount> signIn({
    required String email,
    required String password,
  }) async {
    _check();
    final a = _accounts[email.trim().toLowerCase()];
    if (a == null || a.password != password) {
      throw const AuthException(AuthFailure.invalidCredentials);
    }
    _current = a;
    return _toAccount(a);
  }

  @override
  Future<AuthAccount> acceptInvitation({
    required InvitationLink link,
    required String email,
    required String password,
  }) async {
    _check();
    final inv = invitations[link.token];
    if (inv == null) throw const AuthException(AuthFailure.invitationInvalid);
    if (inv.used) throw const AuthException(AuthFailure.invitationUsed);
    if (!inv.expiresAt.isAfter(_now())) {
      throw const AuthException(AuthFailure.invitationExpired);
    }
    if (inv.email.toLowerCase() != email.trim().toLowerCase()) {
      throw const AuthException(AuthFailure.invitationEmailMismatch);
    }
    if (password.length < minPasswordLength) {
      throw const AuthException(AuthFailure.weakPassword);
    }
    inv.used = true;
    final key = inv.email.toLowerCase();
    final existing = _accounts[key];
    final account = FakeAccount(
      userId: existing?.userId ?? 'u-invited-${_accounts.length + 1}',
      email: inv.email,
      password: password,
      displayName: existing?.displayName ?? inv.email.split('@').first,
      roles: {...?existing?.roles, inv.role},
      guardianChildren: existing?.guardianChildren ?? const [],
      specialistChildren: existing?.specialistChildren ?? const [],
    );
    _accounts[key] = account;
    _current = account;
    return _toAccount(account);
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    _check();
    resetRequests.add(email.trim());
  }

  @override
  Future<AuthAccount> reloadAccount() async {
    _check();
    return _toAccount(_me);
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    _current = null;
  }

  @override
  Future<String?> accessToken() async =>
      _current == null ? null : 'fake-token-${_current!.userId}';

  @override
  Future<String?> refreshAccessToken() => accessToken();

  @override
  Future<ConsentText> consentText(String languageCode) async {
    _check();
    return ConsentText(
      id: 'consent-text-$languageCode',
      version: '2027-01-placeholder',
    );
  }

  @override
  Future<void> recordConsent({
    required String childRef,
    required ConsentText text,
    required bool given,
  }) async {
    _check();
    final me = _me;
    if (!me.guardianChildren.any((c) => c.childRef == childRef)) {
      throw const AuthException(AuthFailure.notAllowed);
    }
    _consent[(me.userId, childRef)] = given;
    consentLog.add((childRef: childRef, given: given, version: text.version));
  }

  @override
  Future<bool> hasStaffPin() async {
    _check();
    final me = _me;
    if (!me.roles.contains(AdultRole.specialist)) {
      throw const AuthException(AuthFailure.notAllowed);
    }
    return _pins.containsKey(me.userId);
  }

  @override
  Future<void> setStaffPin(String pin) async {
    _check();
    final me = _me;
    if (!me.roles.contains(AdultRole.specialist)) {
      throw const AuthException(AuthFailure.notAllowed);
    }
    if (!isValidStaffPin(pin)) {
      throw const AuthException(AuthFailure.weakPassword);
    }
    _pins[me.userId] = pin;
    _failedPins[me.userId] = 0;
    _lockedPins.remove(me.userId);
  }

  @override
  Future<PinCheck> verifyStaffPin(String pin) async {
    _check();
    final me = _me;
    if (!me.roles.contains(AdultRole.specialist)) {
      throw const AuthException(AuthFailure.notAllowed);
    }
    final stored = _pins[me.userId];
    if (stored == null) return const PinCheck(PinStatus.notSet);
    if (_lockedPins.contains(me.userId)) {
      return const PinCheck(PinStatus.locked, attemptsLeft: 0);
    }
    if (pin == stored) {
      _failedPins[me.userId] = 0;
      return const PinCheck(PinStatus.ok);
    }
    final failed = (_failedPins[me.userId] ?? 0) + 1;
    _failedPins[me.userId] = failed;
    if (failed >= 5) {
      _lockedPins.add(me.userId);
      return const PinCheck(PinStatus.locked, attemptsLeft: 0);
    }
    return PinCheck(PinStatus.wrong, attemptsLeft: 5 - failed);
  }

  /// Gives the signed-in specialist a PIN directly (tests).
  void presetPin(String userId, String pin) => _pins[userId] = pin;
}
