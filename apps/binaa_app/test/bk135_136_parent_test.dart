// BK-135 and BK-136: ideas by world with favourites, the ready answers after
// a home activity (D82), what each game is for (P08) and the reminder.
// FICTIONAL data. Goldens:
//   flutter test --update-goldens test/bk135_136_parent_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/child/skill_world.dart';
import 'package:binaa_app/src/features/parent/fake_parent_repository.dart';
import 'package:binaa_app/src/features/parent/parent_device_store.dart';
import 'package:binaa_app/src/features/parent/parent_feedback.dart';
import 'package:binaa_app/src/features/parent/parent_games.dart';
import 'package:binaa_app/src/features/parent/parent_general_guidance.dart';
import 'package:binaa_app/src/features/parent/parent_ideas.dart';
import 'package:binaa_app/src/features/parent/parent_models.dart';
import 'package:binaa_app/src/features/parent/parent_reminder.dart';
import 'package:binaa_app/src/features/parent/parent_reminder_device.dart';
import 'package:binaa_app/src/features/parent/parent_repository.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_core_models/binaa_core_models.dart'
    show HomeFeedbackAnswer;
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'bk075_077_parent_test.dart' show ParentHarness, pumpParent;
import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';
import 'helpers/pump_player.dart' show readBundledContent;
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);
Finder _key(String k) => find.byKey(Key(k));

const _sara = FakeParentRepository.sara;
final _today = DateTime(2027, 2, 3);

HomeIdea _idea(String id, String domain) => HomeIdea(
  id: id,
  domain: domain,
  title: '',
  task: '',
  whatItTrains: '',
  howToHelp: '',
  howLong: '',
  ifFrustrated: '',
);

/// Records what the device would be asked to do.
class _FakeReminder implements ReminderScheduler {
  _FakeReminder({this.allow = true});

  bool allow;
  int asked = 0;
  int cancelled = 0;
  final List<(TimeOfDay, String, String)> scheduled = [];

  @override
  bool get available => true;

  @override
  Future<bool> requestPermission() async {
    asked++;
    return allow;
  }

  @override
  Future<void> scheduleDaily(
    TimeOfDay time, {
    required String title,
    required String body,
  }) async => scheduled.add((time, title, body));

  @override
  Future<void> cancel() async => cancelled++;
}

ProviderContainer _container(
  _FakeReminder reminder,
  MemoryParentDeviceStore store,
) {
  final c = ProviderContainer(
    overrides: [
      reminderSchedulerProvider.overrideWithValue(reminder),
      parentDeviceStoreProvider.overrideWithValue(store),
    ],
  );
  addTearDown(c.dispose);
  c.listen(parentReminderProvider, (_, _) {});
  return c;
}

/// The first activity of Sara's week done today (game or task).
Future<HomeAssignment> _doneToday(ParentHarness h) async {
  final o = await h.repository.overview(
    _sara,
    from: weekStart(_today),
    to: weekEnd(_today),
  );
  for (final a in o.assignments) {
    if (o.doneOn(a.id, _today)) return a;
  }
  final task = o.assignments.firstWhere(
    (a) => a.kind != AssignmentKind.activity,
  );
  await h.repository.reportTask(
    childRef: _sara,
    assignmentId: task.id,
    day: _today,
    done: true,
  );
  return task;
}

/// The app with a device that can remind.
Future<ParentHarness> pumpParentWithReminder(
  WidgetTester tester,
  ParentHarness h,
  String location,
  Locale locale,
) async {
  h.reminder = _FakeReminder();
  await pumpParent(tester, harness: h, location: location, locale: locale);
  await waitForGames(tester);
  return h;
}

