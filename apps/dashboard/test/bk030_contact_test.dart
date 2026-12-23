// BK-030 (D81): W12 contact with families on the demo backend, FICTIONAL
// data: conversations, announcements, appointments, documents, forms; who
// may do what (assigned specialist, other specialist, admin with a purpose,
// guardian account); consent; audit rows without content.
import 'dart:typed_data';

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_dashboard/src/backend/backend.dart';
import 'package:binaa_dashboard/src/backend/demo_backend.dart';
import 'package:binaa_dashboard/src/backend/models.dart';
import 'package:binaa_dashboard/src/widgets/contact_dialogs.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';

const _nour = DemoDashboardBackend.childNour;
const _salma = DemoDashboardBackend.childSalma;
const _mariam = DemoDashboardBackend.childMariam;
const _review = AccessPurpose(ClinicalReadPurpose.caseReview);
final _en = lookupAppLocalizations(const Locale('en'));

LocalizedText _text(String t) => LocalizedText({ContentLocale.en: t});

Finder _key(String k) => find.byKey(Key(k));

Matcher _fails(BackendErrorKind kind) =>
    throwsA(isA<BackendException>().having((e) => e.kind, 'kind', kind));

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(_key(key));
  await tester.pumpAndSettle();
  await tester.tap(_key(key));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String key, String text) async {
  await tester.enterText(_key(key), text);
  await tester.pumpAndSettle();
}

PickedFile _file({String type = 'application/pdf', int size = 2000}) =>
    PickedFile(
      name: 'example.pdf',
      mimeType: type,
      bytes: Uint8List(size > CommLimits.fileBytes ? 0 : size),
      size: size,
    );

