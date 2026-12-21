// BK-087: guardian notifications A08 with FICTIONAL data
// (FakeNotificationsRepository): list and unread count, mark read, open
// the right page, kinds, quiet hours (also overnight), phone alerts behind
// a no-op channel [pending D30/D7] with a generic preview (FR-NT-03), the
// Supabase repository on a fake transport. BK-088 (FR-RP-03): the parent
// summary holds released items only and the non-diagnostic notice.
import 'package:benaa_app/src/features/notifications/notification_models.dart';
import 'package:benaa_app/src/features/notifications/notifications_providers.dart';
import 'package:benaa_app/src/features/notifications/notifications_repository.dart';
import 'package:benaa_app/src/features/notifications/push_delivery.dart';
import 'package:benaa_app/src/features/parent/fake_parent_repository.dart';
import 'package:benaa_app/src/features/parent/parent_export_screen.dart';
import 'package:benaa_data/benaa_data.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk075_077_parent_test.dart' show pumpParent;
import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

class _RecordingPush implements PushDelivery {
  final List<PushMessage> sent = [];

  @override
  bool get available => true;

  @override
  Future<void> deliver(PushMessage message) async => sent.add(message);
}

class _Tokens implements SessionTokens {
  @override
  Future<String?> accessToken() async => 'token';

  @override
  Future<String?> refresh() async => null;
}

class _Transport implements RpcTransport {
  _Transport(this.reply);

  final Object? Function(String function, Map<String, Object?> params) reply;
  final List<(String, Map<String, Object?>)> calls = [];

  @override
  Future<RpcResponse> call(
    String function,
    Map<String, Object?> params, {
    required String accessToken,
  }) async {
    calls.add((function, params));
    return RpcResponse(200, reply(function, params));
  }
}

