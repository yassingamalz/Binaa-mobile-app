/// [DashboardBackend] on the center's Supabase project (D1).
///
/// URL and anon key come from the build configuration
/// (`--dart-define-from-file`), never from the repository
/// **[Assumption – pending D7]**. Row Level Security protects every table
/// (docs/11 §12); account, invitation and deletion changes go through the
/// RPCs of `20261219200000_dashboard_accounts.sql`, which write the audit
/// rows (NFR-SEC-09).
///
/// [Unverified] Not run against a live project yet: no project exists until
/// D7. The SQL behind it is covered by backend/supabase/tests/sql/20–22.
library;

import 'dart:convert';

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'backend.dart';
import 'models.dart';

part 'supabase_comm.dart';
part 'supabase_reports.dart';
part 'supabase_results.dart';
part 'supabase_builder.dart';
part 'supabase_specialist.dart';

class SupabaseDashboardBackend
    with
        _SupabaseSpecialist,
        _SupabaseResults,
        _SupabaseBuilder,
        _SupabaseReports,
        _SupabaseComm
    implements DashboardBackend {
  SupabaseDashboardBackend(this._client, {this.passwordResetRedirect});

  final SupabaseClient _client;

  /// Page the recovery e-mail links to (the dashboard URL).
  final String? passwordResetRedirect;

  StaffUser? _user;

  @override
  SupabaseClient get _db => _client;

  @override
  StaffUser? get _staffUser => _user;

  @override
  String get _uid {
    final id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const BackendException(
        BackendErrorKind.notAllowed,
        'not signed in',
      );
    }
    return id;
  }

  @override
  String get _center {
    final user = _user;
    if (user == null) {
      throw const BackendException(BackendErrorKind.notAllowed, 'no center');
    }
    return user.centerId;
  }

  String _nowIso() => DateTime.now().toUtc().toIso8601String();

  /// Runs [body] and maps backend errors to [BackendException].
  @override
  Future<T> _call<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on BackendException {
      rethrow;
    } on AuthException catch (e) {
      final status = int.tryParse(e.statusCode ?? '');
      if (status == 400 || status == 401 || status == 422) {
        throw BackendException(BackendErrorKind.invalidCredentials, e.code);
      }
      throw BackendException(BackendErrorKind.network, e.code);
    } on PostgrestException catch (e) {
      throw BackendException(_kindOf(e.code), e.code);
    } catch (e) {
      throw BackendException(
        BackendErrorKind.network,
        e.runtimeType.toString(),
      );
    }
  }

  static BackendErrorKind _kindOf(String? code) => switch (code) {
    '42501' || '55000' => BackendErrorKind.notAllowed,
    'BNI01' => BackendErrorKind.invitationNotFound,
    'BNI02' => BackendErrorKind.invitationUsed,
    'BNI03' => BackendErrorKind.invitationExpired,
    'BNI04' => BackendErrorKind.invitationEmailMismatch,
    'BNA01' => BackendErrorKind.cannotChangeSelf,
    'BNA02' || 'PGRST116' => BackendErrorKind.notFound,
    '40001' => BackendErrorKind.conflict,
    'BNM01' => BackendErrorKind.consentMissing,
    'BNM03' => BackendErrorKind.uploadFailed,
    '22023' || '22P02' || '23505' || '23514' => BackendErrorKind.invalidInput,
    _ => BackendErrorKind.unknown,
  };

  static DateTime? _date(Object? v) =>
      v is String ? DateTime.tryParse(v)?.toUtc() : null;

  static List<Map<String, dynamic>> _rows(Object? data) =>
      (data as List<dynamic>).cast<Map<String, dynamic>>();

  // --- session -------------------------------------------------------------

  Future<StaffUser> _loadStaff() async {
    final uid = _uid;
    final profile = await _client
        .from('profiles')
        .select('display_name, ui_locale, status')
        .eq('id', uid)
        .maybeSingle();
    if (profile == null) {
      await _client.auth.signOut();
      throw const BackendException(BackendErrorKind.notStaff);
    }
    if (profile['status'] == 'deactivated') {
      await _client.auth.signOut();
      throw const BackendException(BackendErrorKind.accountDeactivated);
    }
    final memberships = _rows(
      await _client
          .from('memberships')
          .select('center_id, role')
          .eq('user_id', uid)
          .isFilter('revoked_at', null),
    );
    // One center per account in the MVP (D20); the first center where the
    // account holds a staff role.
    String? center;
    for (final m in memberships) {
      if (m['role'] == 'admin' || m['role'] == 'specialist') {
        center = m['center_id'] as String;
        break;
      }
    }
    if (center == null) {
      await _client.auth.signOut();
      throw const BackendException(BackendErrorKind.notStaff);
    }
    final roles = {
      for (final m in memberships)
        if (m['center_id'] == center) AppRole.fromWire(m['role']),
    };
    final centerRow = await _client
        .from('centers')
        .select('name')
        .eq('id', center)
        .single();
    final user = StaffUser(
      userId: uid,
      displayName: profile['display_name'] as String,
      email: _client.auth.currentUser?.email ?? '',
      uiLocale: profile['ui_locale'] as String? ?? 'ar',
      roles: roles,
      centerId: center,
      centerName: centerRow['name'] as String,
    );
    _user = user;
    return user;
  }

  @override
  Future<StaffUser> signIn(String email, String password) => _call(() async {
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final user = await _loadStaff();
    await _client.rpc<dynamic>(
      'log_staff_sign_in',
      params: {'p_center': user.centerId},
    );
    return user;
  });

  @override
  Future<StaffUser?> restoreSession() async {
    if (_client.auth.currentSession == null) return null;
    try {
      return await _call(_loadStaff);
    } on BackendException {
      return null;
    }
  }

  @override
  Future<void> signOut() => _call(() async {
    _user = null;
    await _client.auth.signOut();
  });

  @override
  Future<void> requestPasswordReset(String email) => _call(() async {
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: passwordResetRedirect,
      );
    } on AuthException {
      // Never reveal whether the address exists (FR-ID-02).
    }
  });

  @override
  Future<StaffUser> updateOwnProfile({String? displayName, String? uiLocale}) =>
      _call(() async {
        await _client
            .from('profiles')
            .update({
              'display_name': ?displayName?.trim(),
              'ui_locale': ?uiLocale,
            })
            .eq('id', _uid);
        return _loadStaff();
      });

  @override
  Future<void> changePassword(String newPassword) => _call(() async {
    if (newPassword.length < 8) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  });

  @override
  Future<StaffUser?> acceptInvitation({
    required String token,
    required String email,
    required String password,
    required String displayName,
  }) => _call(() async {
    // [Assumption – pending D7] Auth sign-up is open at the Auth level; an
    // account without an invitation holds no role and reaches no data.
    // Closing Auth sign-up needs an Edge Function that creates the user.
    try {
      await _client.auth.signUp(email: email.trim(), password: password);
    } on AuthException {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    }
    if (_client.auth.currentSession == null) {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    }
    await _client.rpc<dynamic>(
      'accept_invitation',
      params: {'p_token': token, 'p_display_name': displayName.trim()},
    );
    try {
      final user = await _loadStaff();
      await _client.rpc<dynamic>(
        'log_staff_sign_in',
        params: {'p_center': user.centerId},
      );
      return user;
    } on BackendException catch (e) {
      if (e.kind == BackendErrorKind.notStaff) return null;
      rethrow;
    }
  });

  // --- W08 -----------------------------------------------------------------

  @override
  Future<List<AccountSummary>> listAccounts() => _call(() async {
    final data = await _client.rpc<dynamic>(
      'admin_list_accounts',
      params: {'p_center': _center},
    );
    return [
      for (final a in _rows(data))
        AccountSummary(
          userId: a['userId'] as String,
          displayName: a['displayName'] as String,
          email: a['email'] as String?,
          roles: {
            for (final r in (a['roles'] as List<dynamic>)) AppRole.fromWire(r),
          },
          active: a['status'] == 'active',
          since: _date(a['since']),
        ),
    ];
  });

  @override
  Future<List<InvitationInfo>> listInvitations() => _call(() async {
    final rows = _rows(
      await _client
          .from('invitations')
          .select('id, email, role, created_at, expires_at, used_at')
          .eq('center_id', _center)
          .order('created_at', ascending: false)
          .limit(100),
    );
    return [
      for (final r in rows)
        InvitationInfo(
          id: r['id'] as String,
          email: r['email'] as String?,
          role: AppRole.fromWire(r['role']),
          createdAt: _date(r['created_at'])!,
          expiresAt: _date(r['expires_at'])!,
          usedAt: _date(r['used_at']),
        ),
    ];
  });

  InvitationTicket _ticket(Object? data) {
    final m = data as Map<String, dynamic>;
    return InvitationTicket(
      invitationId: m['id'] as String,
      token: m['token'] as String,
      email: m['email'] as String,
      role: AppRole.fromWire(m['role']),
      expiresAt: _date(m['expiresAt'])!,
    );
  }

  @override
  Future<InvitationTicket> createInvitation(String email, AppRole role) =>
      _call(
        () async => _ticket(
          await _client.rpc<dynamic>(
            'create_invitation',
            params: {
              'p_center': _center,
              'p_email': email.trim(),
              'p_role': role.wire,
            },
          ),
        ),
      );

  @override
  Future<InvitationTicket> resendInvitation(String invitationId) => _call(
    () async => _ticket(
      await _client.rpc<dynamic>(
        'resend_invitation',
        params: {'p_invitation': invitationId},
      ),
    ),
  );

  @override
  Future<void> cancelInvitation(String invitationId) => _call(() async {
    await _client.rpc<dynamic>(
      'cancel_invitation',
      params: {'p_invitation': invitationId},
    );
  });

  @override
  Future<void> setAccountRoles(String userId, Set<AppRole> roles) =>
      _call(() async {
        await _client.rpc<dynamic>(
          'set_account_roles',
          params: {
            'p_center': _center,
            'p_user': userId,
            'p_roles': [for (final r in roles) r.wire],
          },
        );
      });

  @override
  Future<void> deactivateAccount(String userId) => _call(() async {
    await _client.rpc<dynamic>(
      'deactivate_account',
      params: {'p_center': _center, 'p_user': userId},
    );
  });

  // --- W09 -----------------------------------------------------------------

  static const _childColumns =
      'id, display_name, status, content_locale, birth_year, birth_month';

  static ChildSummary _childOf(Map<String, dynamic> r) => ChildSummary(
    id: r['id'] as String,
    displayName: r['display_name'] as String? ?? '',
    status: ChildStatus.fromWire(r['status']),
    contentLocale: ContentLocale.fromWire(r['content_locale']),
    birthYear: r['birth_year'] as int?,
    birthMonth: r['birth_month'] as int?,
  );

  @override
  Future<List<ChildSummary>> listCenterChildren() => _call(() async {
    final rows = _rows(
      await _client
          .from('children')
          .select(_childColumns)
          .eq('center_id', _center)
          .neq('status', 'anonymised')
          .order('display_name'),
    );
    return [for (final r in rows) _childOf(r)];
  });

  Future<ChildSummary> _childById(String id) async => _childOf(
    await _client.from('children').select(_childColumns).eq('id', id).single(),
  );

  @override
  Future<ChildSummary> createChild(NewChild child) => _call(() async {
    final id = await _client.rpc<dynamic>(
      'admin_create_child',
      params: {
        'p_center': _center,
        'p_display_name': child.displayName.trim(),
        'p_birth_year': child.birthYear,
        'p_birth_month': child.birthMonth,
        'p_content_locale': child.contentLocale.wire,
        'p_numeral_style': child.numeralStyle.wire,
      },
    );
    return _childById(id as String);
  });

  @override
  Future<Map<String, String>> _names(Iterable<String> ids) async {
    if (ids.isEmpty) return {};
    final rows = _rows(
      await _client
          .from('profiles')
          .select('id, display_name')
          .inFilter('id', ids.toList()),
    );
    return {
      for (final r in rows) r['id'] as String: r['display_name'] as String,
    };
  }

  @override
  Future<ChildAdminDetail> childAdminDetail(String childId) => _call(() async {
    final child = await _childById(childId);
    final links = _rows(
      await _client
          .from('guardian_links')
          .select('guardian_user_id, linked_at')
          .eq('child_id', childId)
          .isFilter('unlinked_at', null),
    );
    final cases = _rows(
      await _client
          .from('case_assignments')
          .select('specialist_user_id, assigned_at')
          .eq('child_id', childId)
          .isFilter('ended_at', null),
    );
    final names = await _names({
      for (final l in links) l['guardian_user_id'] as String,
      for (final c in cases) c['specialist_user_id'] as String,
    });
    final overview = _rows(
      await _client.rpc<dynamic>(
        'admin_consent_overview',
        params: {'p_center': _center},
      ),
    ).where((o) => o['childId'] == childId);
    final accommodations = await _client
        .from('child_accommodations')
        .select('numeral_style')
        .eq('child_id', childId)
        .maybeSingle();
    final note = await _client
        .from('child_admin_notes')
        .select('note')
        .eq('child_id', childId)
        .maybeSingle();
    final deletion = _rows(
      await _client
          .from('deletion_requests')
          .select('id')
          .eq('child_id', childId)
          .inFilter('status', ['requested', 'approved']),
    );
    return ChildAdminDetail(
      child: child,
      guardians: [
        for (final l in links)
          LinkedPerson(
            userId: l['guardian_user_id'] as String,
            displayName: names[l['guardian_user_id']] ?? '',
            since: _date(l['linked_at'])!,
          ),
      ],
      specialists: [
        for (final c in cases)
          LinkedPerson(
            userId: c['specialist_user_id'] as String,
            displayName: names[c['specialist_user_id']] ?? '',
            since: _date(c['assigned_at'])!,
          ),
      ],
      consent: [
        for (final o in overview)
          ConsentEntry(
            guardianUserId: o['guardianUserId'] as String,
            guardianName: names[o['guardianUserId']] ?? '',
            action: switch (o['action']) {
              'given' => ConsentAction.given,
              'withdrawn' => ConsentAction.withdrawn,
              _ => ConsentAction.none,
            },
            version: o['version'] as String?,
            recordedAt: _date(o['recordedAt']),
            onPaper: o['method'] == 'paper_recorded_by_admin',
          ),
      ],
      numeralStyle: accommodations == null
          ? NumeralStyle.western
          : NumeralStyle.fromWire(accommodations['numeral_style']),
      adminNote: note?['note'] as String?,
      deletionRequested:
          deletion.isNotEmpty || child.status == ChildStatus.deletionPending,
    );
  });

  @override
  Future<void> linkGuardian(String childId, String guardianUserId) =>
      _call(() async {
        await _client.from('guardian_links').insert({
          'center_id': _center,
          'child_id': childId,
          'guardian_user_id': guardianUserId,
          'linked_by': _uid,
        });
      });

  @override
  Future<void> unlinkGuardian(String childId, String guardianUserId) =>
      _call(() async {
        await _client
            .from('guardian_links')
            .update({'unlinked_at': _nowIso(), 'unlinked_by': _uid})
            .eq('child_id', childId)
            .eq('guardian_user_id', guardianUserId)
            .isFilter('unlinked_at', null);
      });

  @override
  Future<void> assignSpecialist(String childId, String specialistUserId) =>
      _call(() async {
        await _client.from('case_assignments').insert({
          'center_id': _center,
          'child_id': childId,
          'specialist_user_id': specialistUserId,
          'assigned_by': _uid,
        });
      });

  @override
  Future<void> endAssignment(String childId, String specialistUserId) =>
      _call(() async {
        await _client
            .from('case_assignments')
            .update({'ended_at': _nowIso(), 'ended_by': _uid})
            .eq('child_id', childId)
            .eq('specialist_user_id', specialistUserId)
            .isFilter('ended_at', null);
      });

  @override
  Future<void> setChildActive(String childId, {required bool active}) =>
      _call(() async {
        await _client
            .from('children')
            .update({
              'status': active ? 'active' : 'deactivated',
              'deactivated_at': active ? null : _nowIso(),
            })
            .eq('id', childId)
            .inFilter('status', ['active', 'deactivated']);
      });

  @override
  Future<void> requestChildDeletion(String childId) => _call(() async {
    await _client.rpc<dynamic>(
      'request_child_deletion',
      params: {
        'p_child': childId,
        'p_scope': 'all_child_data',
        'p_reason_code': 'guardian_request',
      },
    );
  });

  @override
  Future<Set<String>> childrenWithoutConsent() => _call(() async {
    final children = await listCenterChildren();
    final overview = _rows(
      await _client.rpc<dynamic>(
        'admin_consent_overview',
        params: {'p_center': _center},
      ),
    );
    final withConsent = {
      for (final o in overview)
        if (o['action'] == 'given') o['childId'] as String,
    };
    return {
      for (final c in children)
        if (!withConsent.contains(c.id)) c.id,
    };
  });

  @override
  Future<CenterSettings> centerSettings() => _call(() async {
    final s = await _client
        .from('center_settings')
        .select(
          'default_ui_locale, default_numeral_style, unsynced_threshold_hours, '
          'new_results_window',
        )
        .eq('center_id', _center)
        .single();
    final c = await _client
        .from('centers')
        .select('name')
        .eq('id', _center)
        .single();
    return CenterSettings(
      centerName: c['name'] as String,
      defaultLocale: ContentLocale.fromWire(s['default_ui_locale']),
      defaultNumeralStyle: NumeralStyle.fromWire(s['default_numeral_style']),
      unsyncedThresholdHours: s['unsynced_threshold_hours'] as int,
      newResultsWindow: NewResultsWindow.fromWire(s['new_results_window']),
    );
  });

  @override
  Future<CenterSettings> updateCenterSettings(CenterSettings settings) =>
      _call(() async {
        await _client
            .from('center_settings')
            .update({
              'default_ui_locale': settings.defaultLocale.wire,
              'default_numeral_style': settings.defaultNumeralStyle.wire,
              'unsynced_threshold_hours': settings.unsyncedThresholdHours,
              'new_results_window': settings.newResultsWindow.wire,
            })
            .eq('center_id', _center);
        await _client
            .from('centers')
            .update({'name': settings.centerName.trim()})
            .eq('id', _center);
        _user = _user?.copyWith(centerName: settings.centerName.trim());
        return centerSettings();
      });

  // --- W02 / W03 -----------------------------------------------------------

  @override
  Future<List<ChildSummary>> listAssignedChildren() => _call(() async {
    // Explicit filter: an account that is also admin reads every child
    // through RLS, but W02 lists assigned children only (FR-CP-03).
    final cases = _rows(
      await _client
          .from('case_assignments')
          .select('child_id')
          .eq('specialist_user_id', _uid)
          .isFilter('ended_at', null),
    );
    if (cases.isEmpty) return const [];
    final rows = _rows(
      await _client
          .from('children')
          .select(_childColumns)
          .inFilter('id', [for (final c in cases) c['child_id'] as String])
          .eq('status', 'active')
          .order('display_name'),
    );
    return [for (final r in rows) _childOf(r)];
  });

  Future<bool> _isAssigned(String childId) async {
    final user = _user;
    if (user == null || !user.isSpecialist) return false;
    final rows = _rows(
      await _client
          .from('case_assignments')
          .select('id')
          .eq('child_id', childId)
          .eq('specialist_user_id', _uid)
          .isFilter('ended_at', null),
    );
    return rows.isNotEmpty;
  }

  @override
  Future<ChildProfile> openChildProfile(
    String childId, {
    AccessPurpose? purpose,
  }) => _call(() async {
    final assigned = await _isAssigned(childId);
    List<Map<String, dynamic>> entries;
    List<Map<String, dynamic>> plans;
    List<Map<String, dynamic>> sessions;
    if (assigned) {
      await _client.rpc<dynamic>(
        'log_profile_access',
        params: {'p_child': childId},
      );
      entries = _rows(
        await _client
            .from('developmental_profile_entries')
            .select(
              'id, skill_id, kind, note, author_id, created_at, removed_at',
            )
            .eq('child_id', childId)
            .isFilter('removed_at', null)
            .order('created_at'),
      );
      plans = _rows(
        await _client
            .from('plans')
            .select('status, created_at')
            .eq('child_id', childId)
            .order('created_at', ascending: false)
            .limit(1),
      );
      sessions = _rows(
        await _client
            .from('play_sessions')
            .select('context, started_device_at, server_received_at')
            .eq('child_id', childId),
      );
    } else {
      if (purpose == null) {
        if (!(_user?.isAdmin ?? false)) {
          throw const BackendException(BackendErrorKind.notAllowed);
        }
        throw const BackendException(BackendErrorKind.purposeRequired);
      }
      // D32 + D41: the only admin path to clinical data, audited with
      // the purpose in the same transaction.
      final data = await _client.rpc<dynamic>(
        'admin_read_child_clinical',
        params: {
          'p_child': childId,
          'p_purpose': purpose.purpose.code,
          'p_purpose_note': purpose.note,
        },
      ) as Map<String, dynamic>;
      _adminClinical[childId] = data;
      entries = _rows(data['profile'])
          .where((e) => e['removed_at'] == null)
          .toList();
      plans = _rows(data['plans'])
        ..sort(
          (a, b) =>
              (b['created_at'] as String).compareTo(a['created_at'] as String),
        );
      sessions = _rows(data['playSessions']);
    }
    final child = await _childById(childId);
    final comfort = await _client
        .from('child_comfort_settings')
        .select(
          'sound_on, sound_volume, animation_on, low_stimulation, high_contrast',
        )
        .eq('child_id', childId)
        .maybeSingle();
    final acc = await _client
        .from('child_accommodations')
        .select('tap_to_place, numeral_style, reinforcement_density')
        .eq('child_id', childId)
        .maybeSingle();
    final authors = await _names({
      for (final e in entries) e['author_id'] as String,
    });
    DateTime? lastActivity;
    DateTime? lastSync;
    var home = 0;
    var center = 0;
    for (final s in sessions) {
      if (s['context'] == 'home') {
        home++;
      } else {
        center++;
      }
      final started = _date(s['started_device_at']);
      final received = _date(s['server_received_at']);
      if (started != null &&
          (lastActivity == null || started.isAfter(lastActivity))) {
        lastActivity = started;
      }
      if (received != null &&
          (lastSync == null || received.isAfter(lastSync))) {
        lastSync = received;
      }
    }
    return ChildProfile(
      child: child,
      entries: [
        for (final e in entries)
          ProfileEntry(
            id: e['id'] as String,
            skillId: e['skill_id'] as String,
            kind: e['kind'] == 'strength'
                ? ProfileEntryKind.strength
                : ProfileEntryKind.difficulty,
            note: e['note'] as String?,
            authorName: authors[e['author_id']] ?? '',
            createdAt: _date(e['created_at'])!,
          ),
      ],
      comfort: comfort == null
          ? const ComfortSettings()
          : ComfortSettings(
              soundOn: comfort['sound_on'] as bool,
              soundVolume: comfort['sound_volume'] as int,
              animationOn: comfort['animation_on'] as bool,
              lowStimulation: comfort['low_stimulation'] as bool,
              highContrast: comfort['high_contrast'] as bool,
            ),
      accommodations: acc == null
          ? const Accommodations()
          : Accommodations(
              tapToPlace: acc['tap_to_place'] as bool,
              numeralStyle: NumeralStyle.fromWire(acc['numeral_style']),
              reinforcementDensity: acc['reinforcement_density'] as String?,
            ),
      contextMix: ContextMix(home: home, center: center),
      planStatus: plans.isEmpty
          ? null
          : PlanStatus.fromWire(plans.first['status']),
      lastActivityAt: lastActivity,
      lastSyncAt: lastSync,
      readOnly: !assigned,
    );
  });

  @override
  Future<List<String>> skillIds() => _call(() async {
    final rows = _rows(
      await _client
          .from('skills')
          .select('id')
          .eq('status', 'active')
          .order('id'),
    );
    return [for (final r in rows) r['id'] as String];
  });

  @override
  Future<ProfileEntry> addProfileEntry(
    String childId, {
    required String skillId,
    required ProfileEntryKind kind,
    String? note,
  }) => _call(() async {
    final trimmed = note?.trim();
    final row = await _client
        .from('developmental_profile_entries')
        .insert({
          'center_id': _center,
          'child_id': childId,
          'skill_id': skillId,
          'kind': kind.name,
          'note': (trimmed == null || trimmed.isEmpty) ? null : trimmed,
          'author_id': _uid,
        })
        .select('id, created_at')
        .single();
    return ProfileEntry(
      id: row['id'] as String,
      skillId: skillId,
      kind: kind,
      note: (trimmed == null || trimmed.isEmpty) ? null : trimmed,
      authorName: _user?.displayName ?? '',
      createdAt: _date(row['created_at'])!,
    );
  });

  @override
  Future<void> removeProfileEntry(String childId, String entryId) =>
      _call(() async {
        await _client
            .from('developmental_profile_entries')
            .update({'removed_at': _nowIso()})
            .eq('id', entryId)
            .eq('child_id', childId);
      });

  @override
  Future<void> updateComfort(String childId, ComfortSettings comfort) =>
      _call(() async {
        await _client
            .from('child_comfort_settings')
            .update({
              'sound_on': comfort.soundOn,
              'sound_volume': comfort.soundVolume,
              'animation_on': comfort.animationOn,
              'low_stimulation': comfort.lowStimulation,
              'high_contrast': comfort.highContrast,
            })
            .eq('child_id', childId);
      });

  @override
  Future<void> updateAccommodations(String childId, Accommodations value) =>
      _call(() async {
        await _client
            .from('child_accommodations')
            .update({
              'tap_to_place': value.tapToPlace,
              'numeral_style': value.numeralStyle.wire,
            })
            .eq('child_id', childId);
      });
}
