// BK-129: the games follow the child, only without a specialist's plan.
// Pure rule (GameFit), today's session, the next game of a world, and the
// thresholds shared with the dashboard (BK-089).
import 'dart:async';
import 'dart:io';

import 'package:binaa_app/src/app/providers.dart';
import 'package:binaa_app/src/child/fitting_games.dart';
import 'package:binaa_app/src/child/skill_world.dart';
import 'package:binaa_app/src/child/world_activities.dart';
import 'package:binaa_app/src/data/local_results.dart';
import 'package:binaa_app/src/demo/demo_child_profile.dart';
import 'package:binaa_app/src/features/child/child_data.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// A run of ten questions, [right] of them right without help.
PlayRun _run(String id, int right, {bool completed = true}) => PlayRun(
  activityId: 'ACT-$id',
  completed: completed,
  trials: 10,
  independent: right,
);

var _n = 0;

ResultEvent _ended(
  String id,
  DateTime time, {
  int done = 10,
  int assisted = 0,
  bool completed = true,
  String childRef = demoChildRefUuid,
}) => ResultEvent(
  eventId:
      'bbbbbbbb-bbbb-4bbb-8bbb-${(++_n).toRadixString(16).padLeft(12, '0')}',
  eventType: ResultEventType.activityEnded,
  childRef: childRef,
  sessionId: '33333333-3333-4333-8333-333333333333',
  activityId: ActivityId('ACT-$id'),
  activityVersion: 1,
  engineId: EngineId('ENG.COUNTING'),
  skillIds: TargetSkills(primary: SkillId('ACA.CNT')),
  context: PlayContext.home,
  isFreePractice: true,
  deviceTime: time,
  deviceTzOffsetMin: 0,
  appVersion: '0.1.0',
  payload: {
    'completed': completed,
    'trialsDone': done,
    'trialsTotal': 10,
    'correct': done,
    'modelled': 0,
    'assisted': assisted,
  },
);

final _now = DateTime(2026, 12, 22, 10);

