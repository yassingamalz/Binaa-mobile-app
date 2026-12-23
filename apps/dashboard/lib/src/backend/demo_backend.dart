/// In-memory backend with fictional seed data (NFR-PRIV-11): tests and the
/// demo mode use it when no Supabase project is configured
/// **[Assumption – pending D7]** (hosting not decided yet).
///
/// It follows the same rules as the database (docs/11 §12, the RPCs of
/// `20261219200000_dashboard_accounts.sql`): fixed roles, single-use and
/// expiring invitations, admin-only management, assigned-only children for
/// specialists, an audit row for every account, role, child and profile
/// access change (NFR-SEC-09).
library;

import 'dart:convert';
import 'dart:math';

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:flutter/foundation.dart';

import 'backend.dart';
import 'demo_library.g.dart';
import 'models.dart';

part 'demo_comm.dart';
part 'demo_reports.dart';
part 'demo_results.dart';
part 'demo_builder.dart';
part 'demo_specialist.dart';

/// Password of every demo account (fictional, demo mode only).
const String demoPassword = 'binaa-demo';

/// E-mail addresses of the demo accounts (reserved domain example.test).
abstract final class DemoAccounts {
  static const admin = 'admin@example.test';
  static const specialist = 'specialist@example.test';
  static const lead = 'lead@example.test';
  static const guardian = 'guardian@example.test';
}

class _User {
  _User(this.id, this.displayName, this.email, {this.uiLocale = 'ar'});

  final String id;
  String displayName;
  final String email;
  String password = demoPassword;
  String uiLocale;
  bool active = true;
}

class _Membership {
  _Membership(this.userId, this.role, this.grantedAt);

  final String userId;
  final AppRole role;
  final DateTime grantedAt;
  DateTime? revokedAt;
}

class _Invitation {
  _Invitation({
    required this.id,
    required this.email,
    required this.role,
    required this.token,
    required this.createdAt,
    required this.expiresAt,
  });

  final String id;
  String? email;
  final AppRole role;
  final String token;
  final DateTime createdAt;
  DateTime expiresAt;
  DateTime? usedAt;
}

class _Child {
  _Child({
    required this.id,
    required this.displayName,
    required this.numeralStyle,
    this.contentLocale = ContentLocale.ar,
    this.birthYear,
    this.birthMonth,
  });

  final String id;
  String displayName;
  ContentLocale contentLocale;
  NumeralStyle numeralStyle;
  bool tapToPlace = false;
  int? birthYear;
  int? birthMonth;
  ChildStatus status = ChildStatus.active;
  String? adminNote;
  bool deletionRequested = false;
  ComfortSettings comfort = const ComfortSettings();
  PlanStatus? planStatus;
  DateTime? lastActivityAt;
  DateTime? lastSyncAt;
  ContextMix contextMix = const ContextMix(home: 0, center: 0);
  final List<ProfileEntry> entries = [];

  ChildSummary get summary => ChildSummary(
    id: id,
    displayName: displayName,
    status: status,
    contentLocale: contentLocale,
    birthYear: birthYear,
    birthMonth: birthMonth,
  );
}

class _Link {
  _Link(this.childId, this.userId, this.since);

  final String childId;
  final String userId;
  final DateTime since;
  DateTime? endedAt;
}

class _Consent {
  _Consent(
    this.childId,
    this.guardianId,
    this.action,
    this.at, {
    this.onPaper = false,
  });

  final String childId;
  final String guardianId;
  final ConsentAction action;
  final DateTime at;
  final bool onPaper;
}

