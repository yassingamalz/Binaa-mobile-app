// BK-030 (D81): contact with the center in the parent area, P06, with
// FICTIONAL content (FakeCommRepository): hub counts, announcements,
// messages, appointments, documents and forms; not for emergencies and who
// reads; offline copy and sending without a connection; consent withdrawn;
// notifications; large text; the Supabase repository on a fake transport.
import 'package:binaa_app/src/features/communication/comm_models.dart';
import 'package:binaa_app/src/features/communication/comm_providers.dart';
import 'package:binaa_app/src/features/communication/comm_repository.dart';
import 'package:binaa_app/src/features/communication/fake_comm_repository.dart';
import 'package:binaa_app/src/features/notifications/notification_models.dart';
import 'package:binaa_app/src/features/notifications/notifications_screen.dart';
import 'package:binaa_app/src/features/parent/fake_parent_repository.dart';
import 'package:binaa_app/src/features/parent/parent_providers.dart';
import 'package:binaa_app/src/features/parent/parent_repository.dart';
import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk075_077_parent_test.dart' show ParentHarness, pumpParent;
import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';

const _sara = FakeParentRepository.sara;
final _en = lookupAppLocalizations(const Locale('en'));

void _phone(WidgetTester tester, [String id = 'iphone']) => setDevice(
  tester,
  testDevices.firstWhere((d) => d.id == id),
  Orientation.portrait,
);

FakeCommRepository _fake(ParentHarness h) =>
    (h.container.read(commRepositoryProvider) as CachedCommRepository).inner
        as FakeCommRepository;

Finder _key(String key) => find.byKey(Key(key));

class _Tokens implements SessionTokens {
  int refreshes = 0;

  @override
  Future<String?> accessToken() async => 'token';

  @override
  Future<String?> refresh() async {
    refreshes++;
    return 'token2';
  }
}

class _Backend implements RpcTransport, StorageLinks {
  _Backend(this.reply);

  RpcResponse Function(String function, String token) reply;
  final List<(String, Map<String, Object?>)> calls = [];

  @override
  Future<RpcResponse> call(
    String function,
    Map<String, Object?> params, {
    required String accessToken,
  }) async {
    calls.add((function, params));
    return reply(function, accessToken);
  }

  @override
  Future<RpcResponse> sign(
    String bucket,
    String path, {
    required String accessToken,
    Duration validFor = const Duration(minutes: 1),
  }) async {
    calls.add(('sign', {'bucket': bucket, 'path': path}));
    return reply('sign', accessToken);
  }
}

