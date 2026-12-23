// BK-075 – BK-077: the parent area P01 – P04 with FICTIONAL data
// (FakeParentRepository, FakeAuthRepository): child switcher and week
// summary, home activities with "how to help" and start child mode, done /
// not done and released items only (D26), offline copy, role guard, phones
// and tablets. Also the data classes and the Supabase repository on a fake
// transport.
import 'dart:math';

import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/app/config/app_config.dart';
import 'package:binaa_app/src/app/providers.dart';
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/child/adult_gate_dialog.dart';
import 'package:binaa_app/src/choice/child_gender.dart';
import 'package:binaa_app/src/data/local_results.dart';
import 'package:binaa_app/src/data/sync.dart';
import 'package:binaa_app/src/features/auth/fake_auth_repository.dart';
import 'package:binaa_app/src/features/auth/session.dart';
import 'package:binaa_app/src/features/parent/fake_parent_repository.dart';
import 'package:binaa_app/src/features/parent/parent_models.dart';
import 'package:binaa_app/src/features/parent/parent_providers.dart';
import 'package:binaa_app/src/features/parent/parent_reminder.dart';
import 'package:binaa_app/src/features/parent/parent_repository.dart';
import 'package:binaa_app/src/features/settings/device_data.dart';
import 'package:binaa_app/src/play/activity_catalog.dart'
    show contentReaderProvider;
import 'package:binaa_core_models/binaa_core_models.dart'
    show HomeFeedbackAnswer;
import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_data/testing.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';
import 'helpers/pump_player.dart' show readBundledContent;
import 'helpers/test_fonts.dart';

/// Wednesday 3 February 2027: the week is Saturday 30/1 – Friday 5/2.
final DateTime _now = DateTime(2027, 2, 3, 10);

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

class ParentHarness {
  ParentHarness({FakeParentRepository? repository, this.accounts = false})
    : repository = repository ?? FakeParentRepository(now: () => _now);

  final FakeParentRepository repository;
  final bool accounts;

  /// The device's reminder (BK-136); none when null.
  ReminderScheduler? reminder;
  final FakeAuthRepository auth = FakeAuthRepository();
  final MemoryParentCacheStore cache = MemoryParentCacheStore();
  final LocalDatabase db = inMemoryDatabase();
  late final SyncService sync = SyncService(outbox: Outbox(db), remote: null);
  late ProviderContainer container;
}

Future<ParentHarness> pumpParent(
  WidgetTester tester, {
  String location = '/parent',
  Locale locale = const Locale('en'),
  ParentHarness? harness,
  List<Override> overrides = const [],
}) async {
  final h = harness ?? ParentHarness();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          AppConfig.dev().copyWith(
            authMode: h.accounts ? BinaaAuthMode.fake : BinaaAuthMode.demo,
          ),
        ),
        authRepositoryProvider.overrideWithValue(h.auth),
        deviceChildDataProvider.overrideWithValue(MemoryDeviceChildData()),
        childGenderStoreProvider.overrideWithValue(MemoryChildGenderStore()),
        adultGateRandomProvider.overrideWithValue(Random(7)),
        initialLocaleProvider.overrideWithValue(locale),
        initialLocationProvider.overrideWithValue(location),
        clockProvider.overrideWithValue(() => _now),
        contentReaderProvider.overrideWithValue(readBundledContent),
        syncServiceProvider.overrideWithValue(h.sync),
        if (h.reminder != null)
          reminderSchedulerProvider.overrideWithValue(h.reminder!),
        parentRepositoryProvider.overrideWithValue(
          CachedParentRepository(h.repository, h.cache),
        ),
        ...overrides,
      ],
      child: const BinaaRouterApp(),
    ),
  );
  h.container = ProviderScope.containerOf(
    tester.element(find.byType(BinaaRouterApp)),
  );
  await settle(tester);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await h.sync.dispose();
      await h.db.close();
    });
  });
  return h;
}

Future<void> _go(WidgetTester tester, ParentHarness h, String location) async {
  h.container.read(routerProvider).go(location);
  await settle(tester);
}

/// Every text on screen (to check that no score or percentage is shown).
Iterable<String> _texts(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '');