ProviderContainer _container({
  List<ResultEvent> stored = const [],
  StoredResultsReader? reader,
  String? childRef,
  List<String>? plan,
}) {
  final c = ProviderContainer(
    overrides: [
      contentReaderProvider.overrideWithValue(
        (path) async => File('$contentAssetRoot$path').readAsStringSync(),
      ),
      clockProvider.overrideWithValue(() => _now),
      if (plan != null) assignedActivityIdsProvider.overrideWithValue(plan),
      storedResultsReaderProvider.overrideWithValue(
        reader ??
            (childRef, since) async => [
              for (final e in stored)
                if (!e.deviceTime.isBefore(since)) e,
            ],
      ),
      currentChildProvider.overrideWithValue(
        childRef == null
            ? demoChildProfile
            : DemoChildProfile(
                childRef: childRef,
                nameAr: 'طفل',
                nameEn: 'Child',
                gender: 'other',
                journeyStage: 1,
                stageProgress: 0,
                activitiesCompleted: 0,
                stars: 0,
                badges: 0,
                todayActivityCount: 5,
              ),
      ),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

String _id(LoadedActivity a) => a.config.activityId.value.substring(4);

void main() {
  late List<LoadedActivity> all;
  setUpAll(() async {
    final c = _container();
    all = [
      for (final id in demoActivityIds)
        if (await c.read(activityProvider(id).future) case final a
            when c.read(offeredHereProvider)(a))
          a,
    ];
  });
  LoadedActivity game(String id) => all.firstWhere((a) => _id(a) == id);
  String fitted(String planned, List<PlayRun> runs) =>
      _id(GameFit(all, runs).inPlaceOf(game(planned)));

  group('the rule', () {
    // Counting: 0001 is D1, 0002 is D2, 0003 is D3.
    test('no results: nothing changes', () {
      for (final a in all) {
        expect(GameFit(all, const []).inPlaceOf(a), same(a));
        expect(GameFit(all, const []).after(a), isNull);
      }
    });

    test('two good runs: the next harder game, one level at a time', () {
      const one = 'COUNTING-0001';
      expect(fitted(one, [_run(one, 8)]), one);
      expect(fitted(one, [_run(one, 8), _run(one, 7)]), one);
      final two = [_run(one, 8), _run(one, 10)];
      expect(fitted(one, two), 'COUNTING-0002');
      // A harder one that comes round by itself stays.
      expect(fitted('COUNTING-0003', two), 'COUNTING-0003');
      // The first good run on the new level is not enough for the next.
      final three = [...two, _run('COUNTING-0002', 9)];
      expect(fitted(one, three), one);
      expect(
        fitted(one, [...three, _run('COUNTING-0002', 9)]),
        'COUNTING-0003',
      );
    });

    test('a hard run: an easier game; 40 % is not hard yet', () {
      const two = 'COUNTING-0002';
      expect(fitted(two, [_run(two, 3)]), 'COUNTING-0001');
      expect(fitted(two, [_run(two, 4)]), two);
      expect(fitted('COUNTING-0003', [_run(two, 3)]), 'COUNTING-0001');
      // Good runs before do not matter: the last one was hard.
      expect(
        fitted(two, [_run(two, 10), _run(two, 10), _run(two, 0)]),
        'COUNTING-0001',
      );
    });

    test('a hard run on the easiest level: at least not a harder one', () {
      final runs = [_run('COUNTING-0001', 1)];
      expect(fitted('COUNTING-0001', runs), 'COUNTING-0001');
      expect(fitted('COUNTING-0003', runs), 'COUNTING-0001');
    });

    test('left early twice in a row: easier; once: as before', () {
      const two = 'COUNTING-0002';
      final left = _run(two, 0, completed: false);
      expect(fitted(two, [left]), two);
      expect(fitted(two, [left, _run(two, 6), left]), two);
      expect(fitted(two, [left, left]), 'COUNTING-0001');
    });

    test('the hardest level goes well: as before', () {
      const three = 'COUNTING-0003';
      final runs = [_run(three, 10), _run(three, 10)];
      for (final id in ['COUNTING-0001', 'COUNTING-0002', three]) {
        expect(fitted(id, runs), id);
      }
    });

    test('one kind does not move another kind or world', () {
      final runs = [_run('COUNTING-0002', 0), _run('MAZE-0002', 0)];
      expect(fitted('COMPARE_SIZE-0002', runs), 'COMPARE_SIZE-0002');
      expect(fitted('MATCH_OBJECT-0002', runs), 'MATCH_OBJECT-0002');
    });

    test('free colouring says nothing and is never replaced', () {
      const free = 'COLORING-0003';
      final runs = [_run(free, 10), _run(free, 10)];
      expect(fitted(free, runs), free);
      expect(fitted('TRACE-0001', runs), 'TRACE-0001');
      final none = [_run('COLORING-0004', 0), _run('TRACE-0004', 0)];
      expect(fitted('COLORING-0004', none), 'COLORING-0004');
    });

    test('several games of that level: the one not played longest', () {
      // Trace D1: 0001 and 0004.
      final hard = [_run('TRACE-0004', 9), _run('TRACE-0002', 2)];
      expect(fitted('TRACE-0002', hard), 'TRACE-0001');
      expect(
        fitted('TRACE-0002', [_run('TRACE-0001', 9), _run('TRACE-0002', 2)]),
        'TRACE-0004',
      );
    });

    test('unknown games in the results are ignored', () {
      expect(
        fitted('COUNTING-0001', [_run('GONE-0001', 9), _run('GONE-0001', 9)]),
        'COUNTING-0001',
      );
    });
  });

  test('runs from events: order, help, doubles', () {
    final late = _ended('COUNTING-0002', _now, done: 6, assisted: 2);
    final runs = playRunsOf([
      late,
      _ended('COUNTING-0001', _now.subtract(const Duration(hours: 1))),
      late,
    ]);
    expect(runs.map((r) => r.activityId), [
      'ACT-COUNTING-0001',
      'ACT-COUNTING-0002',
    ]);
    expect(runs.first.independentPct, 100);
    expect(runs.last.independent, 4);
  });

  group("today's session", () {
    /// Everything of [level] played once with [right] right answers.
    List<PlayRun> played(String level, int right) => [
      for (final a in all)
        if (a.config.difficulty == level) _run(_id(a), right),
    ];

    test('stays five games of five worlds, easier first', () {
      for (final runs in [
        played('D1', 10),
        played('D2', 0),
        [...played('D1', 10), ...played('D2', 10)],
      ]) {
        for (var d = 0; d < 60; d++) {
          final day = DateTime(2026, 12, 22 + d);
          final s = dailySession(all, day, runs: runs);
          expect(s.toSet(), hasLength(dailySessionSize));
          expect({for (final a in s) a.config.domain}, hasLength(5));
          final levels = [for (final a in s) a.config.difficulty!];
          expect(levels, [...levels]..sort());
          expect(dailySession(all, day, runs: runs), s);
        }
      }
    });

    test('follows the results', () {
      double mean(List<PlayRun> runs) {
        final levels = [
          for (var d = 0; d < 60; d++)
            for (final a in dailySession(
              all,
              DateTime(2026, 12, 22 + d),
              runs: runs,
            ))
              int.parse(a.config.difficulty!.substring(1)),
        ];
        return levels.reduce((a, b) => a + b) / levels.length;
      }

      final usual = mean(const []);
      expect(mean(played('D2', 0)), lessThan(usual));
      expect(
        mean([...played('D1', 10), ...played('D1', 10)]),
        greaterThan(usual),
      );
    });

    test('every game still comes round for a child who does well', () {
      final runs = <PlayRun>[];
      final seen = <String>{};
      for (var d = 0; d < 180; d++) {
        for (final a in dailySession(
          all,
          DateTime(2026, 12, 22 + d),
          runs: [...runs],
        )) {
          seen.add(_id(a));
          runs.add(_run(_id(a), 10));
        }
      }
      expect({for (final a in all) _id(a)}.difference(seen), isEmpty);
    });

    test('made from the days before, so it stays the same all day', () async {
      List<String> ids(List<TodayItem> items) => [
        for (final i in items) i.activityId,
      ];
      final usual = ids(
        await _container().read(todayActivitiesProvider.future),
      );
      final today = [
        for (final id in usual)
          for (var i = 0; i < 2; i++) _ended(id.substring(4), _now),
      ];
      expect(
        ids(
          await _container(stored: today).read(todayActivitiesProvider.future),
        ),
        usual,
      );
      final yesterday = [
        for (final id in usual)
          for (var i = 0; i < 2; i++)
            _ended(id.substring(4), _now.subtract(const Duration(days: 1))),
      ];
      expect(
        ids(
          await _container(stored: yesterday)
              .read(todayActivitiesProvider.future),
        ),
        isNot(usual),
      );
      // A store that cannot open (tried again and again by Riverpod).
      final broken = ProviderContainer(
        overrides: [
          contentReaderProvider.overrideWithValue(
            (path) async => File('$contentAssetRoot$path').readAsStringSync(),
          ),
          clockProvider.overrideWithValue(() => _now),
          storedResultsReaderProvider.overrideWith(
            (ref) => throw StateError('no key storage'),
          ),
        ],
      );
      addTearDown(broken.dispose);
      expect(ids(await broken.read(todayActivitiesProvider.future)), usual);
      // A store that never answers: the child does not wait for it.
      expect(
        ids(
          await _container(
            reader: (_, _) => Completer<List<ResultEvent>>().future,
          ).read(todayActivitiesProvider.future),
        ),
        usual,
      );
      // No readable results: the session of always.
      expect(
        ids(
          await _container(reader: (_, _) async => throw StateError('no store'))
              .read(todayActivitiesProvider.future),
        ),
        usual,
      );
    });
  });

  group('the next game of the world', () {
    Future<String> after(ProviderContainer c, String id) => c.read(
      nextInWorldProvider((world: SkillWorld.learning, activityId: 'ACT-$id'))
          .future,
    );
    List<ResultEvent> twice(String id, {int assisted = 0, String? child}) => [
      for (var i = 2; i > 0; i--)
        _ended(
          id,
          _now.subtract(Duration(minutes: i)),
          assisted: assisted,
          childRef: child ?? demoChildRefUuid,
        ),
    ];

    test('harder after two good games, easier after a hard one', () async {
      const two = 'COUNTING-0002';
      expect(await after(_container(), two), 'ACT-COMPARE_SIZE-0002');
      expect(
        await after(_container(stored: twice(two)), two),
        'ACT-COUNTING-0003',
      );
      expect(
        await after(_container(stored: twice(two, assisted: 9)), two),
        'ACT-COUNTING-0001',
      );
    });

    test('reads the results again after every game', () async {
      const two = 'COUNTING-0002';
      final stored = <ResultEvent>[];
      final c = _container(stored: stored);
      expect(await after(c, two), 'ACT-COMPARE_SIZE-0002');
      stored.addAll(twice(two));
      await c.pump();
      expect(await after(c, two), 'ACT-COUNTING-0003');
    });

    test("a specialist's plan wins: its order and games stay", () async {
      const child = '11111111-1111-4111-8111-111111111111';
      const plan = [
        'ACT-COUNTING-0002',
        'ACT-COMPARE_SIZE-0001',
        'ACT-COUNTING-0001',
        'ACT-COUNTING-0003',
      ];
      for (final assisted in [0, 9]) {
        final c = _container(
          childRef: child,
          plan: plan,
          stored: twice('COUNTING-0002', assisted: assisted, child: child),
        );
        expect(await after(c, 'COUNTING-0002'), 'ACT-COMPARE_SIZE-0001');
        expect(await c.read(runsBeforeTodayProvider.future), isEmpty);
      }
    });
  });

  test('the thresholds are those of the dashboard (BK-089)', () {
    final source = File('../dashboard/lib/src/tools/recommendations.dart')
        .readAsStringSync();
    const rules = FitRules.placeholder;
    expect(
      source,
      contains('raiseAtIndependentPct = ${rules.raiseAtIndependentPct}'),
    );
    expect(
      source,
      contains('lowerBelowIndependentPct = ${rules.lowerBelowIndependentPct}'),
    );
  });
}