void main() {
  late DemoDashboardBackend b;

  group('rules', () {
    setUp(() => b = DemoDashboardBackend(now: () => testNow));

    test('messages: assigned specialists read and write; read marks', () async {
      await b.signIn(DemoAccounts.specialist, demoPassword);
      expect(await b.commUnread(), 2);
      final t = await b.commThread(_nour);
      expect(t.messages, hasLength(4));
      // The answer of the administration, with the name (BK-144).
      final answer = t.messages.singleWhere((m) => m.fromAdministration);
      expect((answer.fromStaff, answer.sender), (true, 'منى حسن'));
      expect(await b.commUnread(), 0);
      await b.sendCommMessage(_nour, id: 'x', body: 'Hello');
      await b.sendCommMessage(_nour, id: 'x', body: 'Hello');
      expect((await b.commThread(_nour)).messages, hasLength(5));
      expect(
        (await b.commThread(_nour)).messages.first,
        isA<StaffMessage>().having(
          (m) => m.fromAdministration,
          'fromAdministration',
          isFalse,
        ),
      );
      // Not assigned; no consent; nothing written.
      await expectLater(
        b.commThread(_mariam),
        _fails(BackendErrorKind.notAllowed),
      );
      await expectLater(
        b.sendCommMessage(_salma, id: 'y', body: 'Hello'),
        _fails(BackendErrorKind.consentMissing),
      );
      final row = b.auditLog.last;
      expect(
        (row.action, row.childId, row.targetId),
        ('comm.message_sent', _nour, 'x'),
      );
    });

    test('admins read with a purpose and answer (D83)', () async {
      await b.signIn(DemoAccounts.admin, demoPassword);
      expect(await b.commUnread(), 0);
      expect(await b.commWaiting(), 1);
      await expectLater(
        b.commThread(_nour),
        _fails(BackendErrorKind.purposeRequired),
      );
      await b.commThread(_nour, purpose: _review);
      expect(b.auditLog.last.action, 'clinical.read');
      await b.sendCommMessage(_nour, id: 'y', body: 'Hello');
      final row = b.auditLog.last;
      expect((row.action, row.targetId), ('comm.message_sent', 'y'));
      expect(await b.commWaiting(), 0);
      final m = (await b.commThread(_nour, purpose: _review)).messages.first;
      expect((m.mine, m.fromAdministration), (true, true));
      await expectLater(
        b.sendCommMessage(_salma, id: 'z', body: 'Hello'),
        _fails(BackendErrorKind.consentMissing),
      );
      await expectLater(
        b.formAnswers('cf-1'),
        _fails(BackendErrorKind.purposeRequired),
      );
      expect(await b.formAnswers('cf-1', purpose: _review), hasLength(1));
    });

    test('an unassigned specialist cannot write or count', () async {
      await b.signIn(DemoAccounts.specialist, demoPassword);
      await expectLater(
        b.sendCommMessage(_mariam, id: 'x', body: 'Hello'),
        _fails(BackendErrorKind.notAllowed),
      );
      await expectLater(b.commWaiting(), _fails(BackendErrorKind.notAllowed));
    });

    test('who is admin and assigned writes as the specialist', () async {
      await b.signIn(DemoAccounts.lead, demoPassword);
      await b.sendCommMessage(_mariam, id: 'x', body: 'Hello');
      final m = (await b.commThread(_mariam)).messages.first;
      expect((m.mine, m.fromAdministration), (true, false));
    });

    test('a guardian account gets nothing', () async {
      b.debugActAs(DemoDashboardBackend.guardianId);
      await expectLater(
        b.sendCommMessage(_nour, id: 'x', body: 'Hello'),
        _fails(BackendErrorKind.notAllowed),
      );
      await expectLater(b.commOverview(), _fails(BackendErrorKind.notAllowed));
      await expectLater(
        b.commThread(_nour),
        _fails(BackendErrorKind.notAllowed),
      );
    });

    test('announcements: all families by admins only; drafts hidden', () async {
      await b.signIn(DemoAccounts.specialist, demoPassword);
      final o = await b.commOverview();
      expect([for (final a in o.announcements) a.id], ['ca-1']);
      expect([for (final c in o.children) c.id], isNot(contains(_mariam)));
      await expectLater(
        b.saveAnnouncement(title: _text('t'), body: _text('b'), childIds: []),
        _fails(BackendErrorKind.notAllowed),
      );
      await expectLater(
        b.saveAnnouncement(
          title: _text('t'),
          body: _text('b'),
          childIds: [_mariam],
        ),
        _fails(BackendErrorKind.notAllowed),
      );
      await expectLater(
        b.withdrawAnnouncement('ca-1'),
        _fails(BackendErrorKind.notAllowed),
      );
      final id = await b.saveAnnouncement(
        title: _text('t'),
        body: _text('b'),
        childIds: [_nour],
      );
      await b.publishAnnouncement(id);
      await expectLater(
        b.saveAnnouncement(
          id: id,
          title: _text('t2'),
          body: _text('b'),
          childIds: [_nour],
        ),
        _fails(BackendErrorKind.conflict),
      );
      await b.withdrawAnnouncement(id);
      expect(
        [
          for (final a in b.auditLog)
            if (a.action.startsWith('comm.')) a.action,
        ],
        [
          'comm.announcement_saved',
          'comm.announcement_published',
          'comm.announcement_withdrawn',
        ],
      );
    });

    test('appointments: consent, time, version', () async {
      await b.signIn(DemoAccounts.specialist, demoPassword);
      Future<void> propose(
        String child, {
        CommAppointment? replacing,
        Duration after = const Duration(days: 2),
      }) => b.proposeAppointment(
        child,
        replacing: replacing,
        startsAt: testNow.add(after),
        durationMin: 30,
        place: AppointmentPlace.center,
        purpose: AppointmentPurpose.session,
      );
      await expectLater(
        propose(_salma),
        _fails(BackendErrorKind.consentMissing),
      );
      await expectLater(
        propose(_nour, after: const Duration(hours: -1)),
        _fails(BackendErrorKind.invalidInput),
      );
      final old = (await b.commOverview()).appointments
          .firstWhere((a) => a.appointment.id == 'ct-2')
          .appointment;
      await propose(_nour, replacing: old);
      await expectLater(
        propose(_nour, replacing: old),
        _fails(BackendErrorKind.conflict),
      );
      final now = (await b.commOverview()).appointments
          .firstWhere((a) => a.appointment.id == 'ct-2')
          .appointment;
      expect(now.status, AppointmentStatus.proposed);
      expect(now.version, old.version + 1);
      await expectLater(
        b.cancelAppointment('ct-3'),
        _fails(BackendErrorKind.notAllowed),
      );
      await b.cancelAppointment('ct-2');
    });

    test('documents and forms: own families, types, sizes, once out', () async {
      await b.signIn(DemoAccounts.specialist, demoPassword);
      await expectLater(
        b.shareDocument(title: _text('t'), file: _file()),
        _fails(BackendErrorKind.notAllowed),
      );
      await expectLater(
        b.shareDocument(
          childId: _nour,
          title: _text('t'),
          file: _file(type: 'text/html'),
        ),
        _fails(BackendErrorKind.invalidInput),
      );
      await expectLater(
        b.shareDocument(
          childId: _nour,
          title: _text('t'),
          file: _file(size: CommLimits.fileBytes + 1),
        ),
        _fails(BackendErrorKind.invalidInput),
      );
      await b.shareDocument(childId: _nour, title: _text('t'), file: _file());
      final question = CommQuestion(
        id: 'q1',
        kind: CommQuestionKind.yesNo,
        text: _text('?'),
      );
      final id = await b.saveForm(
        childId: _nour,
        title: _text('f'),
        questions: [question],
      );
      await b.publishForm(id);
      await expectLater(
        b.saveForm(
          id: id,
          childId: _nour,
          title: _text('f'),
          questions: [question],
        ),
        _fails(BackendErrorKind.conflict),
      );
      await b.withdrawForm(id);
      // Every form row: only answers of assigned children.
      expect(await b.formAnswers('cf-1'), hasLength(1));
      await b.signIn(DemoAccounts.admin, demoPassword);
    });
  });

  group('page', () {
    testWidgets('specialist: badge, reading, writing', (tester) async {
      final b = await pumpDashboard(
        tester,
        signInAs: DemoAccounts.specialist,
        locale: const Locale('en'),
        location: '/contact',
      );
      expect(
        find.descendant(of: _key('menu_contact'), matching: find.text('2')),
        findsOneWidget,
      );
      expect(find.text(_en.commStaffPickChild), findsOneWidget);
      await _tap(tester, 'contactChild_$_nour');
      expect(_key('message_cm-3'), findsOneWidget);
      expect(
        find.descendant(of: _key('menu_contact'), matching: find.text('2')),
        findsNothing,
      );
      await _type(tester, 'threadText', 'Twice a day is fine.');
      await _tap(tester, 'threadSend');
      expect((await b.commThread(_nour)).messages.first.body, contains('day'));
      expect(find.text('Twice a day is fine.'), findsOneWidget);
      expect(_key('asAdministration'), findsNothing);
      expect(_key('needsAnswer_$_nour'), findsNothing);
      // Further down: the answer of the administration, with the name.
      await tester.dragUntilVisible(
        find.text('Administration · منى حسن'),
        _key('contactThread'),
        const Offset(0, -200),
      );

      await _tap(tester, 'contactChild_$_salma');
      expect(_key('threadBlocked'), findsOneWidget);
      expect(_key('threadText'), findsNothing);
    });

    testWidgets('admin: purpose first, then an answer', (tester) async {
      final b = await pumpDashboard(
        tester,
        signInAs: DemoAccounts.admin,
        locale: const Locale('en'),
        location: '/contact?child=$_nour',
      );
      expect(_key('message_cm-3'), findsNothing);
      await _tap(tester, 'purpose_case_review');
      await _tap(tester, 'purposeOpen');
      expect(_key('message_cm-3'), findsOneWidget);
      expect(find.text(_en.commStaffAsAdministration), findsOneWidget);
      expect(b.auditLog.last.action, 'clinical.read');

      // The list and the menu say who waits, until the answer is sent.
      Finder badge() =>
          find.descendant(of: _key('menu_contact'), matching: find.text('1'));
      expect(badge(), findsOneWidget);
      expect(_key('needsAnswer_$_nour'), findsOneWidget);
      await _type(tester, 'threadText', 'Twice a day is fine.');
      await _tap(tester, 'threadSend');
      expect(find.text('Twice a day is fine.'), findsOneWidget);
      expect(find.text('Administration · You'), findsOneWidget);
      expect(_key('needsAnswer_$_nour'), findsNothing);
      expect(badge(), findsNothing);
      // Reading it again after the answer is recorded with the same reason.
      final last = b.auditLog.last;
      expect((last.action, last.purpose), ('clinical.read', 'case_review'));

      // Another family: the reason is asked again.
      await _tap(tester, 'contactChild_$_mariam');
      expect(_key('purposeForm'), findsOneWidget);
    });

    testWidgets('announcement: written, published, withdrawn', (tester) async {
      final b = await pumpDashboard(
        tester,
        signInAs: DemoAccounts.admin,
        locale: const Locale('en'),
        location: '/contact/announcements',
      );
      await _tap(tester, 'newAnnouncement');
      FilledButton save() => tester.widget<FilledButton>(_key('contactSave'));
      expect(save().onPressed, isNull);
      await _type(tester, 'title_ar', 'إجازة');
      await _type(tester, 'body_ar', 'المركز مغلق يوم الأحد.');
      expect(save().onPressed, isNotNull);
      await _tap(tester, 'contactSave');
      final id = (await b.commOverview()).announcements
          .firstWhere((a) => commText(a.title, 'en') == 'إجازة')
          .id;
      await _tap(tester, 'publish_$id');
      await _tap(tester, 'confirmAction');
      expect(_key('withdraw_$id'), findsOneWidget);
      expect(_key('edit_$id'), findsNothing);
      await _tap(tester, 'withdraw_$id');
      await _tap(tester, 'confirmAction');
      expect(find.text(_en.commStaffEditAgain), findsOneWidget);
    });

    testWidgets('appointment: another time after a request', (tester) async {
      final b = await pumpDashboard(
        tester,
        signInAs: DemoAccounts.specialist,
        locale: const Locale('en'),
        location: '/contact/appointments',
      );
      expect(find.text(_en.commStaffChange), findsOneWidget);
      expect(find.textContaining(_en.commReasonOtherTime), findsOneWidget);
      await _tap(tester, 'newTime_ct-2');
      await _tap(tester, 'contactSave');
      expect(find.text(_en.commStaffWaiting), findsOneWidget);
      await _tap(tester, 'cancelAppointment_ct-2');
      await _tap(tester, 'confirmAction');
      final a = (await b.commOverview()).appointments
          .firstWhere((a) => a.appointment.id == 'ct-2')
          .appointment;
      expect(a.status, AppointmentStatus.cancelled);
    });

    testWidgets('document: type and size are checked, then shared', (
      tester,
    ) async {
      final original = contactFilePicker;
      addTearDown(() => contactFilePicker = original);
      final b = await pumpDashboard(
        tester,
        signInAs: DemoAccounts.admin,
        locale: const Locale('en'),
        location: '/contact/documents',
      );
      await _tap(tester, 'newDocument');
      // Not in a browser: said, nothing breaks.
      await _tap(tester, 'chooseFile');
      expect(find.text(_en.commStaffFileBrowser), findsOneWidget);
      contactFilePicker = () async => _file(type: 'text/html');
      await _tap(tester, 'chooseFile');
      expect(find.text(_en.commStaffFileType), findsOneWidget);
      contactFilePicker = () async => _file(size: CommLimits.fileBytes + 1);
      await _tap(tester, 'chooseFile');
      expect(find.text(_en.commStaffFileSize), findsOneWidget);
      contactFilePicker = () async => _file();
      await _tap(tester, 'chooseFile');
      expect(_key('chosenFile'), findsOneWidget);
      await _type(tester, 'title_en', 'A guide');
      await _tap(tester, 'contactAudience');
      await tester.tap(find.text(_en.commStaffAllFamilies).last);
      await tester.pumpAndSettle();
      await _tap(tester, 'contactSave');
      expect((await b.commOverview()).documents, hasLength(3));
      expect(find.text('A guide'), findsOneWidget);
      await _tap(tester, 'open_cd-1');
      expect(find.text(_en.commFileDemo), findsOneWidget);
    });

    testWidgets('form: questions with choices, draft, publish, answers', (
      tester,
    ) async {
      final b = await pumpDashboard(
        tester,
        signInAs: DemoAccounts.admin,
        locale: const Locale('en'),
        location: '/contact/forms',
        size: const Size(1440, 2400),
      );
      await _tap(tester, 'newForm');
      await _type(tester, 'title_en', 'Trip');
      await _type(tester, 'question_q1_en', 'Which day?');
      await _tap(tester, 'kind_q1');
      await tester.tap(find.text(_en.commStaffKindChoice).last);
      await tester.pumpAndSettle();
      await _type(tester, 'option_q1_o1_en', 'Sunday');
      expect(find.text(_en.commStaffFormIncomplete), findsOneWidget);
      await _type(tester, 'option_q1_o2_en', 'Monday');
      expect(find.text(_en.commStaffFormIncomplete), findsNothing);
      await _tap(tester, 'addOption_q1');
      await _tap(tester, 'removeOption_q1');
      await _tap(tester, 'addQuestion');
      await _tap(tester, 'removeQuestion_q2');
      await _tap(tester, 'contactAudience');
      await tester.tap(find.text(_en.commStaffAllFamilies).last);
      await tester.pumpAndSettle();
      await _tap(tester, 'contactSave');
      final form = (await b.commOverview()).forms.firstWhere(
        (f) => commText(f.title, 'en') == 'Trip',
      );
      expect(form.questions.single.options, hasLength(2));
      await _tap(tester, 'edit_${form.id}');
      await _tap(tester, 'contactSave');
      await _tap(tester, 'publish_${form.id}');
      await _tap(tester, 'confirmAction');
      expect(_key('edit_${form.id}'), findsNothing);

      await _tap(tester, 'answers_cf-1');
      await _tap(tester, 'purpose_guardian_request');
      await _tap(tester, 'purposeOpen');
      expect(find.text('Afternoon'), findsOneWidget);
    });

    for (final code in ['ar', 'en']) {
      for (final tab in [
        '?child=$_nour',
        '/announcements',
        '/appointments',
        '/documents',
        '/forms',
      ]) {
        testWidgets('200 % text, tablet, $code $tab', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          await pumpDashboard(
            tester,
            signInAs: DemoAccounts.specialist,
            locale: Locale(code),
            location: '/contact$tab',
            size: tabletLandscape,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