void main() {
  group('quiet hours and phone alerts (FR-NT-02, FR-NT-03)', () {
    const prefs = NotificationPrefs(pushEnabled: true);
    final n = GuardianNotification(
      id: 'n1',
      childRef: FakeParentRepository.sara,
      kind: NotificationKind.noteShared,
      createdAt: DateTime.utc(2027, 2, 3),
    );

    test('20:00 – 08:00 spans midnight; same start and end is invalid', () {
      expect(prefs.isQuiet(DateTime(2027, 2, 3, 21)), isTrue);
      expect(prefs.isQuiet(DateTime(2027, 2, 3, 7, 59)), isTrue);
      expect(prefs.isQuiet(DateTime(2027, 2, 3, 8)), isFalse);
      expect(prefs.isQuiet(DateTime(2027, 2, 3, 12)), isFalse);
      expect(
        prefs.quietEndAfter(DateTime(2027, 2, 3, 21)),
        DateTime(2027, 2, 4, 8),
      );
      final day = prefs.copyWith(
        quietStart: const DayTime(13, 0),
        quietEnd: const DayTime(15, 0),
      );
      expect(day.isQuiet(DateTime(2027, 2, 3, 14)), isTrue);
      expect(day.isQuiet(DateTime(2027, 2, 3, 21)), isFalse);
      expect(
        prefs.copyWith(quietEnd: const DayTime(20, 0)).validQuietHours,
        isFalse,
      );
      expect(DayTime.parse('24:00'), isNull);
      expect(DayTime.parse('07:30'), const DayTime(7, 30));
    });

    test('decisions: off, kind off, quiet, read, send', () {
      final noon = DateTime(2027, 2, 3, 12);
      expect(
        decidePush(n, const NotificationPrefs(), noon),
        PushDecision.skipPushOff,
      );
      expect(
        decidePush(n, prefs.copyWith(notesShared: false), noon),
        PushDecision.skipKindOff,
      );
      expect(
        decidePush(n, prefs, DateTime(2027, 2, 3, 22)),
        PushDecision.deferUntilQuietEnd,
      );
      expect(decidePush(n.markedRead(), prefs, noon), PushDecision.skipRead);
      expect(decidePush(n, prefs, noon), PushDecision.send);
    });

    test('the default channel sends nothing [pending D30/D7]; a channel '
        'gets only the generic sentence', () async {
      final noon = DateTime(2027, 2, 3, 12);
      expect(const NoopPushDelivery().available, isFalse);
      expect(
        await dispatchPush(
          notifications: [n],
          prefs: prefs,
          local: noon,
          delivery: const NoopPushDelivery(),
          title: 'Benaa',
          genericBody: 'x',
        ),
        isEmpty,
      );
      for (final code in ['ar', 'en']) {
        final l10n = lookupAppLocalizations(Locale(code));
        final push = _RecordingPush();
        await dispatchPush(
          notifications: [n],
          prefs: prefs,
          local: noon,
          delivery: push,
          title: l10n.parentNotifTitle,
          genericBody: l10n.parentPushPreview,
        );
        final body = push.sent.single.body;
        expect(body, l10n.parentPushPreview);
        // No child name in a preview (FR-NT-03).
        for (final name in ['سارة', 'Sara', 'يوسف', 'Youssef']) {
          expect(body.contains(name), isFalse);
        }
      }
    });
  });

  group('repositories', () {
    test('fake: mark read, kinds filter the list', () async {
      final repo = FakeNotificationsRepository(
        now: () => DateTime(2027, 2, 3, 10),
      );
      final all = await repo.list();
      expect(all.where((n) => !n.read), hasLength(2));
      await repo.markRead([all.first.id]);
      expect((await repo.list()).where((n) => !n.read), hasLength(1));
      await repo.markRead();
      expect((await repo.list()).every((n) => n.read), isTrue);
      await repo.savePrefs(const NotificationPrefs(homeActivities: false));
      expect(
        (await repo.list()).any((n) => n.kind == NotificationKind.homeActivity),
        isFalse,
      );
    });

    test('supabase: RPC names, params and parsing', () async {
      final transport = _Transport(
        (f, p) => switch (f) {
          'guardian_notifications' => [
            {
              'id': 'n1',
              'childRef': 'c1',
              'kind': 'plan_changed',
              'targetId': 'v1',
              'createdAt': '2027-02-03T08:00:00Z',
              'read': false,
            },
            {'id': 'bad'},
          ],
          'guardian_mark_notifications_read' => 1,
          _ => {...?(p['p_prefs'] as Map?), 'quietStart': '21:30'},
        },
      );
      final repo = SupabaseNotificationsRepository(
        transport: transport,
        tokens: _Tokens(),
      );
      final list = await repo.list(limit: 10);
      expect(list.single.kind, NotificationKind.planChanged);
      expect(transport.calls.last.$2, {'p_limit': 10});
      await repo.markRead(['n1']);
      expect(transport.calls.last.$1, 'guardian_mark_notifications_read');
      expect(transport.calls.last.$2, {
        'p_ids': ['n1'],
      });
      final saved = await repo.savePrefs(
        const NotificationPrefs(pushEnabled: true),
      );
      expect(saved.pushEnabled, isTrue);
      expect(saved.quietStart, const DayTime(21, 30));
      expect((transport.calls.last.$2['p_prefs']! as Map)['quietEnd'], '08:00');
    });
  });

  group('A08 screen', () {
    testWidgets('P01 tile shows unread; A08 lists, marks read and opens the '
        'page of the notification', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.portrait);
      final h = await pumpParent(tester);
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.parentNotifUnread(2)), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('parentNavNotifications')));
      expect(find.byKey(const Key('notificationsScreen')), findsOneWidget);
      expect(find.byKey(const Key('notifNew_n-demo-0004')), findsOneWidget);
      expect(find.byKey(const Key('notifNew_n-demo-0002')), findsNothing);

      await tapVisible(tester, find.byKey(const Key('notif_n-demo-0003')));
      expect(find.byKey(const Key('parentNotesScreen')), findsOneWidget);
      final repo = h.container.read(
        notificationsRepositoryProvider,
      ) as FakeNotificationsRepository;
      expect(
        (await repo.list()).firstWhere((n) => n.id == 'n-demo-0003').read,
        isTrue,
      );
    });

    testWidgets('mark all read; preferences; push pending; quiet hours', (
      tester,
    ) async {
      setDevice(tester, _device('iphone'), Orientation.portrait);
      final h = await pumpParent(tester, location: '/parent/notifications');
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tapVisible(tester, find.byKey(const Key('notifMarkAllRead')));
      expect(find.text(l10n.parentNotifUnread(0)), findsOneWidget);
      expect(find.byKey(const Key('notifMarkAllRead')), findsNothing);

      expect(find.byKey(const Key('notifPushPending')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('notifPrefPush')));
      await tapVisible(tester, find.byKey(const Key('notifPrefHome')));
      final repo = h.container.read(
        notificationsRepositoryProvider,
      ) as FakeNotificationsRepository;
      final saved = await repo.prefs();
      expect(saved.pushEnabled, isTrue);
      expect(saved.homeActivities, isFalse);
      expect(find.byKey(const Key('notif_n-demo-0004')), findsNothing);

      expect(find.byKey(const Key('notifQuietFrom')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('notifPrefQuiet')));
      expect(find.byKey(const Key('notifQuietFrom')), findsNothing);
      expect((await repo.prefs()).quietEnabled, isFalse);
    });

    testWidgets('Arabic: unread count uses the plural forms', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.portrait);
      await pumpParent(
        tester,
        location: '/parent/notifications',
        locale: const Locale('ar'),
      );
      final l10n = lookupAppLocalizations(const Locale('ar'));
      expect(find.text(l10n.parentNotifUnread(2)), findsOneWidget);
      expect(l10n.parentNotifUnread(2), isNot(l10n.parentNotifUnread(3)));
      expect(l10n.parentNotifUnread(3), contains('3'));
      expect(l10n.parentNotifUnread(11), isNot(l10n.parentNotifUnread(3)));
    });
  });

  group('parent summary (FR-RP-03)', () {
    testWidgets('P03 opens the summary: released items, notice, copy', (
      tester,
    ) async {
      setDevice(tester, _device('iphone'), Orientation.portrait);
      await pumpParent(tester, location: '/parent/progress');
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tapVisible(tester, find.byKey(const Key('parentExportOpen')));
      expect(find.byKey(const Key('parentExportScreen')), findsOneWidget);
      final text = tester
          .widget<SelectableText>(
            find.descendant(
              of: find.byKey(const Key('parentExportText')),
              matching: find.byType(SelectableText),
            ),
          )
          .data!;
      expect(text, contains(l10n.parentNotDiagnosis));
      expect(text, isNot(contains('%')));
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      await tapVisible(tester, find.byKey(const Key('parentExportCopy')));
      expect(copied, text);
      expect(find.text(l10n.parentExportCopied), findsOneWidget);
    });

    test('summary text: heading, items, notice', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final text = parentExportText(
        l10n: l10n,
        languageCode: 'en',
        childName: 'Sara',
        madeOn: DateTime(2027, 2, 3),
        releases: const [],
      );
      expect(text, startsWith(l10n.parentExportHeading('Sara')));
      expect(text, contains('3/2/2027'));
      expect(text.trim(), endsWith(l10n.parentNotDiagnosis));
    });
  });
}
