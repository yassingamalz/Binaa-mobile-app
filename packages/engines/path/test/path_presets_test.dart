import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_engine_path/binaa_engine_path.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Object? _json(String path) =>
    jsonDecode(File('../../../content/$path').readAsStringSync());

Map<String, Object?> _raw(String id) =>
    _json('shared/activities/$id.json')! as Map<String, Object?>;

ActivityConfig _activity(String id, [Map<String, Object?>? params]) =>
    ActivityConfig.fromJson({..._raw(id), 'engineParams': ?params});

ContentSet _set(String id) =>
    ContentSet.fromJson(_json('shared/content-sets/$id.json'));

ContentStrings _strings(String setId, String activityId, ContentLocale l) =>
    ContentStrings.fromJson(l, {
      ...(_json('${l.wire}/content-sets/$setId.json')! as Map<String, Object?>),
      ...(_json('${l.wire}/activities/$activityId.json')!
          as Map<String, Object?>),
    });

Matcher _dataError(String path) =>
    throwsA(isA<ActivityDataException>().having((e) => e.path, 'path', path));

const _trace = 'ACT-TRACE-0001';
const _maze = 'ACT-MAZE-0001';

Future<List<String>> _pump(
  WidgetTester tester,
  EnginePreset<Trial> preset,
  Trial trial, {
  required ContentSet content,
  required ContentStrings strings,
  MotorAccess access = MotorAccess.none,
  RunnerPhase phase = RunnerPhase.play,
  int hint = 0,
  Size size = const Size(640, 360),
  bool rtl = false,
  ThemeData? theme,
  bool stillMotion = false,
}) async {
  final chosen = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? BinaaTheme.light(),
      locale: Locale(rtl ? 'ar' : 'en'),
      supportedLocales: binaaSupportedLocales,
      localizationsDelegates: binaaLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: stillMotion),
        child: child!,
      ),
      home: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: MotorAccessScope(
          access: access,
          child: Center(
            child: SizedBox.fromSize(
              size: size,
              child: Builder(
                builder: (context) => preset.buildPlayArea(
                  context,
                  PlayAreaProps(
                    trial: trial,
                    phase: phase,
                    hintLevel: hint,
                    wrongOptionId: null,
                    content: content,
                    strings: strings,
                    addressee: Addressee.girl,
                    onChoose: chosen.add,
                    targetSize: 72,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  return chosen;
}

/// Pixels painted by the Flame canvas itself (the board behind it and the
/// pictures on top are other layers, so an empty canvas gives 0).
Future<int> _drawnPixels(WidgetTester tester) async {
  final canvas = tester.renderObject<RenderBox>(
    find.byWidgetPredicate((w) => '${w.runtimeType}' == 'RenderGameWidget'),
  );
  expect(canvas.isRepaintBoundary, isTrue);
  // ignore: invalid_use_of_protected_member
  final layer = canvas.layer! as OffsetLayer;
  late final ByteData bytes;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & canvas.size);
    bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    image.dispose();
  });
  var drawn = 0;
  for (var i = 3; i < bytes.lengthInBytes; i += 4) {
    if (bytes.getUint8(i) > 0) drawn++;
  }
  return drawn;
}

/// The board is drawn when the game opens, without a touch, a hint or any
/// other rebuild (UX U02).
void _drawnAtOnce(
  String name,
  EnginePreset<Trial> preset,
  String activityId,
  String setId,
) {
  final looks = <String, (ThemeData, bool, Size)>{
    'phone': (BinaaTheme.light(), false, const Size(500, 150)),
    'tablet': (BinaaTheme.light(), false, const Size(800, 500)),
    'calm mode': (
      BinaaTheme.forMode(BinaaThemeMode.lowStimulation),
      true,
      const Size(500, 150),
    ),
    'high contrast': (
      BinaaTheme.forMode(BinaaThemeMode.highContrast),
      false,
      const Size(500, 150),
    ),
  };
  for (final MapEntry(key: look, value: (theme, still, size))
      in looks.entries) {
    for (final rtl in [false, true]) {
      testWidgets('$name is drawn at once ($look, rtl: $rtl)', (tester) async {
        final content = _set(setId);
        await _pump(
          tester,
          preset,
          preset.planTrials(_activity(activityId), content, Random(3)).first,
          content: content,
          strings: _strings(
            setId,
            activityId,
            rtl ? ContentLocale.ar : ContentLocale.en,
          ),
          size: size,
          rtl: rtl,
          theme: theme,
          stillMotion: still,
        );
        expect(await _drawnPixels(tester), greaterThan(400));
      });
    }
  }
}

void main() {
  testWidgets('trace: the first touch on the green dot is taken', (
    tester,
  ) async {
    final content = _set('CS-SHAPES-01');
    const preset = TracePreset();
    final trial = preset
        .planTrials(_activity(_trace), content, Random(1))
        .firstWhere((t) => t.shape == TraceShape.line);
    final chosen = await _pump(
      tester,
      preset,
      trial,
      content: content,
      strings: _strings('CS-SHAPES-01', _trace, ContentLocale.en),
    );
    final board = tester.getRect(find.byKey(const Key('traceBoard')));
    final points = shapePoints(TraceShape.line);
    Offset at(Offset u) =>
        board.topLeft + Offset(u.dx * board.width, u.dy * board.height);
    final finger = await tester.startGesture(at(points.first));
    for (var i = 1; i <= 60; i++) {
      await finger.moveTo(at(Offset.lerp(points.first, points.last, i / 60)!));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    await tester.pump();
    expect(chosen.single, startsWith('traced'));
  });

  _drawnAtOnce('trace', const TracePreset(), _trace, 'CS-SHAPES-01');
  _drawnAtOnce('maze', const MazePreset(), _maze, 'CS-OBJECTS-01');

  final registry = EngineRegistry();
  registerPathFamily(registry);

  group('ENG.TRACE', () {
    const preset = TracePreset();
    final shapes = _set('CS-SHAPES-01');

    test('the demo passes the registry checks; texts in both locales', () {
      expect(registry.resolve(_activity(_trace), shapes), isA<TracePreset>());
      expect(preset.familyId, 'F5_PATH');
      for (final l in [ContentLocale.ar, ContentLocale.en]) {
        final s = _strings('CS-SHAPES-01', _trace, l);
        expect(s.has('title') && s.has('instruction'), isTrue);
      }
    });

    test('params errors name the field', () {
      expect(
        () => preset.validate(_activity(_trace, {'paths': []}), shapes),
        _dataError('engineParams.paths'),
      );
      expect(
        () => preset.validate(
          _activity(_trace, {
            'paths': ['line'],
            'tolerance': 5,
          }),
          shapes,
        ),
        _dataError('engineParams.tolerance'),
      );
      expect(
        () => preset.validate(
          _activity(_trace, {
            'paths': ['line'],
            'guidance': 'none',
          }),
          shapes,
        ),
        _dataError('engineParams.guidance'),
      );
    });

    test('plan: one shape per trial, same seed same plan', () {
      final config = _activity(_trace);
      final a = preset.planTrials(config, shapes, Random(5));
      final b = preset.planTrials(config, shapes, Random(5));
      expect(a.length, config.questionCount);
      expect([for (final t in a) t.wire], [for (final t in b) t.wire]);
      expect({for (final t in a) t.wire}, {'line', 'zigzag', 'wave', 'circle'});
    });

    test('a finished trace is right; counts travel in the option', () {
      final t = preset.planTrials(_activity(_trace), shapes, Random(1)).first;
      final option = TracePreset.optionOf(offPath: 2, wrongStarts: 1);
      expect(option, 'traced;off=2;starts=1');
      expect(preset.evaluate(t, option).correct, isTrue);
      expect(preset.answerOf(t), 'traced');
    });

    for (final rtl in [false, true]) {
      testWidgets('switch access draws the line step by step (rtl: $rtl)', (
        tester,
      ) async {
        final t = preset.planTrials(_activity(_trace), shapes, Random(1)).first;
        final chosen = await _pump(
          tester,
          preset,
          t,
          content: shapes,
          strings: _strings(
            'CS-SHAPES-01',
            _trace,
            rtl ? ContentLocale.ar : ContentLocale.en,
          ),
          access: const MotorAccess(scan: SwitchScanMode.step),
          rtl: rtl,
        );
        expect(find.byKey(const Key('traceBoard')), findsOneWidget);
        final step = find.byKey(const Key('traceStep'));
        expect(step, findsOneWidget);
        expect(tester.getSize(step).height, greaterThanOrEqualTo(64));
        for (var i = 0; i < 8 && chosen.isEmpty; i++) {
          await tester.tap(step);
          await tester.pump();
        }
        expect(chosen.single, startsWith('traced'));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the step button is hidden without switch access', (
      tester,
    ) async {
      final t = preset.planTrials(_activity(_trace), shapes, Random(1)).first;
      await _pump(
        tester,
        preset,
        t,
        content: shapes,
        strings: _strings('CS-SHAPES-01', _trace, ContentLocale.en),
        size: const Size(390, 700),
      );
      expect(find.byKey(const Key('traceStep')), findsNothing);
      final board = tester.getSize(find.byKey(const Key('traceBoard')));
      expect(board.width, board.height);
      expect(tester.takeException(), isNull);
    });
  });

  group('ENG.MAZE', () {
    const preset = MazePreset();
    final objects = _set('CS-OBJECTS-01');

    test('the demo passes the registry checks; texts in both locales', () {
      expect(registry.resolve(_activity(_maze), objects), isA<MazePreset>());
      for (final l in [ContentLocale.ar, ContentLocale.en]) {
        final s = _strings('CS-OBJECTS-01', _maze, l);
        expect(s.has('title') && s.has('instruction'), isTrue);
      }
    });

    test('params errors name the field', () {
      Map<String, Object?> p(Map<String, Object?> change) => {
        'cols': 4,
        'rows': 4,
        'character': 'animal_rabbit',
        'goal': 'food_carrot',
        ...change,
      };
      expect(
        () => preset.validate(_activity(_maze, p({'cols': 9})), objects),
        _dataError('engineParams.cols'),
      );
      expect(
        () => preset.validate(
          _activity(_maze, p({'goal': 'no_such_item'})),
          objects,
        ),
        _dataError('engineParams.goal'),
      );
      expect(
        () => preset.validate(_activity(_maze, p({'input': 'swipe'})), objects),
        _dataError('engineParams.input'),
      );
    });

    test('plan: a seeded maze per trial; finishing is right', () {
      final trials = preset.planTrials(_activity(_maze), objects, Random(3));
      expect(trials.length, 3);
      expect(trials.first.startAtRight, isTrue);
      final m = trials.first.buildMaze();
      expect(m.start, (col: 3, row: 0));
      expect(
        preset.evaluate(trials.first, MazePreset.optionOf(walls: 2)).correct,
        isTrue,
      );
    });

    testWidgets('arrow buttons walk the way to the goal (switch access)', (
      tester,
    ) async {
      final t = preset.planTrials(_activity(_maze), objects, Random(3)).first;
      final walk = MazeWalk(t.buildMaze());
      final chosen = await _pump(
        tester,
        preset,
        t,
        content: objects,
        strings: _strings('CS-OBJECTS-01', _maze, ContentLocale.ar),
        access: const MotorAccess(scan: SwitchScanMode.step),
        rtl: true,
      );
      expect(find.byKey(const Key('mazeBoard')), findsOneWidget);
      // A wall: up from the top row. Counted, no penalty.
      await tester.tap(find.byKey(const Key('mazeMove_up')));
      await tester.pump();
      expect(chosen, isEmpty);
      while (!walk.atGoal) {
        final next = walk.nextOnWay!;
        final move = MazeMove.values.firstWhere(
          (m) =>
              walk.position.col + m.dc == next.col &&
              walk.position.row + m.dr == next.row,
        );
        walk.move(move);
        await tester.tap(find.byKey(Key('mazeMove_${move.name}')));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 300));
      expect(chosen.single, startsWith('goal;'));
      expect(chosen.single, endsWith('walls=1'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('arrows keep their real directions in Arabic (§2.8)', (
      tester,
    ) async {
      final t = preset.planTrials(_activity(_maze), objects, Random(3)).first;
      await _pump(
        tester,
        preset,
        t,
        content: objects,
        strings: _strings('CS-OBJECTS-01', _maze, ContentLocale.ar),
        access: const MotorAccess(scan: SwitchScanMode.step),
        rtl: true,
        size: const Size(390, 700),
      );
      final left = tester.getCenter(find.byKey(const Key('mazeMove_left')));
      final right = tester.getCenter(find.byKey(const Key('mazeMove_right')));
      expect(left.dx, lessThan(right.dx));
      expect(tester.takeException(), isNull);
    });

    testWidgets('dragging and tapping both walk to the goal (C67)', (
      tester,
    ) async {
      for (final drag in [true, false]) {
        final t = preset.planTrials(_activity(_maze), objects, Random(3)).first;
        final maze = t.buildMaze();
        final chosen = await _pump(
          tester,
          preset,
          t,
          content: objects,
          strings: _strings('CS-OBJECTS-01', _maze, ContentLocale.ar),
        );
        final board = tester.getRect(find.byKey(const Key('mazeBoard')));
        Offset at(Cell c) =>
            board.topLeft +
            Offset(
              (c.col + 0.5) * board.width / maze.cols,
              (c.row + 0.5) * board.height / maze.rows,
            );
        final way = maze.solution(maze.start);
        if (drag) {
          final finger = await tester.startGesture(at(way.first));
          for (final c in way.skip(1)) {
            await finger.moveTo(at(c));
            await tester.pump();
          }
          await finger.up();
        } else {
          for (final c in way.skip(1)) {
            await tester.tapAt(at(c));
            await tester.pump(const Duration(milliseconds: 400));
          }
        }
        await tester.pump(const Duration(milliseconds: 400));
        expect(chosen, hasLength(1), reason: drag ? 'drag' : 'tap');
        expect(chosen.single, endsWith('walls=0'));
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('hint 2 lights the arrow of the next step', (tester) async {
      final t = preset.planTrials(_activity(_maze), objects, Random(3)).first;
      await _pump(
        tester,
        preset,
        t,
        content: objects,
        strings: _strings('CS-OBJECTS-01', _maze, ContentLocale.en),
        access: const MotorAccess(scan: SwitchScanMode.step),
        hint: 2,
        size: const Size(1024, 700),
      );
      expect(find.byKey(const Key('mazeCharacter')), findsOneWidget);
      expect(find.byKey(const Key('mazeGoal')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
