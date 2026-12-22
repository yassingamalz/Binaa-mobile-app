/// Where A08 reads and writes guardian notifications (BK-087).
///
/// - [SupabaseNotificationsRepository]: the RPCs `guardian_notifications`,
///   `guardian_mark_notifications_read`, `guardian_notification_prefs` and
///   `guardian_set_notification_prefs` (migration 20261221800002) as the
///   signed-in guardian **[Assumption – pending D7]**.
/// - [FakeNotificationsRepository]: FICTIONAL notifications for the demo
///   build, tests and goldens.
library;

import 'package:binaa_data/binaa_data.dart';

import '../parent/fake_parent_repository.dart';
import '../parent/parent_repository.dart'
    show ParentDataException, ParentDataFailure;
import 'notification_models.dart';

abstract interface class NotificationsRepository {
  /// The newest notifications of the signed-in guardian (all children).
  Future<List<GuardianNotification>> list({int limit = 50});

  /// Marks [ids] (all when null) as read.
  Future<void> markRead([List<String>? ids]);

  Future<NotificationPrefs> prefs();

  Future<NotificationPrefs> savePrefs(NotificationPrefs prefs);
}

/// The notification RPCs of the backend.
class SupabaseNotificationsRepository implements NotificationsRepository {
  SupabaseNotificationsRepository({
    required this._transport,
    required this._tokens,
  });

  final RpcTransport _transport;
  final SessionTokens _tokens;

  Future<Object?> _call(String function, Map<String, Object?> params) async {
    var token = await _tokens.accessToken();
    if (token == null) {
      throw const ParentDataException(ParentDataFailure.notAllowed);
    }
    try {
      var response = await _transport.call(
        function,
        params,
        accessToken: token,
      );
      if (response.statusCode == 401) {
        token = await _tokens.refresh();
        if (token == null) {
          throw const ParentDataException(ParentDataFailure.notAllowed);
        }
        response = await _transport.call(function, params, accessToken: token);
      }
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw const ParentDataException(ParentDataFailure.notAllowed);
      }
      if (!response.isSuccess) {
        final body = response.body;
        if (body is Map && body['code'] == '42501') {
          throw const ParentDataException(ParentDataFailure.notAllowed);
        }
        throw const ParentDataException(ParentDataFailure.server);
      }
      return response.body;
    } on RpcTransportException {
      throw const ParentDataException(ParentDataFailure.offline);
    }
  }

  @override
  Future<List<GuardianNotification>> list({int limit = 50}) async {
    final body = await _call('guardian_notifications', {'p_limit': limit});
    if (body is! List) {
      throw const ParentDataException(ParentDataFailure.server);
    }
    return [for (final e in body) ?GuardianNotification.fromJson(e)];
  }

  @override
  Future<void> markRead([List<String>? ids]) async {
    await _call('guardian_mark_notifications_read', {'p_ids': ids});
  }

  @override
  Future<NotificationPrefs> prefs() async {
    final body = await _call('guardian_notification_prefs', const {});
    if (body is! Map) {
      throw const ParentDataException(ParentDataFailure.server);
    }
    return NotificationPrefs.fromJson(body);
  }

  @override
  Future<NotificationPrefs> savePrefs(NotificationPrefs prefs) async {
    final body = await _call('guardian_set_notification_prefs', {
      'p_prefs': prefs.toJson(),
    });
    if (body is! Map) {
      throw const ParentDataException(ParentDataFailure.server);
    }
    return NotificationPrefs.fromJson(body);
  }
}

/// [NotificationsRepository] with FICTIONAL notifications in memory: one of
/// each kind of the plan and one message (BK-030) for the demo guardian's children, the two newest unread.
class FakeNotificationsRepository implements NotificationsRepository {
  FakeNotificationsRepository({DateTime Function()? now, this.failWith})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  /// Makes every call fail (error states in tests).
  ParentDataFailure? failWith;

  List<GuardianNotification>? _items;
  NotificationPrefs _prefs = const NotificationPrefs();

  List<GuardianNotification> get _list => _items ??= _seed(_now());

  static List<GuardianNotification> _seed(DateTime now) => [
    GuardianNotification(
      id: 'n-demo-0004',
      childRef: FakeParentRepository.sara,
      kind: NotificationKind.homeActivity,
      targetId: 'a-demo-0001',
      createdAt: now.subtract(const Duration(hours: 2)),
    ),
    GuardianNotification(
      id: 'n-demo-0003',
      childRef: FakeParentRepository.sara,
      kind: NotificationKind.noteShared,
      createdAt: now.subtract(const Duration(days: 1, hours: 3)),
    ),
    GuardianNotification(
      id: 'n-demo-0005',
      childRef: FakeParentRepository.sara,
      kind: NotificationKind.message,
      targetId: 'm-demo-0001',
      createdAt: now.subtract(const Duration(days: 2)),
      read: true,
    ),
    GuardianNotification(
      id: 'n-demo-0002',
      childRef: FakeParentRepository.youssef,
      kind: NotificationKind.progressShared,
      createdAt: now.subtract(const Duration(days: 3)),
      read: true,
    ),
    GuardianNotification(
      id: 'n-demo-0001',
      childRef: FakeParentRepository.sara,
      kind: NotificationKind.planChanged,
      createdAt: now.subtract(const Duration(days: 6)),
      read: true,
    ),
  ];

  void _check() {
    if (failWith case final f?) throw ParentDataException(f);
  }

  @override
  Future<List<GuardianNotification>> list({int limit = 50}) async {
    _check();
    return [
      for (final n in _list.take(limit))
        if (_prefs.wants(n.kind)) n,
    ];
  }

  @override
  Future<void> markRead([List<String>? ids]) async {
    _check();
    _items = [
      for (final n in _list)
        if (ids == null || ids.contains(n.id)) n.markedRead() else n,
    ];
  }

  @override
  Future<NotificationPrefs> prefs() async {
    _check();
    return _prefs;
  }

  @override
  Future<NotificationPrefs> savePrefs(NotificationPrefs prefs) async {
    _check();
    if (!prefs.validQuietHours) {
      throw const ParentDataException(ParentDataFailure.server);
    }
    return _prefs = prefs;
  }
}