/// In-memory [DashboardBackend].
class DemoDashboardBackend
    with _DemoSpecialist, _DemoResults, _DemoBuilder, _DemoReports, _DemoComm
    implements DashboardBackend {
  /// Creates the backend with the fictional seed. [now] is the clock (tests
  /// move it to check invitation expiry); [latency] delays every call.
  DemoDashboardBackend({
    DateTime Function()? now,
    this.latency = Duration.zero,
    Random? random,
  }) : _now = now ?? DateTime.now,
       _random = random ?? Random(7) {
    _seed();
  }

  final DateTime Function() _now;
  final Duration latency;
  final Random _random;

  static const centerId = '00000000-0000-4000-c000-0000000000d1';
  String _centerName = 'مركز بناء – نسخة تجريبية';
  ContentLocale _defaultLocale = ContentLocale.ar;
  NumeralStyle _defaultNumerals = NumeralStyle.western;
  int _unsyncedHours = 72;
  NewResultsWindow _resultsWindow = NewResultsWindow.sinceLastReview;

  final Map<String, _User> _users = {};
  final List<_Membership> _memberships = [];
  final List<_Invitation> _invitations = [];
  final Map<String, _Child> _children = {};
  final List<_Link> _guardianLinks = [];
  final List<_Link> _assignments = [];
  final List<_Consent> _consents = [];
  final List<AuditEntry> _audit = [];
  final List<String> _skills = const [
    'ATT.SUS',
    'COG.MEM',
    'COG.CLS',
    'LNG.VOC',
    'LNG.REC',
    'SOC.EMR',
    'MOT.FIN',
  ];
  int _ids = 100;
  String? _currentUserId;

  /// Audit rows written so far (NFR-SEC-09), oldest first.
  List<AuditEntry> get auditLog => List.unmodifiable(_audit);

  /// Ids of the seeded accounts and children, for tests.
  static const adminId = '00000000-0000-4000-a000-0000000000d1';
  static const specialistId = '00000000-0000-4000-a000-0000000000d2';
  static const leadId = '00000000-0000-4000-a000-0000000000d3';
  static const guardianId = '00000000-0000-4000-a000-0000000000d4';
  static const guardianTwoId = '00000000-0000-4000-a000-0000000000d5';
  static const specialistTwoId = '00000000-0000-4000-a000-0000000000d6';
  static const childNour = '00000000-0000-4000-b000-0000000000d1';
  static const childSalma = '00000000-0000-4000-b000-0000000000d2';
  static const childYoussef = '00000000-0000-4000-b000-0000000000d3';
  static const childMariam = '00000000-0000-4000-b000-0000000000d4';

  void _seed() {
    final start = _now().subtract(const Duration(days: 90));
    void user(
      String id,
      String name,
      String email,
      List<AppRole> roles, {
      String uiLocale = 'ar',
    }) {
      _users[id] = _User(id, name, email, uiLocale: uiLocale);
      for (final r in roles) {
        _memberships.add(_Membership(id, r, start));
      }
    }

    user(adminId, 'منى حسن', DemoAccounts.admin, [AppRole.admin]);
    user(specialistId, 'ليلى سامي', DemoAccounts.specialist, [
      AppRole.specialist,
    ]);
    user(leadId, 'كريم عادل', DemoAccounts.lead, [
      AppRole.admin,
      AppRole.specialist,
    ]);
    user(guardianId, 'هالة محمود', DemoAccounts.guardian, [AppRole.guardian]);
    user(guardianTwoId, 'أحمد فتحي', 'guardian.two@example.test', [
      AppRole.guardian,
    ]);
    user(specialistTwoId, 'ريم سعيد', 'specialist.two@example.test', [
      AppRole.specialist,
    ]);

    _Child child(String id, String name, int year, int month) {
      final c = _Child(
        id: id,
        displayName: name,
        numeralStyle: NumeralStyle.western,
        birthYear: year,
        birthMonth: month,
      );
      _children[id] = c;
      return c;
    }

    final nour = child(childNour, 'نور', 2019, 3)
      ..planStatus = PlanStatus.active
      ..lastActivityAt = _now().subtract(const Duration(hours: 20))
      ..lastSyncAt = _now().subtract(const Duration(hours: 19))
      ..contextMix = const ContextMix(home: 6, center: 4)
      ..comfort = const ComfortSettings(lowStimulation: true);
    nour.entries
      ..add(
        ProfileEntry(
          id: 'pe-1',
          skillId: 'COG.MEM',
          kind: ProfileEntryKind.strength,
          note: 'تتذكر الصور المألوفة بسهولة.',
          authorName: 'ليلى سامي',
          createdAt: start.add(const Duration(days: 3)),
        ),
      )
      ..add(
        ProfileEntry(
          id: 'pe-2',
          skillId: 'ATT.SUS',
          kind: ProfileEntryKind.difficulty,
          note: 'يحتاج إلى فترات قصيرة مع راحة.',
          authorName: 'ليلى سامي',
          createdAt: start.add(const Duration(days: 3)),
        ),
      );
    child(childSalma, 'سلمى', 2020, 7)
      ..planStatus = PlanStatus.draft
      ..contextMix = const ContextMix(home: 0, center: 2)
      ..lastActivityAt = _now().subtract(const Duration(days: 4))
      ..lastSyncAt = _now().subtract(const Duration(days: 4));
    // Youssef: empty profile, no assessment, no plan (D19).
    child(childYoussef, 'يوسف', 2021, 1);
    child(childMariam, 'مريم', 2018, 11).adminNote =
        'ملاحظة تجريبية: موافقة ورقية محفوظة في الملف.';

    _guardianLinks
      ..add(_Link(childNour, guardianId, start))
      ..add(_Link(childSalma, guardianId, start)) // siblings (FR-CP-02)
      ..add(_Link(childNour, guardianTwoId, start)) // two guardians
      ..add(_Link(childMariam, guardianTwoId, start));
    _assignments
      ..add(_Link(childNour, specialistId, start))
      ..add(_Link(childSalma, specialistId, start))
      ..add(_Link(childYoussef, specialistId, start))
      ..add(_Link(childMariam, leadId, start))
      ..add(_Link(childNour, specialistTwoId, start));
    _consents
      ..add(
        _Consent(
          childNour,
          guardianId,
          ConsentAction.given,
          start.add(const Duration(days: 1)),
        ),
      )
      ..add(
        _Consent(
          childMariam,
          guardianTwoId,
          ConsentAction.given,
          start.add(const Duration(days: 2)),
          onPaper: true,
        ),
      );

    _seedSpecialist(start);

    _invitations.add(
      _Invitation(
        id: 'inv-seed-1',
        email: 'new.specialist@example.test',
        role: AppRole.specialist,
        token: 'seed-token-pending',
        createdAt: _now().subtract(const Duration(hours: 5)),
        expiresAt: _now().add(const Duration(hours: 67)),
      ),
    );
    _invitations.add(
      _Invitation(
        id: 'inv-seed-2',
        email: 'parent.late@example.test',
        role: AppRole.guardian,
        token: 'seed-token-expired',
        createdAt: _now().subtract(const Duration(days: 5)),
        expiresAt: _now().subtract(const Duration(days: 2)),
      ),
    );
  }

  // --- helpers -------------------------------------------------------------

  @override
  DateTime _clock() => _now();

  @override
  Map<String, _User> get _userMap => _users;

  @override
  Map<String, _Child> get _childMap => _children;

  @override
  int get _unsyncedThreshold => _unsyncedHours;

  @override
  NewResultsWindow get _newResultsWindow => _resultsWindow;

  @override
  List<AuditEntry> get _auditEntries => _audit;

  @override
  List<_Membership> get _membershipList => _memberships;

  @override
  List<_Invitation> get _invitationList => _invitations;

  @override
  List<_Link> get _guardianLinkList => _guardianLinks;

  @override
  List<_Consent> get _consentList => _consents;

  @override
  void _requireAdminRole() => _requireAdmin();

  /// Makes [userId] the signed-in account without a password: tests of the
  /// authorization rules (e.g. a guardian account calling staff-only
  /// reads, FR-CP-07) and of parallel edits (FR-PL-07).
  @visibleForTesting
  void debugActAs(String userId) => _currentUserId = userId;

  @override
  Future<void> _delay() => latency == Duration.zero
      ? Future<void>.value()
      : Future<void>.delayed(latency);

  @override
  String _newId(String prefix) => '$prefix-${_ids++}';

  @override
  Set<AppRole> _rolesOf(String userId) => {
    for (final m in _memberships)
      if (m.userId == userId && m.revokedAt == null) m.role,
  };

  @override
  _User _me() {
    final id = _currentUserId;
    final user = id == null ? null : _users[id];
    if (user == null || !user.active) {
      throw const BackendException(
        BackendErrorKind.notAllowed,
        'not signed in',
      );
    }
    return user;
  }

  void _requireAdmin() {
    if (!_rolesOf(_me().id).contains(AppRole.admin)) {
      throw const BackendException(BackendErrorKind.notAllowed, 'admin only');
    }
  }

  void _requireSpecialist() {
    if (!_rolesOf(_me().id).contains(AppRole.specialist)) {
      throw const BackendException(
        BackendErrorKind.notAllowed,
        'specialist only',
      );
    }
  }

  @override
  bool _isAssigned(String childId, String userId) => _assignments.any(
    (a) => a.childId == childId && a.userId == userId && a.endedAt == null,
  );

  @override
  _Child _child(String id) {
    final c = _children[id];
    if (c == null) throw const BackendException(BackendErrorKind.notFound);
    return c;
  }

  @override
  void _log(String action, {String? target, String? child, String? purpose}) {
    _audit.add(
      AuditEntry(
        action: action,
        actorId: _currentUserId,
        at: _now(),
        targetId: target,
        childId: child,
        purpose: purpose,
      ),
    );
  }

  StaffUser _staff(_User u) => StaffUser(
    userId: u.id,
    displayName: u.displayName,
    email: u.email,
    uiLocale: u.uiLocale,
    roles: _rolesOf(u.id),
    centerId: centerId,
    centerName: _centerName,
  );

  // --- session -------------------------------------------------------------

  @override
  Future<StaffUser> signIn(String email, String password) async {
    await _delay();
    final key = email.trim().toLowerCase();
    final user = _users.values.where((u) => u.email == key).firstOrNull;
    if (user == null || user.password != password) {
      throw const BackendException(BackendErrorKind.invalidCredentials);
    }
    if (!user.active) {
      throw const BackendException(BackendErrorKind.accountDeactivated);
    }
    final staff = _staff(user);
    if (!staff.isStaff) {
      throw const BackendException(BackendErrorKind.notStaff);
    }
    _currentUserId = user.id;
    _log('auth.staff_signed_in', target: user.id);
    return staff;
  }

  @override
  Future<StaffUser?> restoreSession() async {
    await _delay();
    final id = _currentUserId;
    final user = id == null ? null : _users[id];
    if (user == null || !user.active) return null;
    final staff = _staff(user);
    return staff.isStaff ? staff : null;
  }

  @override
  Future<void> signOut() async {
    await _delay();
    _currentUserId = null;
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    await _delay();
  }

  @override
  Future<StaffUser> updateOwnProfile({
    String? displayName,
    String? uiLocale,
  }) async {
    await _delay();
    final me = _me();
    final name = displayName?.trim();
    if (name != null) {
      if (name.isEmpty || name.length > 80) {
        throw const BackendException(BackendErrorKind.invalidInput);
      }
      me.displayName = name;
    }
    if (uiLocale != null) me.uiLocale = uiLocale;
    return _staff(me);
  }

  @override
  Future<void> changePassword(String newPassword) async {
    await _delay();
    if (newPassword.length < 8) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    _me().password = newPassword;
  }

  @override
  Future<StaffUser?> acceptInvitation({
    required String token,
    required String email,
    required String password,
    required String displayName,
  }) async {
    await _delay();
    final inv = _invitations.where((i) => i.token == token).firstOrNull;
    if (inv == null) {
      throw const BackendException(BackendErrorKind.invitationNotFound);
    }
    if (inv.usedAt != null) {
      throw const BackendException(BackendErrorKind.invitationUsed);
    }
    if (!inv.expiresAt.isAfter(_now())) {
      throw const BackendException(BackendErrorKind.invitationExpired);
    }
    final key = email.trim().toLowerCase();
    if (inv.email != null && inv.email != key) {
      throw const BackendException(BackendErrorKind.invitationEmailMismatch);
    }
    if (password.length < 8 || displayName.trim().isEmpty) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    var user = _users.values.where((u) => u.email == key).firstOrNull;
    if (user == null) {
      user = _User(_newId('user'), displayName.trim(), key)
        ..password = password;
      _users[user.id] = user;
    } else if (user.password != password) {
      throw const BackendException(BackendErrorKind.invalidCredentials);
    }
    user.active = true;
    _currentUserId = user.id;
    if (!_rolesOf(user.id).contains(inv.role)) {
      _memberships.add(_Membership(user.id, inv.role, _now()));
      _log('membership.granted', target: user.id);
    }
    inv
      ..usedAt = _now()
      ..email = null;
    _log('invitation.used', target: inv.id);
    final staff = _staff(user);
    if (!staff.isStaff) {
      // A guardian uses the app, not the dashboard (FR-ID-05 mirrored).
      _currentUserId = null;
      return null;
    }
    return staff;
  }

  // --- W08 -----------------------------------------------------------------

  @override
  Future<List<AccountSummary>> listAccounts() async {
    await _delay();
    _requireAdmin();
    final ids = {for (final m in _memberships) m.userId};
    final list = [
      for (final id in ids)
        AccountSummary(
          userId: id,
          displayName: _users[id]!.displayName,
          email: _users[id]!.email,
          roles: _rolesOf(id),
          active: _users[id]!.active && _rolesOf(id).isNotEmpty,
          since: _memberships
              .where((m) => m.userId == id)
              .map((m) => m.grantedAt)
              .reduce((a, b) => a.isBefore(b) ? a : b),
        ),
    ]..sort((a, b) => a.displayName.compareTo(b.displayName));
    return list;
  }

  @override
  Future<List<InvitationInfo>> listInvitations() async {
    await _delay();
    _requireAdmin();
    return [
      for (final i in _invitations.reversed)
        InvitationInfo(
          id: i.id,
          email: i.email,
          role: i.role,
          createdAt: i.createdAt,
          expiresAt: i.expiresAt,
          usedAt: i.usedAt,
        ),
    ];
  }

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  InvitationTicket _issue(String email, AppRole role) {
    final key = email.trim().toLowerCase();
    if (!_emailPattern.hasMatch(key)) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    final token = List.generate(
      32,
      (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final inv = _Invitation(
      id: _newId('inv'),
      email: key,
      role: role,
      token: token,
      createdAt: _now(),
      expiresAt: _now().add(const Duration(hours: 72)),
    );
    _invitations.add(inv);
    _log('invitation.created', target: inv.id);
    return InvitationTicket(
      invitationId: inv.id,
      token: token,
      email: key,
      role: role,
      expiresAt: inv.expiresAt,
    );
  }

  _Invitation _openInvitation(String id) {
    final inv = _invitations.where((i) => i.id == id).firstOrNull;
    if (inv == null) throw const BackendException(BackendErrorKind.notFound);
    if (inv.usedAt != null) {
      throw const BackendException(BackendErrorKind.invitationUsed);
    }
    return inv;
  }

  @override
  Future<InvitationTicket> createInvitation(String email, AppRole role) async {
    await _delay();
    _requireAdmin();
    return _issue(email, role);
  }

  @override
  Future<InvitationTicket> resendInvitation(String invitationId) async {
    await _delay();
    _requireAdmin();
    final old = _openInvitation(invitationId);
    if (old.expiresAt.isAfter(_now())) old.expiresAt = _now();
    final ticket = _issue(old.email!, old.role);
    _log('invitation.resent', target: ticket.invitationId);
    return ticket;
  }

  @override
  Future<void> cancelInvitation(String invitationId) async {
    await _delay();
    _requireAdmin();
    final inv = _openInvitation(invitationId);
    if (inv.expiresAt.isAfter(_now())) inv.expiresAt = _now();
    _log('invitation.cancelled', target: inv.id);
  }

  @override
  Future<void> setAccountRoles(String userId, Set<AppRole> roles) async {
    await _delay();
    _requireAdmin();
    if (roles.isEmpty) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    if (!_memberships.any((m) => m.userId == userId)) {
      throw const BackendException(BackendErrorKind.notFound);
    }
    if (userId == _currentUserId && !roles.contains(AppRole.admin)) {
      throw const BackendException(BackendErrorKind.cannotChangeSelf);
    }
    for (final m in _memberships) {
      if (m.userId == userId &&
          m.revokedAt == null &&
          !roles.contains(m.role)) {
        m.revokedAt = _now();
        _log('membership.revoked', target: userId);
      }
    }
    for (final r in roles) {
      if (!_rolesOf(userId).contains(r)) {
        _memberships.add(_Membership(userId, r, _now()));
        _log('membership.granted', target: userId);
      }
    }
    _users[userId]!.active = true;
    _log('account.roles_changed', target: userId);
  }

  @override
  Future<void> deactivateAccount(String userId) async {
    await _delay();
    _requireAdmin();
    if (userId == _currentUserId) {
      throw const BackendException(BackendErrorKind.cannotChangeSelf);
    }
    final user = _users[userId];
    if (user == null) throw const BackendException(BackendErrorKind.notFound);
    for (final m in _memberships) {
      if (m.userId == userId && m.revokedAt == null) {
        m.revokedAt = _now();
        _log('membership.revoked', target: userId);
      }
    }
    user.active = false;
    _log('account.deactivated', target: userId);
  }

  // --- W09 -----------------------------------------------------------------

  @override
  Future<List<ChildSummary>> listCenterChildren() async {
    await _delay();
    _requireAdmin();
    return [for (final c in _children.values) c.summary]
      ..sort((a, b) => a.displayName.compareTo(b.displayName));
  }

  @override
  Future<ChildSummary> createChild(NewChild child) async {
    await _delay();
    _requireAdmin();
    final name = child.displayName.trim();
    if (name.isEmpty || name.length > 60) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    final c = _Child(
      id: _newId('child'),
      displayName: name,
      numeralStyle: child.numeralStyle,
      contentLocale: child.contentLocale,
      birthYear: child.birthYear,
      birthMonth: child.birthMonth,
    );
    _children[c.id] = c;
    _log('child.created', target: c.id, child: c.id);
    return c.summary;
  }

  List<LinkedPerson> _people(List<_Link> links, String childId) => [
    for (final l in links)
      if (l.childId == childId && l.endedAt == null)
        LinkedPerson(
          userId: l.userId,
          displayName: _users[l.userId]!.displayName,
          since: l.since,
        ),
  ];

  List<ConsentEntry> _consentFor(String childId) => [
    for (final g in _people(_guardianLinks, childId))
      () {
        final latest = _consents
            .where((c) => c.childId == childId && c.guardianId == g.userId)
            .fold<_Consent?>(
              null,
              (a, b) => a == null || b.at.isAfter(a.at) ? b : a,
            );
        return ConsentEntry(
          guardianUserId: g.userId,
          guardianName: g.displayName,
          action: latest?.action ?? ConsentAction.none,
          version: latest == null ? null : '2027-01',
          recordedAt: latest?.at,
          onPaper: latest?.onPaper ?? false,
        );
      }(),
  ];

  @override
  Future<ChildAdminDetail> childAdminDetail(String childId) async {
    await _delay();
    _requireAdmin();
    final c = _child(childId);
    return ChildAdminDetail(
      child: c.summary,
      guardians: _people(_guardianLinks, childId),
      specialists: _people(_assignments, childId),
      consent: _consentFor(childId),
      numeralStyle: c.numeralStyle,
      adminNote: c.adminNote,
      deletionRequested: c.deletionRequested,
    );
  }

  void _requireRole(String userId, AppRole role) {
    if (!_rolesOf(userId).contains(role)) {
      throw const BackendException(BackendErrorKind.invalidInput, 'wrong role');
    }
  }

  @override
  Future<void> linkGuardian(String childId, String guardianUserId) async {
    await _delay();
    _requireAdmin();
    _child(childId);
    _requireRole(guardianUserId, AppRole.guardian);
    if (_guardianLinks.any(
      (l) =>
          l.childId == childId &&
          l.userId == guardianUserId &&
          l.endedAt == null,
    )) {
      return;
    }
    _guardianLinks.add(_Link(childId, guardianUserId, _now()));
    _log('guardian.linked', target: guardianUserId, child: childId);
  }

  @override
  Future<void> unlinkGuardian(String childId, String guardianUserId) async {
    await _delay();
    _requireAdmin();
    for (final l in _guardianLinks) {
      if (l.childId == childId &&
          l.userId == guardianUserId &&
          l.endedAt == null) {
        l.endedAt = _now();
        _log('guardian.unlinked', target: guardianUserId, child: childId);
      }
    }
  }

  @override
  Future<void> assignSpecialist(String childId, String specialistUserId) async {
    await _delay();
    _requireAdmin();
    _child(childId);
    _requireRole(specialistUserId, AppRole.specialist);
    if (_isAssigned(childId, specialistUserId)) return;
    _assignments.add(_Link(childId, specialistUserId, _now()));
    _log('case.assigned', target: specialistUserId, child: childId);
  }

  @override
  Future<void> endAssignment(String childId, String specialistUserId) async {
    await _delay();
    _requireAdmin();
    for (final l in _assignments) {
      if (l.childId == childId &&
          l.userId == specialistUserId &&
          l.endedAt == null) {
        l.endedAt = _now();
        _log('case.ended', target: specialistUserId, child: childId);
      }
    }
  }

  @override
  Future<void> setChildActive(String childId, {required bool active}) async {
    await _delay();
    _requireAdmin();
    final c = _child(childId);
    if (c.deletionRequested) {
      throw const BackendException(
        BackendErrorKind.invalidInput,
        'deletion pending',
      );
    }
    c.status = active ? ChildStatus.active : ChildStatus.deactivated;
    _log(
      active ? 'child.updated' : 'child.deactivated',
      target: childId,
      child: childId,
    );
  }

  @override
  Future<void> requestChildDeletion(String childId) async {
    await _delay();
    _requireAdmin();
    final c = _child(childId)
      ..deletionRequested = true
      ..status = ChildStatus.deletionPending;
    _log('deletion.requested', target: c.id, child: c.id);
  }

  @override
  Future<Set<String>> childrenWithoutConsent() async {
    await _delay();
    _requireAdmin();
    return {
      for (final c in _children.values)
        if (!_consentFor(c.id).any((e) => e.action == ConsentAction.given))
          c.id,
    };
  }

  @override
  Future<CenterSettings> centerSettings() async {
    await _delay();
    _me();
    return CenterSettings(
      centerName: _centerName,
      defaultLocale: _defaultLocale,
      defaultNumeralStyle: _defaultNumerals,
      unsyncedThresholdHours: _unsyncedHours,
      newResultsWindow: _resultsWindow,
    );
  }

  @override
  Future<CenterSettings> updateCenterSettings(CenterSettings settings) async {
    await _delay();
    _requireAdmin();
    final name = settings.centerName.trim();
    if (name.isEmpty || settings.unsyncedThresholdHours < 1) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    if (name != _centerName) _log('center.changed', target: centerId);
    _centerName = name;
    _defaultLocale = settings.defaultLocale;
    _defaultNumerals = settings.defaultNumeralStyle;
    _unsyncedHours = settings.unsyncedThresholdHours;
    _resultsWindow = settings.newResultsWindow;
    _log('center.settings_changed', target: centerId);
    return centerSettings();
  }

  /// Default numeral style for new children (FR-AD-05, D16).
  NumeralStyle get defaultNumeralStyle => _defaultNumerals;

  // --- W02 / W03 -----------------------------------------------------------

  @override
  Future<List<ChildSummary>> listAssignedChildren() async {
    await _delay();
    _requireSpecialist();
    final me = _me().id;
    return [
      for (final c in _children.values)
        if (c.status == ChildStatus.active && _isAssigned(c.id, me)) c.summary,
    ]..sort((a, b) => a.displayName.compareTo(b.displayName));
  }

  @override
  Future<ChildProfile> openChildProfile(
    String childId, {
    AccessPurpose? purpose,
  }) async {
    await _delay();
    final me = _me().id;
    final c = _child(childId);
    final roles = _rolesOf(me);
    final assigned =
        roles.contains(AppRole.specialist) && _isAssigned(childId, me);
    if (assigned) {
      _log('profile.opened', target: childId, child: childId);
    } else if (roles.contains(AppRole.admin)) {
      if (purpose == null) {
        throw const BackendException(BackendErrorKind.purposeRequired);
      }
      final note = purpose.note?.trim() ?? '';
      if (purpose.purpose.requiresNote && note.isEmpty) {
        throw const BackendException(
          BackendErrorKind.invalidInput,
          'note required (D41)',
        );
      }
      _log(
        'clinical.read',
        target: childId,
        child: childId,
        purpose: purpose.purpose.code,
      );
      _clinicalReads.add(childId);
    } else {
      throw const BackendException(BackendErrorKind.notAllowed);
    }
    return ChildProfile(
      child: c.summary,
      entries: List.unmodifiable(c.entries),
      comfort: c.comfort,
      accommodations: Accommodations(
        tapToPlace: c.tapToPlace,
        numeralStyle: c.numeralStyle,
      ),
      contextMix: c.contextMix,
      planStatus: c.planStatus,
      lastActivityAt: c.lastActivityAt,
      lastSyncAt: c.lastSyncAt,
      readOnly: !assigned,
    );
  }

  @override
  Future<List<String>> skillIds() async {
    await _delay();
    return _skills;
  }

  @override
  _Child _assignedChild(String childId) {
    final me = _me().id;
    if (!_isAssigned(childId, me) ||
        !_rolesOf(me).contains(AppRole.specialist)) {
      throw const BackendException(BackendErrorKind.notAllowed);
    }
    return _child(childId);
  }

  @override
  Future<ProfileEntry> addProfileEntry(
    String childId, {
    required String skillId,
    required ProfileEntryKind kind,
    String? note,
  }) async {
    await _delay();
    final c = _assignedChild(childId);
    if (!_skills.contains(skillId)) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    final trimmed = note?.trim();
    final entry = ProfileEntry(
      id: _newId('pe'),
      skillId: skillId,
      kind: kind,
      note: trimmed == null || trimmed.isEmpty ? null : trimmed,
      authorName: _me().displayName,
      createdAt: _now(),
    );
    c.entries.add(entry);
    return entry;
  }

  @override
  Future<void> removeProfileEntry(String childId, String entryId) async {
    await _delay();
    _assignedChild(childId).entries.removeWhere((e) => e.id == entryId);
  }

  @override
  Future<void> updateComfort(String childId, ComfortSettings comfort) async {
    await _delay();
    _assignedChild(childId).comfort = comfort;
    _log('settings.comfort_changed', target: childId, child: childId);
  }

  @override
  Future<void> updateAccommodations(
    String childId,
    Accommodations value,
  ) async {
    await _delay();
    _assignedChild(childId)
      ..numeralStyle = value.numeralStyle
      ..tapToPlace = value.tapToPlace;
    _log('settings.accommodation_changed', target: childId, child: childId);
  }
}