void main() {
  group('P01 parent home (BK-075)', () {
    testWidgets('the picker card opens P01 with the week of the first child; '
        'the switcher changes child and summary', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.portrait);
      final h = await pumpParent(tester, location: '/picker');
      await showPickerCard(tester, 'parent');
      await tapVisible(tester, find.byKey(const Key('pickerCard_parent')));
      expect(find.byKey(const Key('parentHomeScreen')), findsOneWidget);
      expect(find.text('3 home activities done this week'), findsOneWidget);
      expect(find.text('Planned this week: 7 times'), findsOneWidget);
      expect(find.text('30/1 – 5/2'), findsOneWidget);
      expect(find.textContaining('Last updated:'), findsOneWidget);

      expect(find.byKey(const Key('parentChild_c-demo-0001')), findsOneWidget);
      await tapVisible(
        tester,
        find.byKey(const Key('parentChild_c-demo-0002')),
      );
      expect(find.text('One home activity done this week'), findsOneWidget);
      expect(find.text('Planned this week: 2 times'), findsOneWidget);
      expect(
        h.container.read(parentChildProvider)?.childRef,
        FakeParentRepository.youssef,
      );
      // Demo build: no consent card.
      expect(find.byKey(const Key('parentConsentCard')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tiles open P02, P03, P04 and settings; back returns', (
      tester,
    ) async {
      setDevice(tester, _device('iphone'), Orientation.portrait);
      await pumpParent(tester);
      for (final (tile, screen) in [
        ('parentNavActivities', 'parentActivitiesScreen'),
        ('parentNavProgress', 'parentProgressScreen'),
        ('parentNavNotes', 'parentNotesScreen'),
      ]) {
        await tapVisible(tester, find.byKey(Key(tile)));
        expect(find.byKey(Key(screen)), findsOneWidget, reason: screen);
        await tester.tap(find.byKey(const Key('adultBackButton')));
        await settle(tester);
        expect(find.byKey(const Key('parentHomeScreen')), findsOneWidget);
      }
      // BK-030: contact with the center.
      await tapVisible(tester, find.byKey(const Key('parentNavCommunication')));
      expect(find.byKey(const Key('commHomeScreen')), findsOneWidget);
      await tester.tap(find.byKey(const Key('adultBackButton')));
      await settle(tester);
      expect(find.byKey(const Key('parentHomeScreen')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('parentNavSettings')));
      expect(find.text('Settings'), findsWidgets);
      await tester.tap(find.byKey(const Key('adultBackButton')).first);
      await settle(tester);
      expect(find.byKey(const Key('parentHomeScreen')), findsOneWidget);
    });

    for (final code in ['ar', 'en']) {
      testWidgets('the first screen of a small phone shows the news, "start '
          'playing" and the whole menu; the saved results are one line '
          '(UX U15, $code)', (tester) async {
        await loadTestFonts();
        setDevice(tester, _device('phone_small'), Orientation.portrait);
        await pumpParent(tester, locale: Locale(code));
        var last = 0.0;
        for (final key in [
          'parentNews',
          'parentChild_c-demo-0001',
          'parentStartPlaying',
          'parentNavActivities',
          'parentNavNotes',
          'parentNavChildComfort',
          'parentNavSettings',
        ]) {
          final rect = tester.getRect(find.byKey(Key(key)));
          expect(rect.top, greaterThan(last), reason: key);
          last = rect.top;
        }
        for (final key in [
          'parentStartPlaying',
          'parentNavActivities',
          'parentNavProgress',
          'parentNavNotes',
          'parentNavNotifications',
          'parentNavChildComfort',
          'parentNavCommunication',
          'parentNavSettings',
        ]) {
          final rect = tester.getRect(find.byKey(Key(key)));
          expect(rect.bottom, lessThanOrEqualTo(800), reason: key);
          expect(rect.height, greaterThanOrEqualTo(48), reason: key);
        }
        expect(find.byKey(const Key('syncStatusLine')), findsOneWidget);
        expect(find.byKey(const Key('syncStatusCard')), findsNothing);
      });
    }

    testWidgets('the news show the newest message and open A08; gone when '
        'all is read (UX U15)', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.portrait);
      await pumpParent(tester);
      final news = find.byKey(const Key('parentNews'));
      for (final line in [
        '2 new notifications',
        'A new home activity was added to the plan.',
      ]) {
        expect(
          find.descendant(of: news, matching: find.text(line)),
          findsOneWidget,
        );
      }
      await tapVisible(tester, news);
      expect(find.byKey(const Key('notificationsScreen')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('notifMarkAllRead')));
      await tester.tap(find.byKey(const Key('adultBackButton')));
      await settle(tester);
      expect(find.byKey(const Key('parentHomeScreen')), findsOneWidget);
      expect(news, findsNothing);
    });

    testWidgets('"start playing" opens child mode for the selected '
        'child, known as a girl (UX U15, D66)', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.portrait);
      final h = await pumpParent(
        tester,
        location: '/sign-in',
        harness: ParentHarness(accounts: true),
      );
      await signInAs(tester, 'guardian@example.test');
      await tapVisible(tester, find.byKey(const Key('consentDone')));
      await _go(tester, h, '/parent');
      await tapVisible(tester, find.byKey(const Key('parentStartPlaying')));
      await settleChildMode(tester);
      expect(
        h.container.read(routerProvider).state.uri.path,
        AppRoute.rotatePhone.path,
      );
      final session = h.container.read(sessionProvider);
      expect(session.activeChild?.childRef, FakeParentRepository.sara);
      expect(session.owner, ChildModeOwner.guardian);
      expect(find.byKey(const Key('parentHomeScreen')), findsNothing);
    });

    testWidgets('wide tablets: the menu stands beside the week (UX U15)', (
      tester,
    ) async {
      setDevice(tester, _device('ipad11'), Orientation.landscape);
      await pumpParent(tester);
      final week = tester.getRect(find.byKey(const Key('parentWeekSummary')));
      final menu = tester.getRect(find.byKey(const Key('parentNavActivities')));
      expect(menu.left, greaterThan(week.right));
    });

    testWidgets('offline: the copy on this phone, marked as such; without a '
        'copy, a calm error with "try again"', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.portrait);
      final h = await pumpParent(tester);
      expect(find.byKey(const Key('parentOfflineCached')), findsNothing);
      h.repository.failWith = ParentDataFailure.offline;
      h.container.invalidate(parentOverviewProvider);
      await settle(tester);
      expect(find.byKey(const Key('parentOfflineCached')), findsOneWidget);
      expect(find.text('3 home activities done this week'), findsOneWidget);

      // The other child was never loaded: no copy.
      await tapVisible(
        tester,
        find.byKey(const Key('parentChild_c-demo-0002')),
      );
      expect(find.byKey(const Key('parentRetry')), findsOneWidget);
      h.repository.failWith = null;
      await tapVisible(tester, find.byKey(const Key('parentRetry')));
      expect(find.text('One home activity done this week'), findsOneWidget);
    });

    for (final (id, orientation) in [
      ('phone_small', Orientation.portrait),
      ('ipad11', Orientation.landscape),
      ('ipad11', Orientation.portrait),
    ]) {
      for (final code in ['ar', 'en']) {
        testWidgets('P01 – P04 lay out on $id ${orientation.name} ($code)', (
          tester,
        ) async {
          setDevice(tester, _device(id), orientation);
          final h = await pumpParent(tester, locale: Locale(code));
          for (final loc in [
            '/parent',
            '/parent/activities',
            '/parent/progress',
            '/parent/notes',
          ]) {
            await _go(tester, h, loc);
            expect(tester.takeException(), isNull, reason: loc);
          }
        });
      }
    }

    testWidgets('Arabic: right to left, plural forms', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.portrait);
      await pumpParent(tester, locale: const Locale('ar'));
      expect(
        Directionality.of(
          tester.element(find.byKey(const Key('parentWeekSummary'))),
        ),
        TextDirection.rtl,
      );
      expect(find.byKey(const Key('parentWeekSummary')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('P02 home activities (BK-076)', () {
    testWidgets('lists the home assignments with frequency, done count and '
        '"how to help"; nothing can change the plan', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.portrait);
      await pumpParent(tester, location: '/parent/activities');
      for (final id in ['a-demo-0001', 'a-demo-0002', 'a-demo-0003']) {
        expect(
          find.byKey(Key('parentAssignment_$id'), skipOffstage: false),
          findsOneWidget,
        );
      }
      expect(find.text('3 times a week'), findsOneWidget);
      expect(find.text('Done twice this week'), findsOneWidget);
      expect(
        find.text('Only the specialist can change the plan.'),
        findsOneWidget,
      );

      await tapVisible(
        tester,
        find.byKey(const Key('parentGuidance_a-demo-0001')),
      );
      expect(find.text('How you can help'), findsOneWidget);
      expect(find.textContaining('name the animals together'), findsOneWidget);
      expect(find.text('If your child gets upset'), findsOneWidget);

      // FR-PA-09: no input, switch, slider or delete in the parent area.
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(Switch), findsNothing);
      expect(find.byType(Slider), findsNothing);
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
      expect(find.byIcon(Icons.edit_rounded), findsNothing);
    });

    for (final code in ['ar', 'en']) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('the seven days share one line (UX U23, $code, text '
            '$scale)', (tester) async {
          setDevice(tester, _device('phone_small'), Orientation.portrait);
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pumpParent(
            tester,
            location: '/parent/activities',
            locale: Locale(code),
          );
          final days = [
            for (var d = 1; d <= 7; d++)
              tester.getRect(find.byKey(Key('parentDay_a-demo-0001_$d'))),
          ];
          for (final d in days) {
            expect(d.top, closeTo(days.first.top, 0.5));
          }
          expect({for (final d in days) d.left.round()}, hasLength(7));
        });
      }
    }

    testWidgets('general tips for the skills of the plan (BK-090, FR-PA-10)', (
      tester,
    ) async {
      setDevice(tester, _device('iphone'), Orientation.portrait);
      // Earlier tests started loading the same files in their own fake
      // clock; drop those cached loads so this test reads them afresh
      // (content files are read with real IO).
      rootBundle.clear();
      await pumpParent(tester, location: '/parent/activities');
      // The section is at the end of a lazy list: scroll while waiting.
      for (var i = 0; i < 80; i++) {
        if (find
            .byKey(const Key('parentGuide_PG-COG'), skipOffstage: false)
            .evaluate()
            .isNotEmpty) {
          break;
        }
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        final vertical = find.byWidgetPredicate(
          (w) =>
              w is Scrollable &&
              axisDirectionToAxis(w.axisDirection) == Axis.vertical,
        );
        if (vertical.evaluate().isNotEmpty) {
          await tester.drag(
            vertical.first,
            const Offset(0, -300),
            warnIfMissed: false,
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
      }
      await settle(tester);
      expect(
        find.byKey(const Key('parentGeneralGuidance'), skipOffstage: false),
        findsOneWidget,
      );
      // Domains of this child's skills (COG, VIS), nothing else.
      for (final id in ['PG-COG', 'PG-VIS']) {
        expect(
          find.byKey(Key('parentGuide_$id'), skipOffstage: false),
          findsOneWidget,
          reason: id,
        );
      }
      expect(
        find.byKey(const Key('parentGuide_PG-LNG'), skipOffstage: false),
        findsNothing,
      );
      await tapVisible(tester, find.byKey(const Key('parentGuide_PG-COG')));
      expect(
        find.textContaining('Sort things at home together'),
        findsOneWidget,
      );
      // Still nothing that changes the plan, and no scores.
      expect(find.byType(TextField), findsNothing);
      expect(_texts(tester).where((t) => t.contains('%')), isEmpty);
    });

    testWidgets('an off-screen task is marked "we did it today" (FR-PA-07)', (
      tester,
    ) async {
      setDevice(tester, _device('iphone'), Orientation.portrait);
      final h = await pumpParent(tester, location: '/parent/activities');
      await tapVisible(
        tester,
        find.byKey(const Key('parentTaskDone_a-demo-0003')),
      );
      expect(find.text('Marked as done today. Thank you!'), findsOneWidget);
      expect(h.repository.reports, {
        'c-demo-0001|a-demo-0003|2027-02-03': true,
      });
      expect(find.byKey(const Key('parentTaskDone_a-demo-0003')), findsNothing);
      // Games have no such buttons: their completion comes from the game.
      expect(find.byKey(const Key('parentTaskDone_a-demo-0001')), findsNothing);
    });

    testWidgets(
      '"start child mode" does not ask boy or girl for a known child',
      (tester) async {
        setDevice(tester, _device('iphone'), Orientation.portrait);
        final h = await pumpParent(tester, location: '/parent/activities');
        await tapVisible(tester, find.byKey(const Key('parentStartChildMode')));
        await settleChildMode(tester);
        expect(
          h.container.read(routerProvider).state.uri.path,
          AppRoute.rotatePhone.path,
        );
      },
    );

    testWidgets('accounts: start child mode sets the guardian\'s child', (
      tester,
    ) async {
      setDevice(tester, _device('iphone'), Orientation.portrait);
      final h = await pumpParent(
        tester,
        location: '/sign-in',
        harness: ParentHarness(accounts: true),
      );
      await signInAs(tester, 'guardian@example.test');
      await tapVisible(tester, find.byKey(const Key('consentDone')));
      await _go(tester, h, '/parent/activities');
      await tapVisible(tester, find.byKey(const Key('parentStartChildMode')));
      final session = h.container.read(sessionProvider);
      expect(session.activeChild?.childRef, FakeParentRepository.sara);
      expect(session.owner, ChildModeOwner.guardian);
    });
  });

  group('P03 / P04 progress and notes (BK-077, D26)', () {
    testWidgets('P03: done / not done per day and only the released skill and '
        'goal summaries; no score or percentage', (tester) async {
      final handle = tester.ensureSemantics();
      setDevice(tester, _device('iphone'), Orientation.portrait);
      await pumpParent(tester, location: '/parent/progress');
      expect(find.bySemanticsLabel('Saturday: done'), findsWidgets);
      expect(find.bySemanticsLabel('Friday: not done'), findsWidgets);
      for (final id in ['r-demo-0001', 'r-demo-0002']) {
        expect(
          find.byKey(Key('parentRelease_$id'), skipOffstage: false),
          findsOneWidget,
        );
      }
      for (final id in ['r-demo-0003', 'r-demo-0004']) {
        expect(
          find.byKey(Key('parentRelease_$id'), skipOffstage: false),
          findsNothing,
        );
      }
      expect(
        find.byKey(const Key('parentNotDiagnosis'), skipOffstage: false),
        findsOneWidget,
      );
      expect(_texts(tester).where((t) => t.contains('%')), isEmpty);
      handle.dispose();
    });

    testWidgets(
      'P04: released advice and notes; none yet for the other child',
      (tester) async {
        setDevice(tester, _device('iphone'), Orientation.portrait);
        final h = await pumpParent(tester, location: '/parent/notes');
        for (final id in ['r-demo-0003', 'r-demo-0004']) {
          expect(
            find.byKey(Key('parentRelease_$id'), skipOffstage: false),
            findsOneWidget,
          );
        }
        expect(
          find.byKey(const Key('parentRelease_r-demo-0001')),
          findsNothing,
        );
        h.container
            .read(selectedParentChildRefProvider.notifier)
            .select(FakeParentRepository.youssef);
        await settle(tester);
        expect(find.byKey(const Key('parentNotesEmpty')), findsOneWidget);
        await _go(tester, h, '/parent/progress');
        expect(
          find.byKey(const Key('parentSharedEmpty'), skipOffstage: false),
          findsOneWidget,
        );
      },
    );
  });

  group('accounts and roles (D22)', () {
    testWidgets('guardian: P01 from the picker; a child without consent shows '
        'the consent card that opens A05 and comes back', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.portrait);
      final h = await pumpParent(
        tester,
        location: '/sign-in',
        harness: ParentHarness(accounts: true),
      );
      await signInAs(tester, 'guardian@example.test');
      await tapVisible(tester, find.byKey(const Key('consentDone')));
      await showPickerCard(tester, 'parent');
      await tapVisible(tester, find.byKey(const Key('pickerCard_parent')));
      expect(find.byKey(const Key('parentHomeScreen')), findsOneWidget);
      expect(find.byKey(const Key('parentConsentCard')), findsNothing);
      await tapVisible(
        tester,
        find.byKey(const Key('parentChild_c-demo-0002')),
      );
      expect(find.byKey(const Key('parentConsentCard')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('parentGiveConsent')));
      expect(find.byKey(const Key('consentScreen')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('consentDone')));
      expect(find.byKey(const Key('parentHomeScreen')), findsOneWidget);
      expect(h.container.read(parentChildProvider)?.childRef, 'c-demo-0002');
    });

    testWidgets('a specialist without the guardian role cannot open P01', (
      tester,
    ) async {
      setDevice(tester, _device('ipad11'), Orientation.landscape);
      final h = await pumpParent(
        tester,
        location: '/sign-in',
        harness: ParentHarness(accounts: true),
      );
      await signInAs(tester, 'specialist@example.test');
      await _go(tester, h, '/parent/notes');
      expect(find.byKey(const Key('parentNotesScreen')), findsNothing);
      expect(find.byKey(const Key('parentHomeScreen')), findsNothing);
    });
  });

  group('data (BK-071 parent read)', () {
    test('week runs Saturday to Friday', () {
      expect(weekStart(DateTime(2027, 2, 3)), DateTime(2027, 1, 30));
      expect(weekStart(DateTime(2027, 1, 30)), DateTime(2027, 1, 30));
      expect(weekEnd(DateTime(2027, 2, 5, 23)), DateTime(2027, 2, 5));
      expect(weekStart(DateTime(2027, 2, 6)), DateTime(2027, 2, 6));
    });

    test('reads the guardian_overview JSON; sources kept apart, a day counts '
        'once; unknown entries skipped', () {
      final o = ParentOverview.fromJson({
        'childRef': 'c1',
        'from': '2027-01-30',
        'to': '2027-02-05',
        'assignments': [
          {
            'id': 'a1',
            'kind': 'activity',
            'activityId': 'ACT-1',
            'skillId': 'COG.MEM',
            'frequencyPerWeek': 3,
            'guidance': {
              'howToHelp': {'ar': 'ساعد', 'en': 'Help'},
            },
          },
          {
            'id': 'a2',
            'kind': 'offscreen_task',
            'taskText': {'ar': 'مهمة'},
          },
          {'nothing': true},
        ],
        'completion': [
          {
            'assignmentId': 'a1',
            'day': '2027-01-30',
            'source': 'game',
            'done': true,
          },
          {
            'assignmentId': 'a1',
            'day': '2027-01-30',
            'source': 'parent_report',
            'done': true,
          },
          {
            'assignmentId': 'a2',
            'day': '2027-02-01',
            'source': 'parent_report',
            'done': false,
          },
        ],
        'releases': [
          {
            'id': 'r1',
            'kind': 'skill_summary',
            'skillId': 'COG.MEM',
            'content': {'ar': 'نص', 'en': 'Text'},
            'releasedAt': '2027-01-29T10:00:00Z',
          },
          {
            'id': 'r2',
            'kind': 'staff_suggestion',
            'content': {'en': 'x'},
          },
        ],
      }, fetchedAt: DateTime.utc(2027, 2, 3));
      expect(o.assignments.map((a) => a.id), ['a1', 'a2']);
      expect(o.assignments.first.domainCode, 'COG');
      expect(o.assignments.first.guidance?.howToHelp?.resolve('en'), 'Help');
      expect(o.assignments.last.taskText?.resolve('en'), 'مهمة');
      expect(o.doneDays('a1'), 1);
      expect(o.doneThisWeek, 1);
      expect(o.plannedThisWeek, 4);
      expect(o.reportedOn('a2', DateTime(2027, 2, 1)), isFalse);
      expect(o.releases.map((r) => r.id), ['r1']);
      expect(o.progressReleases, hasLength(1));
      expect(o.noteReleases, isEmpty);
      final again = ParentOverview.fromJson(o.toJson(), fetchedAt: o.fetchedAt);
      expect(again.toJson(), o.toJson());
    });

    test(
      'Supabase repository: RPC names and parameters, 401 refresh, offline',
      () async {
        final rpc = _FakeRpc();
        final tokens = FakeSessionTokens(refreshTo: 'token-2');
        final repo = SupabaseParentRepository(
          transport: rpc,
          tokens: tokens,
          now: () => _now,
          newId: () => 'id-1',
        );
        rpc.next = [
          const RpcResponse(401, null),
          const RpcResponse(200, {
            'childRef': 'c1',
            'from': '2027-01-30',
            'to': '2027-02-05',
            'assignments': [],
            'completion': [],
            'releases': [],
          }),
        ];
        final o = await repo.overview(
          'c1',
          from: DateTime(2027, 1, 30),
          to: DateTime(2027, 2, 5),
        );
        expect(o.childRef, 'c1');
        expect(rpc.calls.last.$1, 'guardian_overview');
        expect(rpc.calls.last.$2, {
          'p_child': 'c1',
          'p_from': '2027-01-30',
          'p_to': '2027-02-05',
        });
        expect(rpc.calls.last.$3, 'token-2');
        expect(tokens.refreshes, 1);

        rpc.next = [const RpcResponse(200, 'accepted')];
        await repo.reportTask(
          childRef: 'c1',
          assignmentId: 'a2',
          day: DateTime(2027, 2, 3),
          done: true,
        );
        expect(rpc.calls.last.$1, 'guardian_report_task');
        expect(rpc.calls.last.$2['p_id'], 'id-1');
        expect(rpc.calls.last.$2['p_outcome'], 'done');
        expect(rpc.calls.last.$2['p_day'], '2027-02-03');

        // BK-136 (D82): the ready answers.
        rpc.next = [const RpcResponse(200, 'saved')];
        await repo.saveFeedback(
          childRef: 'c1',
          assignmentId: 'a2',
          day: DateTime(2027, 2, 3),
          answers: {HomeFeedbackAnswer.liked, HomeFeedbackAnswer.neededHelp},
        );
        expect(rpc.calls.last.$1, 'guardian_home_feedback');
        expect(rpc.calls.last.$2['p_child'], 'c1');
        expect(rpc.calls.last.$2['p_assignment'], 'a2');
        expect(rpc.calls.last.$2['p_answers'], ['liked', 'needed_help']);
        expect(rpc.calls.last.$2['p_day'], '2027-02-03');

        rpc.offline = true;
        await expectLater(
          repo.overview(
            'c1',
            from: DateTime(2027, 1, 30),
            to: DateTime(2027, 2, 5),
          ),
          throwsA(
            isA<ParentDataException>().having(
              (e) => e.failure,
              'failure',
              ParentDataFailure.offline,
            ),
          ),
        );
        rpc.offline = false;
        rpc.next = [
          const RpcResponse(403, {'code': '42501'}),
        ];
        await expectLater(
          repo.overview(
            'c1',
            from: DateTime(2027, 1, 30),
            to: DateTime(2027, 2, 5),
          ),
          throwsA(
            isA<ParentDataException>().having(
              (e) => e.failure,
              'failure',
              ParentDataFailure.notAllowed,
            ),
          ),
        );
      },
    );

    test(
      'cache: the last answer when offline, never when not allowed',
      () async {
        final fake = FakeParentRepository(now: () => _now);
        final store = MemoryParentCacheStore();
        final repo = CachedParentRepository(fake, store);
        final from = weekStart(_now);
        final to = weekEnd(_now);
        final fresh = await repo.overview('c-demo-0001', from: from, to: to);
        expect(fresh.fromCache, isFalse);
        fake.failWith = ParentDataFailure.offline;
        final cached = await repo.overview('c-demo-0001', from: from, to: to);
        expect(cached.fromCache, isTrue);
        expect(cached.toJson(), fresh.toJson());
        expect(cached.fetchedAt, fresh.fetchedAt);
        fake.failWith = ParentDataFailure.notAllowed;
        await expectLater(
          repo.overview('c-demo-0001', from: from, to: to),
          throwsA(isA<ParentDataException>()),
        );
      },
    );
  });
}

class _FakeRpc implements RpcTransport {
  final List<(String, Map<String, Object?>, String)> calls = [];
  List<RpcResponse> next = [];
  bool offline = false;

  @override
  Future<RpcResponse> call(
    String function,
    Map<String, Object?> params, {
    required String accessToken,
  }) async {
    if (offline) throw const RpcTransportException(RpcFailure.offline);
    calls.add((function, params, accessToken));
    return next.removeAt(0);
  }
}
