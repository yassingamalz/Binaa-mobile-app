// BK-128: more for the parents, FICTIONAL data.
// - P01 today: what is open today, one thing to do per activity; done or
//   answered activities leave the card; no play button without consent.
// - P01 week: days and worlds with a home activity done.
// - Idea of the day and P07: ideas without a screen, tips for all worlds.
// - P03: past weeks, done / not done only.
// Goldens: P01 scrolled to today, P07, P03 previous week:
//   flutter test --update-goldens test/bk128_parents_test.dart
import 'package:binaa_app/src/features/parent/fake_parent_repository.dart';
import 'package:binaa_app/src/features/parent/parent_ideas.dart';
import 'package:binaa_app/src/features/parent/parent_models.dart';
import 'package:binaa_app/src/features/parent/parent_today.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk075_077_parent_test.dart' show ParentHarness, pumpParent;
import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);
Finder _key(String k) => find.byKey(Key(k));

const _sara = 'a-demo-0001';

Future<ParentOverview> _overview(ParentHarness h, DateTime day) async {
  return h.repository.overview(
    FakeParentRepository.sara,
    from: weekStart(day),
    to: weekEnd(day),
  );
}

void main() {
  setUpAll(loadTestFonts);
  final today = DateTime(2027, 2, 3);

  test('open today: not done today and still planned this week', () async {
    final h = ParentHarness();
    final o = await _overview(h, today);
    final open = openToday(o, today);
    expect(open, isNotEmpty);
    for (final a in o.assignments) {
      final expected =
          !o.doneOn(a.id, today) &&
          o.reportedOn(a.id, today) == null &&
          o.doneDays(a.id) < (a.frequencyPerWeek ?? 1);
      expect(open.contains(a), expected, reason: a.id);
    }
  });

  test('the idea changes every day and all come round', () {
    HomeIdea idea(int i) => HomeIdea(
      id: '$i',
      domain: 'COG',
      title: '',
      task: '',
      whatItTrains: '',
      howToHelp: '',
      howLong: '',
      ifFrustrated: '',
    );
    final all = [for (var i = 0; i < 8; i++) idea(i)];
    final days = [
      for (var d = 0; d < 8; d++) ideaOfTheDay(all, DateTime(2027, 2, 3 + d)),
    ];
    expect(days.toSet(), all.toSet());
    expect(ideaOfTheDay(const [], today), isNull);
  });

  testWidgets('P01: a task answered "we did it" leaves today', (tester) async {
    setDevice(tester, _device('ipad11'), Orientation.portrait);
    final h = await pumpParent(tester);
    final task = (await _overview(
      h,
      today,
    )).assignments.firstWhere((a) => a.kind != AssignmentKind.activity);
    final row = _key('parentToday_${task.id}');
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(row, findsOneWidget);
    await tapVisible(
      tester,
      find.descendant(of: row, matching: find.text('We did it today')),
    );
    await settle(tester);
    expect(row, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('P01: play now opens child mode', (tester) async {
    setDevice(tester, _device('phone_small'), Orientation.portrait);
    await pumpParent(tester);
    await tapVisible(tester, _key('parentTodayPlay_$_sara'));
    await settleChildMode(tester);
    expect(_key('parentHomeScreen'), findsNothing);
  });

  testWidgets('P01 → P07: ideas with how to help, tips for every world', (
    tester,
  ) async {
    setDevice(tester, _device('phone_small'), Orientation.portrait);
    await pumpParent(tester);
    await tapVisible(tester, _key('parentNavIdeas'));
    await settle(tester);
    expect(_key('parentIdeasScreen'), findsOneWidget);
    expect(_key('parentIdea_OST-DLS-0001'), findsOneWidget);
    await tapVisible(tester, _key('parentIdeaHelp_OST-DLS-0001'));
    await settle(tester);
    expect(find.text('How to help'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('P03: eight weeks back, never forward of this week', (
    tester,
  ) async {
    setDevice(tester, _device('phone_small'), Orientation.portrait);
    await pumpParent(tester, location: '/parent/progress');
    String shown() => tester.widget<Text>(_key('parentWeekShown')).data!;
    final now = shown();
    IconButton button(String k) => tester.widget<IconButton>(_key(k));
    expect(button('parentWeekNext').onPressed, isNull);
    for (var i = 0; i < 8; i++) {
      await tapVisible(tester, _key('parentWeekPrevious'));
      await settle(tester);
    }
    expect(button('parentWeekPrevious').onPressed, isNull);
    expect(shown(), isNot(now));
    // Marks only: no "this week" words, no comparison, no percentage.
    expect(find.textContaining('this week'), findsNothing);
    expect(find.textContaining('%'), findsNothing);
    await tapVisible(tester, _key('parentWeekNext'));
    await settle(tester);
    expect(button('parentWeekPrevious').onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  for (final code in ['ar', 'en']) {
    for (final (device, o) in [
      ('phone_small', Orientation.portrait),
      ('ipad11', Orientation.landscape),
    ]) {
      for (final (screen, location, open)
          in <(String, String, Future<void> Function(WidgetTester))>[
            (
              'today',
              '/parent',
              (t) => t.ensureVisible(_key('parentIdeaOfTheDay')),
            ),
            ('ideas', '/parent/ideas', (t) async {}),
            (
              'past_week',
              '/parent/progress',
              (t) => tapVisible(t, _key('parentWeekPrevious')),
            ),
          ]) {
        final name = 'BK-128_${screen}_${code}_${device}_${o.name}';
        testWidgets(name, (tester) async {
          setDevice(tester, _device(device), o);
          await pumpParent(tester, location: location, locale: Locale(code));
          await settle(tester);
          await open(tester);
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
