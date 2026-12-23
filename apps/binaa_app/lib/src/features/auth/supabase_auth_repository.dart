import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:supabase/supabase.dart' as sb;

import 'auth_models.dart';
import 'auth_repository.dart';

/// Where the Supabase session is kept between launches (FR-ID-11): the
/// platform's secure storage in the app (Keychain / Keystore), memory in
/// tests. The value is the session JSON; it is never logged.
abstract interface class SessionStore {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> delete();
}

/// [AuthRepository] on the flavor's Supabase project (D1, D14):
/// Supabase Auth for e-mail and password, the RPCs `accept_invitation`,
/// `my_app_context`, `set_staff_pin` and `verify_staff_pin`, and the
/// `consent_records` table (RLS decides, docs/12 §6.3).
///
/// Only the URL and the public anon key come from the build configuration
/// (`--dart-define`); no key is in the repository. **[Assumption – pending
/// D7]** hosting region of the project.
///
/// Not covered by automated tests (no backend in CI for the app); the SQL
/// side is covered by backend/supabase/tests/sql/10_app_identity.sql.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({
    required String url,
    required String anonKey,
    required SessionStore sessionStore,
  }) : _store = sessionStore,
       _client = sb.SupabaseClient(
         url,
         anonKey,
         authOptions: const sb.AuthClientOptions(
           autoRefreshToken: true,
           // The default (PKCE) needs a storage this client does not have:
           // sign-up and password recovery would fail. No OAuth here.
           authFlowType: sb.AuthFlowType.implicit,
         ),
       ) {
    _sub = _client.auth.onAuthStateChange.listen((state) {
      final session = state.session;
      if (session == null) {
        unawaited(_store.delete());
      } else {
        unawaited(_store.write(jsonEncode(session.toJson())));
      }
    }, onError: (Object _) {});
  }

  final sb.SupabaseClient _client;
  final SessionStore _store;
  StreamSubscription<sb.AuthState>? _sub;

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on AuthException {
      rethrow;
    } on sb.AuthRetryableFetchException {
      throw const AuthException(AuthFailure.network);
    } on sb.AuthException catch (e) {
      final code = e.code ?? '';
      if (code == 'invalid_credentials' || e.statusCode == '400') {
        throw const AuthException(AuthFailure.invalidCredentials);
      }
      if (code == 'weak_password') {
        throw const AuthException(AuthFailure.weakPassword);
      }
      throw const AuthException(AuthFailure.unknown);
    } on sb.PostgrestException catch (e) {
      throw AuthException(switch (e.code) {
        'BNI01' => AuthFailure.invitationInvalid,
        'BNI02' => AuthFailure.invitationUsed,
        'BNI03' => AuthFailure.invitationExpired,
        'BNI04' => AuthFailure.invitationEmailMismatch,
        '42501' => AuthFailure.notAllowed,
        '22023' => AuthFailure.weakPassword,
        _ => AuthFailure.unknown,
      });
    } on SocketException {
      throw const AuthException(AuthFailure.network);
    } on TimeoutException {
      throw const AuthException(AuthFailure.network);
    }
  }

  Future<AuthAccount> _context() async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException(AuthFailure.notAllowed);
    final raw = await _client.rpc<dynamic>('my_app_context');
    final json = raw is String ? jsonDecode(raw) : raw;
    if (json is! Map) throw const AuthException(AuthFailure.unknown);
    List<LinkedChild> children(Object? list, {required bool consent}) => [
      if (list is List)
        for (final c in list)
          if (c is Map)
            LinkedChild(
              childRef: '${c['childRef']}',
              displayName: '${c['displayName'] ?? ''}',
              consentGiven: consent ? c['consent'] == true : null,
            ),
    ];
    final roles = <AdultRole>{
      if (json['roles'] is List)
        for (final r in json['roles'] as List) ?AdultRole.parse('$r'),
    };
    return AuthAccount(
      userId: user.id,
      displayName: '${json['displayName'] ?? ''}',
      email: user.email ?? '',
      roles: roles,
      guardianChildren: children(json['guardianChildren'], consent: true),
      specialistChildren: children(json['specialistChildren'], consent: false),
    );
  }

  @override
  Future<AuthAccount?> restoreSession() async {
    final stored = await _store.read();
    if (stored == null) return null;
    try {
      await _client.auth.recoverSession(stored);
      return await _guard(_context);
    } on Object {
      // Expired or unreadable session: sign in again (FR-ID-11).
      await _store.delete();
      return null;
    }
  }

  @override
  Future<AuthAccount> signIn({
    required String email,
    required String password,
  }) => _guard(() async {
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    return _context();
  });

  @override
  Future<AuthAccount> acceptInvitation({
    required InvitationLink link,
    required String email,
    required String password,
  }) => _guard(() async {
    if (password.length < minPasswordLength) {
      throw const AuthException(AuthFailure.weakPassword);
    }
    final hash = link.tokenHash;
    if (hash == null || hash.isEmpty) {
      return _acceptWithToken(link.token, email.trim(), password);
    }
    // The Supabase invite link signs the invitee in (the auth user was
    // created by the admin's invitation, BK-046); then the password is
    // set and the center's invitation is accepted once.
    await _client.auth.verifyOTP(type: sb.OtpType.invite, tokenHash: hash);
    final user = _client.auth.currentUser;
    if (user?.email?.toLowerCase() != email.trim().toLowerCase()) {
      await _client.auth.signOut();
      throw const AuthException(AuthFailure.invitationEmailMismatch);
    }
    await _client.auth.updateUser(sb.UserAttributes(password: password));
    await _client.rpc<dynamic>(
      'accept_invitation',
      params: {'p_token': link.token},
    );
    return _context();
  });

  /// The link the admin copies from the dashboard (BK-046) has only the
  /// center's token: create the Auth user, or sign in when it exists, then
  /// accept once. The same flow as the dashboard's invitation page; an
  /// Auth user without an accepted invitation has no role and reaches no
  /// data **[Assumption – pending D7]**.
  Future<AuthAccount> _acceptWithToken(
    String token,
    String email,
    String password,
  ) async {
    try {
      await _client.auth.signUp(email: email, password: password);
    } on sb.AuthRetryableFetchException {
      rethrow; // Offline: not "the account exists".
    } on sb.AuthException {
      await _client.auth.signInWithPassword(email: email, password: password);
    }
    if (_client.auth.currentSession == null) {
      await _client.auth.signInWithPassword(email: email, password: password);
    }
    try {
      await _client.rpc<dynamic>(
        'accept_invitation',
        params: {'p_token': token},
      );
    } on Object {
      // Refused: do not stay signed in without the invited role.
      await signOut();
      rethrow;
    }
    return _context();
  }

  @override
  Future<void> requestPasswordReset(String email) =>
      _guard(() => _client.auth.resetPasswordForEmail(email.trim()));

  @override
  Future<AuthAccount> reloadAccount() => _guard(_context);

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on Object {
      // Offline: the local session is removed anyway.
    }
    await _store.delete();
  }

  @override
  Future<String?> accessToken() async =>
      _client.auth.currentSession?.accessToken;

  @override
  Future<String?> refreshAccessToken() async {
    try {
      final res = await _client.auth.refreshSession();
      return res.session?.accessToken;
    } on Object {
      return null;
    }
  }

  @override
  Future<ConsentText> consentText(String languageCode) => _guard(() async {
    final rows = await _client
        .from('consent_texts')
        .select('id, version')
        .eq('purpose', 'processing_play_data')
        .eq('locale', languageCode)
        .not('published_at', 'is', null)
        .isFilter('retired_at', null)
        .order('published_at', ascending: false)
        .limit(1);
    // No published text yet (docs/legal: drafts are never published).
    if (rows.isEmpty) throw const AuthException(AuthFailure.consentNotOpen);
    return ConsentText(
      id: '${rows.first['id']}',
      version: '${rows.first['version']}',
    );
  });

  @override
  Future<void> recordConsent({
    required String childRef,
    required ConsentText text,
    required bool given,
  }) => _guard(() async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException(AuthFailure.notAllowed);
    final child = await _client
        .from('children')
        .select('center_id')
        .eq('id', childRef)
        .single();
    await _client.from('consent_records').insert({
      'center_id': child['center_id'],
      'child_id': childRef,
      'guardian_user_id': user.id,
      'consent_text_id': text.id,
      'action': given ? 'given' : 'withdrawn',
      'recorded_by': user.id,
    });
  });

  @override
  Future<bool> hasStaffPin() =>
      _guard(() async => await _client.rpc<dynamic>('has_staff_pin') == true);

  @override
  Future<void> setStaffPin(String pin) => _guard(
    () => _client.rpc<dynamic>('set_staff_pin', params: {'p_pin': pin}),
  );

  @override
  Future<PinCheck> verifyStaffPin(String pin) => _guard(() async {
    final raw = await _client.rpc<dynamic>(
      'verify_staff_pin',
      params: {'p_pin': pin},
    );
    final json = raw is String ? jsonDecode(raw) : raw;
    if (json is! Map) throw const AuthException(AuthFailure.unknown);
    if (json['ok'] == true) return const PinCheck(PinStatus.ok);
    final left = json['attemptsLeft'];
    return PinCheck(switch (json['reason']) {
      'locked' => PinStatus.locked,
      'not_set' => PinStatus.notSet,
      _ => PinStatus.wrong,
    }, attemptsLeft: left is int ? left : null);
  });

  /// Closes the client (app shutdown).
  Future<void> dispose() async {
    await _sub?.cancel();
    await _client.dispose();
  }
}