void main() {
  group('hub P06', () {
    testWidgets('counts what is new; opening a page marks it as read', (
      tester,
    ) async {
      _phone(tester);
      final h = await pumpParent(tester, location: '/parent/communication');
      expect(find.text(_en.commHomeAbout('سارة')), findsOneWidget);
      // Announcements and messages: one new each; documents: one unread
      // file and one form to fill in.
      expect(find.text(_en.commUnread(1)), findsNWidgets(2));
      expect(find.text(_en.commUnread(2)), findsOneWidget);
      expect(find.text(_en.commWaiting(1)), findsOneWidget);

      await tapVisible(tester, _key('commAnnouncementsTile'));
      expect(_key('commAnnouncementsScreen'), findsOneWidget);
      expect(find.text(_en.commNew), findsOneWidget);
      // Only written in Arabic: shown in Arabic in the English app.
      expect(find.text('يوم مفتوح للعائلات'), findsOneWidget);
      await tester.tap(_key('adultBackButton'));
      await settle(tester);
      expect(_fake(h).marked[CommReadKind.announcement], {'n-demo-0002'});
      expect(find.text(_en.commUnread(0)), findsOneWidget);
      expect(find.text(_en.commUnread(1)), findsOneWidget);
    });

    testWidgets('the tile opens it; the child area has no way into it', (
      tester,
    ) async {
      _phone(tester);
      await pumpParent(tester);
      await tapVisible(tester, _key('parentNavCommunication'));
      expect(_key('commHomeScreen'), findsOneWidget);
      for (final tile in [
        'commMessages',
        'commAppointments',
        'commDocuments',
      ]) {
        await tapVisible(tester, _key('${tile}Tile'));
        expect(_key('${tile}Screen'), findsOneWidget, reason: tile);
        await tester.tap(_key('adultBackButton'));
        await settle(tester);
      }
      expect(_key('commHomeScreen'), findsOneWidget);
    });
  });

  group('messages', () {
    testWidgets('says what it is not for and who reads; sends once', (
      tester,
    ) async {
      _phone(tester);
      final h = await pumpParent(
        tester,
        location: '/parent/communication/messages',
      );
      expect(find.text(_en.commNotUrgent), findsOneWidget);
      expect(find.text(_en.commReaders('أخصائية تجريبية')), findsOneWidget);
      expect(find.text(_en.commReadersAdmin), findsOneWidget);

      // An empty message is not sent.
      await tapVisible(tester, _key('commSendButton'));
      expect(find.text(_en.commSent), findsNothing);

      // Without a connection: said, and the text stays in the field.
      _fake(h).failWith = CommFailure.offline;
      await tester.enterText(find.byType(TextField), 'A fictional question');
      await settle(tester);
      await tapVisible(tester, _key('commSendButton'));
      expect(find.text(_en.commErrorOffline), findsOneWidget);
      expect(find.text('A fictional question'), findsOneWidget);

      _fake(h).failWith = null;
      await tapVisible(tester, _key('commSendButton'));
      final sent = (await _fake(h).overview(_sara)).messages;
      expect(sent.first.body, 'A fictional question');
      expect(sent, hasLength(4));
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(find.text('A fictional question'), findsOneWidget);
    });

    testWidgets('consent withdrawn: reading stays, sending is closed', (
      tester,
    ) async {
      _phone(tester);
      final h = await pumpParent(tester, location: '/parent/communication');
      _fake(h).blocked = 'consent';
      h.container.invalidate(commOverviewProvider);
      await settle(tester);
      await tapVisible(tester, _key('commMessagesTile'));
      expect(find.text(_en.commBlockedConsent), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(_key('commMessage_m-demo-0001'), findsOneWidget);
    });

    testWidgets('a child without a specialist: the administration answers '
        '(D83)', (tester) async {
      _phone(tester);
      final h = await pumpParent(tester, location: '/parent/communication');
      h.container
          .read(selectedParentChildRefProvider.notifier)
          .select(FakeParentRepository.youssef);
      await settle(tester);
      await tapVisible(tester, _key('commMessagesTile'));
      expect(find.text(_en.commReadersOnlyAdmin), findsOneWidget);
      expect(find.text(_en.commReadersAdmin), findsNothing);
      expect(find.text(_en.commNobodyAnswers), findsNothing);
      expect(
        find.descendant(
          of: _key('commMessage_m-demo-0005'),
          matching: find.text(_en.commAdministration),
        ),
        findsOneWidget,
      );
      expect(find.text(_en.commOtherGuardian), findsNothing);
      await tester.enterText(find.byType(TextField), 'A fictional question');
      await settle(tester);
      await tapVisible(tester, _key('commSendButton'));
      final sent = await _fake(h).overview(FakeParentRepository.youssef);
      expect(sent.messages.first.body, 'A fictional question');
    });

    testWidgets('nobody at the center can answer: said, no field', (
      tester,
    ) async {
      _phone(tester);
      final h = await pumpParent(tester, location: '/parent/communication');
      _fake(h).administration = false;
      h.container.invalidate(commOverviewProvider);
      h.container
          .read(selectedParentChildRefProvider.notifier)
          .select(FakeParentRepository.youssef);
      await settle(tester);
      await tapVisible(tester, _key('commMessagesTile'));
      expect(find.text(_en.commNobodyAnswers), findsOneWidget);
      expect(_key('commReaders'), findsNothing);
      expect(find.byType(TextField), findsNothing);
    });
  });

  group('appointments', () {
    testWidgets('confirm', (tester) async {
      _phone(tester);
      final h = await pumpParent(
        tester,
        location: '/parent/communication/appointments',
      );
      expect(find.text(_en.commStatusProposed), findsOneWidget);
      expect(find.text(_en.commPast), findsOneWidget);
      await tapVisible(tester, _key('commConfirm_t-demo-0002'));
      final a = (await _fake(h).overview(_sara)).appointments[1];
      expect(a.status, AppointmentStatus.confirmed);
      expect(find.text(_en.commStatusProposed), findsNothing);
    });

    testWidgets('ask for another time; a changed one is shown again', (
      tester,
    ) async {
      _phone(tester);
      final h = await pumpParent(
        tester,
        location: '/parent/communication/appointments',
      );
      await tapVisible(tester, _key('commAskChange_t-demo-0002'));
      await tapVisible(tester, _key('commReason_otherTime'));
      await tester.enterText(find.byType(TextField), 'After five');
      await settle(tester);
      await tapVisible(tester, _key('commSendRequest'));
      final a = (await _fake(h).overview(_sara)).appointments[1];
      expect(a.status, AppointmentStatus.changeRequested);
      expect(a.changeReason, AppointmentChangeReason.otherTime);
      expect(a.changeNote, 'After five');
      expect(find.text(_en.commStatusChange), findsOneWidget);

      _fake(h).failWith = CommFailure.changed;
      await tapVisible(tester, _key('commAskChange_t-demo-0003'));
      await tapVisible(tester, _key('commSendRequest'));
      expect(find.text(_en.commErrorChanged), findsOneWidget);
    });
  });

  group('documents and forms', () {
    testWidgets('opens the file through the link; the demo has none', (
      tester,
    ) async {
      _phone(tester);
      final opened = <Uri>[];
      final h = await pumpParent(
        tester,
        location: '/parent/communication/documents',
        overrides: [
          commFileOpenerProvider.overrideWithValue((uri) async {
            opened.add(uri);
            return true;
          }),
        ],
      );
      await tapVisible(tester, _key('commOpen_d-demo-0002'));
      expect(find.text(_en.commFileDemo), findsOneWidget);
      expect(_fake(h).marked[CommReadKind.document], {'d-demo-0002'});
      expect(find.text(_en.commNew), findsNothing);

      _fake(h).link = Uri.parse('https://files.example.test/x');
      await tapVisible(tester, _key('commOpen_d-demo-0001'));
      expect(opened, [_fake(h).link]);

      _fake(h).failWith = CommFailure.offline;
      await tapVisible(tester, _key('commOpen_d-demo-0001'));
      expect(find.text(_en.commErrorOpenOffline), findsOneWidget);
    });

    testWidgets('a form: required answers, sent once, then read-only', (
      tester,
    ) async {
      _phone(tester);
      final h = await pumpParent(
        tester,
        location: '/parent/communication/documents',
      );
      await tapVisible(tester, _key('commForm_f-demo-0001'));
      expect(_key('commFormScreen'), findsOneWidget);
      await tapVisible(tester, _key('commFormSend'));
      expect(find.text(_en.commFormQuestionMissing), findsNWidgets(2));
      await tapVisible(tester, _key('commAnswer_q1_true'));
      await tapVisible(tester, _key('commAnswer_q2_b'));
      expect(find.text(_en.commFormQuestionMissing), findsNothing);
      await tapVisible(tester, _key('commFormSend'));
      expect(_key('commFormSent'), findsOneWidget);
      expect(_key('commFormSend'), findsNothing);
      expect(find.text('Afternoon'), findsOneWidget);
      expect(find.text(_en.commFormNoAnswer), findsOneWidget);
      expect((await _fake(h).overview(_sara)).forms.single.answers, {
        'q1': true,
        'q2': 'b',
      });
    });
  });

  testWidgets('offline: the last content is read, and said so', (tester) async {
    _phone(tester);
    final h = await pumpParent(tester, location: '/parent/communication');
    _fake(h).failWith = CommFailure.offline;
    h.container.invalidate(commOverviewProvider);
    await settle(tester);
    expect(find.text(_en.commOfflineCached), findsOneWidget);
    await tapVisible(tester, _key('commMessagesTile'));
    expect(_key('commMessage_m-demo-0001'), findsOneWidget);
  });

  testWidgets('nothing kept and no connection: calm error, try again', (
    tester,
  ) async {
    _phone(tester);
    final h = await pumpParent(tester);
    _fake(h).failWith = CommFailure.offline;
    await tapVisible(tester, _key('parentNavCommunication'));
    expect(find.text(_en.parentLoadError), findsOneWidget);
    _fake(h).failWith = null;
    await tapVisible(tester, _key('parentRetry'));
    expect(_key('commMessagesTile'), findsOneWidget);
  });

  group('notifications A08', () {
    test('the new kinds: one switch, fixed sentences without content', () {
      const kinds = [
        NotificationKind.announcement,
        NotificationKind.message,
        NotificationKind.appointment,
        NotificationKind.document,
      ];
      const off = NotificationPrefs(centerContact: false);
      for (final k in kinds) {
        expect(NotificationKind.fromWire(k.wire), k);
        expect(const NotificationPrefs().wants(k), isTrue);
        expect(off.wants(k), isFalse);
        for (final code in ['ar', 'en']) {
          final text = notificationText(
            lookupAppLocalizations(Locale(code)),
            k,
          );
          expect(text, isNot(contains('سارة')));
        }
      }
      expect(off.wants(NotificationKind.planChanged), isTrue);
      expect(NotificationPrefs.fromJson(off.toJson()), off);
    });

    testWidgets('a message notification opens the messages', (tester) async {
      _phone(tester);
      await pumpParent(tester, location: '/parent/notifications');
      expect(find.text(_en.commNotifMessage), findsOneWidget);
      await tapVisible(tester, _key('notif_n-demo-0005'));
      expect(_key('commMessagesScreen'), findsOneWidget);
    });
  });

  group('large text, small phone', () {
    for (final code in ['ar', 'en']) {
      for (final page in [
        '',
        '/news',
        '/messages',
        '/appointments',
        '/documents',
        '/forms/f-demo-0001',
      ]) {
        testWidgets('200 %: $code $page', (tester) async {
          _phone(tester, 'phone_small');
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          await pumpParent(
            tester,
            location: '/parent/communication$page',
            locale: Locale(code),
          );
          expect(tester.takeException(), isNull);
          final ask = _key('commAskChange_t-demo-0002');
          if (ask.evaluate().isNotEmpty) {
            await tapVisible(tester, ask);
            expect(tester.takeException(), isNull);
          }
        });
      }
    }
  });

  group('Supabase repository', () {
    test('names, params, refresh and failures', () async {
      final backend = _Backend((f, token) => const RpcResponse(204, null));
      final tokens = _Tokens();
      final repo = SupabaseCommRepository(
        transport: backend,
        links: backend,
        tokens: tokens,
      );
      await repo.sendMessage('c1', id: 'm1', body: 'x');
      expect(backend.calls.last, isA<Object>());
      expect(backend.calls.last.$1, 'guardian_comm_send_message');
      expect(backend.calls.last.$2, {
        'p_id': 'm1',
        'p_child': 'c1',
        'p_body': 'x',
      });
      final overview = await FakeCommRepository(
        now: () => DateTime(2027, 2, 3, 10),
      ).overview(_sara);
      await repo.answerAppointment('c1', overview.appointments[1]);
      expect(backend.calls.last.$2['p_confirm'], isTrue);
      expect(backend.calls.last.$2['p_version'], 1);

      // Expired token: refreshed once.
      backend.reply = (f, token) => token == 'token'
          ? const RpcResponse(401, null)
          : RpcResponse(200, overview.json);
      expect((await repo.overview(_sara)).messages, hasLength(3));
      expect(tokens.refreshes, 1);

      backend.reply = (f, _) =>
          RpcResponse(200, Uri.parse('https://files.example.test/f'));
      expect(
        await repo.documentLink(overview.documents.first),
        Uri.parse('https://files.example.test/f'),
      );
      expect(backend.calls.last.$2['bucket'], 'family-documents');

      for (final (code, failure) in [
        ('BNM01', CommFailure.consent),
        ('BNM02', CommFailure.nobodyAnswers),
        ('40001', CommFailure.changed),
        ('42501', CommFailure.notAllowed),
        ('XX000', CommFailure.server),
      ]) {
        backend.reply = (_, _) => RpcResponse(400, {'code': code});
        await expectLater(
          repo.sendMessage('c1', id: 'm1', body: 'x'),
          throwsA(
            isA<CommException>().having((e) => e.failure, 'failure', failure),
          ),
        );
      }
    });

    test(
      'signed out while reading: nothing is kept; no text in logs',
      () async {
        final store = MemoryParentCacheStore();
        final inner = FakeCommRepository(now: () => DateTime(2027, 2, 3, 10));
        final cached = CachedCommRepository(inner, store);
        final pending = cached.overview(_sara);
        await store.clear();
        final o = await pending;
        expect(store.values, isEmpty);
        expect(
          '$o ${o.messages} ${o.announcements} ${o.forms}'.contains('سارة'),
          isFalse,
        );
        // Refused reads never fall back to the copy.
        await cached.overview(_sara);
        inner.failWith = CommFailure.notAllowed;
        await expectLater(
          cached.overview(_sara),
          throwsA(isA<CommException>()),
        );
      },
    );

    test('ids are version 4 UUIDs', () {
      expect(
        newCommId(),
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
    });
  });
}