/// Waits until P08 has read the games (real files).
Future<void> waitForGames(WidgetTester tester) async {
  final page = _key('parentGamesScreen');
  if (page.evaluate().isEmpty) return;
  final container = ProviderScope.containerOf(tester.element(page));
  for (var i = 0; i < 300; i++) {
    if (container.read(parentGamesProvider).hasValue) break;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  await settle(tester);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadTestFonts();
  });

  group('BK-135 ideas', () {
    final all = [
      for (final w in SkillWorld.values)
        for (var i = 0; i < 4; i++) _idea('${w.domainCode}$i', w.domainCode),
    ];

    test('another world every day, the same idea all day, all come round', () {
      final days = [
        for (var d = 0; d < all.length; d++)
          ideaOfTheDay(all, DateTime(2027, 2, 3 + d))!,
      ];
      expect(days.toSet(), all.toSet());
      for (var i = 0; i + 9 <= days.length; i++) {
        expect({for (final d in days.skip(i).take(9)) d.domain}, hasLength(9));
      }
      expect(
        ideaOfTheDay(all, DateTime(2027, 2, 3, 23, 59)),
        ideaOfTheDay(all, DateTime(2027, 2, 3)),
      );
    });

    test('"all" starts with one idea of every world', () {
      final mixed = mixedIdeas(all);
      expect(mixed.toSet(), all.toSet());
      expect({for (final i in mixed.take(9)) i.domain}, hasLength(9));
    });

    test('favourites are kept on the device', () async {
      final store = MemoryParentDeviceStore();
      ProviderContainer open() {
        final c = ProviderContainer(
          overrides: [parentDeviceStoreProvider.overrideWithValue(store)],
        );
        addTearDown(c.dispose);
        c.listen(favouriteIdeasProvider, (_, _) {});
        return c;
      }

      final first = open();
      // Before the stored list is read.
      first.read(favouriteIdeasProvider.notifier).toggle('A');
      await pumpEventQueue();
      first.read(favouriteIdeasProvider.notifier).toggle('B');
      await pumpEventQueue();
      final second = open();
      await pumpEventQueue();
      expect(second.read(favouriteIdeasProvider), {'A', 'B'});
      second.read(favouriteIdeasProvider.notifier).toggle('A');
      await pumpEventQueue();
      expect(jsonDecode(store.values[FavouriteIdeas.key]!), ['B']);
    });

    testWidgets('P07: worlds, more ideas, favourites', (tester) async {
      setDevice(tester, _device('phone_small'), Orientation.portrait);
      await pumpParent(tester, location: '/parent/ideas');
      expect(_key('parentIdea_OST-DLS-0002'), findsNothing);
      await tapVisible(tester, _key('parentFilter_independence'));
      await settle(tester);
      for (var i = 1; i <= 5; i++) {
        expect(_key('parentIdea_OST-DLS-000$i'), findsOneWidget);
      }
      expect(_key('parentIdea_OST-COG-0001'), findsNothing);
      expect(_key('parentIdeasShowMore'), findsNothing);
      await tapVisible(tester, _key('parentIdeaKeep_OST-DLS-0002'));
      await tester.ensureVisible(_key('parentFilter_favourites'));
      await tapVisible(tester, _key('parentFilter_favourites'));
      await settle(tester);
      expect(_key('parentIdea_OST-DLS-0002'), findsOneWidget);
      expect(_key('parentIdea_OST-DLS-0001'), findsNothing);
      await tapVisible(tester, _key('parentIdeaKeep_OST-DLS-0002'));
      await settle(tester);
      expect(_key('parentNoFavourites'), findsOneWidget);
      await tester.ensureVisible(_key('parentFilter_all'));
      await tapVisible(tester, _key('parentFilter_all'));
      await settle(tester);
      await tapVisible(tester, _key('parentIdeasShowMore'));
      await settle(tester);
      expect(_key('parentIdea_OST-DLS-0002'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('BK-136 how it went (D82)', () {
    test('too easy and too difficult replace each other', () {
      const a = HomeFeedbackAnswer.values;
      expect(a, hasLength(5));
      final easy = toggleAnswer({
        HomeFeedbackAnswer.liked,
        HomeFeedbackAnswer.tooDifficult,
      }, HomeFeedbackAnswer.tooEasy);
      expect(easy, {HomeFeedbackAnswer.liked, HomeFeedbackAnswer.tooEasy});
      expect(toggleAnswer(easy, HomeFeedbackAnswer.liked), {
        HomeFeedbackAnswer.tooEasy,
      });
    });

    test('the overview reads, keeps and writes the answers', () {
      final o = ParentOverview.fromJson({
        'childRef': 'c1',
        'from': '2027-01-30',
        'to': '2027-02-05',
        'assignments': <Object?>[],
        'feedback': [
          {
            'assignmentId': 'x',
            'day': '2027-02-03',
            'answers': ['liked', 'unknown_later'],
          },
          {'assignmentId': 'y', 'day': '2027-02-03', 'answers': <Object?>[]},
        ],
      }, fetchedAt: _today);
      expect(o.feedbackOn('x', _today), {HomeFeedbackAnswer.liked});
      expect(o.feedbackOn('x', DateTime(2027, 2, 2)), isEmpty);
      expect(o.feedback, hasLength(1));
      expect(o.toJson()['feedback'], [
        {
          'assignmentId': 'x',
          'day': '2027-02-03',
          'answers': ['liked'],
        },
      ]);
    });

    testWidgets('P02: shown only after "we did it"; answers are saved, '
        'changed and taken back', (tester) async {
      setDevice(tester, _device('phone_small'), Orientation.portrait);
      final h = ParentHarness();
      final a = await _doneToday(h);
      await pumpParent(tester, harness: h, location: '/parent/activities');
      final done = _key('parentFeedback_${a.id}');
      expect(done, findsOneWidget);
      Finder chip(HomeFeedbackAnswer x) =>
          _key('parentFeedback_${a.id}_${x.wire}');
      Set<HomeFeedbackAnswer>? saved() =>
          h.repository.feedback['$_sara|${a.id}|2027-02-03'];

      await tapVisible(tester, chip(HomeFeedbackAnswer.tooDifficult));
      await settle(tester);
      await tapVisible(tester, chip(HomeFeedbackAnswer.liked));
      await settle(tester);
      expect(saved(), {
        HomeFeedbackAnswer.tooDifficult,
        HomeFeedbackAnswer.liked,
      });
      await tapVisible(tester, chip(HomeFeedbackAnswer.tooEasy));
      await settle(tester);
      expect(saved(), {HomeFeedbackAnswer.tooEasy, HomeFeedbackAnswer.liked});
      await tapVisible(tester, chip(HomeFeedbackAnswer.tooEasy));
      await settle(tester);
      await tapVisible(tester, chip(HomeFeedbackAnswer.liked));
      await settle(tester);
      expect(saved(), isNull);
      // No free text anywhere.
      expect(find.byType(TextField), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an answer that cannot be saved says so and is not shown as '
        'chosen', (tester) async {
      setDevice(tester, _device('phone_small'), Orientation.portrait);
      final h = ParentHarness();
      final a = await _doneToday(h);
      await pumpParent(tester, harness: h, location: '/parent/activities');
      h.repository.failWith = ParentDataFailure.offline;
      final chip = _key('parentFeedback_${a.id}_liked');
      await tapVisible(tester, chip);
      await settle(tester);
      expect(
        find.text(
          'The answer was not saved. Check the connection and try again.',
        ),
        findsOneWidget,
      );
      expect(tester.widget<FilterChip>(chip).selected, isFalse);
    });
  });

  group('BK-136 what each game is for (P08)', () {
    for (final code in ['ar', 'en']) {
      test('every bundled activity has a text ($code)', () async {
        final container = ProviderContainer(
          overrides: [
            contentReaderProvider.overrideWithValue(readBundledContent),
          ],
        );
        addTearDown(container.dispose);
        final guides = await container.read(
          generalGuidanceProvider((
            domains: guideDomains(SkillWorld.values.map((w) => w.domainCode)),
            languageCode: code,
          )).future,
        );
        final files = [
          for (final f in Directory(
            'assets/content/shared/activities',
          ).listSync().whereType<File>())
            if (f.path.endsWith('.json')) f,
        ];
        expect(files.length, greaterThanOrEqualTo(demoActivityIds.length));
        final skills = <String, String>{};
        for (final f in files) {
          final json = jsonDecode(f.readAsStringSync()) as Map;
          final target = json['targetSkills'];
          skills[f.path] = '${(target as Map)['primary']}';
        }
        for (final id in demoActivityIds) {
          final a = await container.read(activityProvider(id).future);
          skills[id] = a.config.targetSkills.primary.value;
        }
        for (final e in skills.entries) {
          final help = helpForSkill(guides, e.value);
          expect(help, isNotNull, reason: '${e.key} ${e.value}');
          expect(help!.whatItTrains, isNotEmpty);
          expect(help.howToHelp, isNotEmpty);
          // Plain words: no skill codes.
          expect(
            '${help.whatItTrains} ${help.howToHelp}',
            isNot(matches(RegExp('[A-Z]{3}[.-]'))),
          );
        }
      });
    }

    testWidgets('reached from P07 and P02; back returns', (tester) async {
      setDevice(tester, _device('phone_small'), Orientation.portrait);
      for (final (from, screen) in [
        ('/parent/ideas', 'parentIdeasScreen'),
        ('/parent/activities', 'parentActivitiesScreen'),
      ]) {
        await pumpParent(tester, location: from);
        await tapVisible(tester, _key('parentGamesOpen'));
        await settle(tester);
        expect(_key('parentGamesScreen'), findsOneWidget);
        await tapVisible(tester, _key('adultBackButton'));
        await settle(tester);
        expect(_key(screen), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets('a world has its games, each opens its explanation', (
      tester,
    ) async {
      setDevice(tester, _device('phone_small'), Orientation.portrait);
      await pumpParent(tester, location: '/parent/games');
      await waitForGames(tester);
      expect(_key('parentGames_thinking'), findsOneWidget);
      await tapVisible(tester, _key('parentFilter_independence'));
      await settle(tester);
      expect(_key('parentGames_thinking'), findsNothing);
      final game = find.descendant(
        of: _key('parentGames_independence'),
        matching: find.byType(ExpansionTile),
      );
      expect(game, findsWidgets);
      expect(find.text('What it practises'), findsNothing);
      await tapVisible(tester, game.first);
      await settle(tester);
      expect(find.text('What it practises'), findsOneWidget);
      expect(find.text('How you can help'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('BK-136 reminder', () {
    test('off at first: nothing asked, nothing set', () async {
      final r = _FakeReminder();
      final c = _container(r, MemoryParentDeviceStore());
      await pumpEventQueue();
      expect(c.read(parentReminderProvider).on, isFalse);
      expect(r.asked, 0);
      expect(r.scheduled, isEmpty);
    });

    test('on asks once, sets the time, survives a restart', () async {
      final r = _FakeReminder();
      final store = MemoryParentDeviceStore();
      final c = _container(r, store);
      final n = c.read(parentReminderProvider.notifier);
      await n.turnOn();
      await n.changeTime(const TimeOfDay(hour: 18, minute: 30));
      expect(r.asked, 1);
      expect(r.scheduled.last.$1, const TimeOfDay(hour: 18, minute: 30));
      final again = _container(_FakeReminder(), store);
      await pumpEventQueue();
      expect(
        again.read(parentReminderProvider),
        const ReminderChoice(on: true, time: TimeOfDay(hour: 18, minute: 30)),
      );
      await n.turnOff();
      expect(r.cancelled, 1);
      expect(jsonDecode(store.values[ParentReminder.key]!), {
        'on': false,
        'minutes': 18 * 60 + 30,
      });
    });

    test('permission refused: stays off and says so', () async {
      final r = _FakeReminder(allow: false);
      final c = _container(r, MemoryParentDeviceStore());
      await c.read(parentReminderProvider.notifier).turnOn();
      expect(
        c.read(parentReminderProvider),
        const ReminderChoice(refused: true),
      );
      expect(r.scheduled, isEmpty);
    });

    test('the message has no name, no days in a row; follows the language', () {
      for (final code in ['ar', 'en']) {
        final l = lookupAppLocalizations(Locale(code));
        for (final text in [
          l.parentReminderMessageTitle,
          l.parentReminderMessageBody,
        ]) {
          for (final word in ['Sara', 'سارة', 'day', 'يوم', 'miss', '{']) {
            expect(text, isNot(contains(word)));
          }
        }
      }
    });

    test('next time today or tomorrow; the zone keeps the hour', () {
      const five = TimeOfDay(hour: 17, minute: 0);
      expect(
        nextReminder(DateTime(2027, 2, 3, 10), five),
        DateTime(2027, 2, 3, 17),
      );
      expect(
        nextReminder(DateTime(2027, 2, 28, 17), five),
        DateTime(2027, 3, 1, 17),
      );
      tzdata.initializeTimeZones();
      final next = DateTime(2027, 2, 3, 17);
      expect(
        reminderZone(next).name,
        next.timeZoneOffset == const Duration(hours: 2)
            ? 'Africa/Cairo'
            : 'Etc/UTC',
      );
    });

    test('no reminder outside phones and tablets with a scheduler', () {
      expect(const NoReminderScheduler().available, isFalse);
    });

    testWidgets('A06: no setting without a device that can remind', (
      tester,
    ) async {
      setDevice(tester, _device('phone_small'), Orientation.portrait);
      final h = await pumpIdentityApp(tester);
      await signInAs(tester, 'guardian@example.test');
      h.container.read(routerProvider).go('/settings');
      await settle(tester);
      expect(
        find.byKey(const Key('settingsReminder'), skipOffstage: false),
        findsNothing,
      );
    });
  });

  group('text at 200 %', () {
    for (final code in ['ar', 'en']) {
      for (final location in [
        '/parent',
        '/parent/activities',
        '/parent/ideas',
        '/parent/games',
        '/settings',
      ]) {
        testWidgets('$location $code', (tester) async {
          setDevice(tester, _device('phone_small'), Orientation.portrait);
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final h = ParentHarness();
          await _doneToday(h);
          await pumpParentWithReminder(tester, h, location, Locale(code));
          await settle(tester);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  for (final code in ['ar', 'en']) {
    for (final (device, o) in [
      ('phone_small', Orientation.portrait),
      ('ipad11', Orientation.landscape),
    ]) {
      for (final (screen, location, open)
          in <
            (String, String, Future<void> Function(WidgetTester, ParentHarness))
          >[
            (
              'BK-135_ideas_world',
              '/parent/ideas',
              (t, h) async {
                await tapVisible(t, _key('parentIdeaKeep_OST-COG-0001'));
                await tapVisible(t, _key('parentFilter_thinking'));
              },
            ),
            (
              'BK-136_feedback',
              '/parent/activities',
              (t, h) async {
                final a = await _doneToday(h);
                for (final x in ['liked', 'needed_help']) {
                  await tapVisible(t, _key('parentFeedback_${a.id}_$x'));
                  await settle(t);
                }
                await t.ensureVisible(_key('parentFeedback_${a.id}'));
              },
            ),
            (
              'BK-136_games',
              '/parent/games',
              (t, h) async {
                await waitForGames(t);
                await tapVisible(
                  t,
                  find
                      .descendant(
                        of: _key('parentGames_thinking'),
                        matching: find.byType(ExpansionTile),
                      )
                      .first,
                );
                // Back to the top of the page.
                await t.ensureVisible(_key('parentWorldFilter'));
              },
            ),
            (
              'BK-136_reminder',
              '/settings',
              (t, h) async {
                await tapVisible(t, _key('settingsReminder'));
                await settle(t);
                await t.ensureVisible(_key('settingsReminderTime'));
              },
            ),
          ]) {
        final name = '${screen}_${code}_${device}_${o.name}';
        testWidgets(name, (tester) async {
          setDevice(tester, _device(device), o);
          final h = ParentHarness();
          await _doneToday(h);
          await pumpParentWithReminder(tester, h, location, Locale(code));
          await settle(tester);
          await open(tester, h);
          await settle(tester);
          await precacheImages(tester);
          await settle(tester);
          expect(tester.takeException(), isNull);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/$name.png'),
          );
        });
      }
    }
  }
}
