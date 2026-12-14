// BK-052: the contract checks must fail for engines that break the rules,
// otherwise the suite would prove nothing.
import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_game_engine/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/demo_engine.dart';

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: BenaaTheme.light(),
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('minimum target size: a 40 dp target fails', (tester) async {
    await _pump(
      tester,
      const SizedBox.square(key: ValueKey('small'), dimension: 40),
    );
    expect(
      () => expectMinimumTargetSize(
        tester,
        find.byKey(const ValueKey('small')),
        min: BenaaSizes.childTouchTarget,
      ),
      throwsA(isA<TestFailure>()),
    );
    expect(
      () => expectMinimumTargetSize(
        tester,
        find.byKey(const ValueKey('missing')),
        min: 48,
      ),
      throwsA(isA<TestFailure>()),
    );
  });

  testWidgets('punishment: a cross icon fails', (tester) async {
    await _pump(tester, const Icon(Icons.close));
    expect(() => expectNoPunishmentCues(tester), throwsA(isA<TestFailure>()));
  });

  testWidgets('punishment: the error colour fails', (tester) async {
    await _pump(
      tester,
      Builder(
        builder: (context) => ColoredBox(
          color: Theme.of(context).colorScheme.error,
          child: const SizedBox.square(dimension: 80),
        ),
      ),
    );
    expect(() => expectNoPunishmentCues(tester), throwsA(isA<TestFailure>()));
  });

  testWidgets('punishment: a neutral screen passes', (tester) async {
    await _pump(tester, const Icon(Icons.refresh));
    expectNoPunishmentCues(tester);
  });

  testWidgets('drag without tap alternative fails', (tester) async {
    await _pump(
      tester,
      const Draggable<String>(
        data: 'item',
        feedback: SizedBox.square(dimension: 64),
        child: SizedBox.square(dimension: 64),
      ),
    );
    expect(() => expectNoDraggables(tester), throwsA(isA<TestFailure>()));
  });

  testWidgets('idle animation fails the low-stimulation check', (tester) async {
    await _pump(tester, const CircularProgressIndicator());
    Object? failure;
    try {
      await expectNoIdleAnimation(tester);
    } on TestFailure catch (e) {
      failure = e;
    }
    expect(failure, isA<TestFailure>());
  });

  test('event stream: missing activity_ended fails', () {
    expect(
      () => expectValidEventStream(
        const [],
        activity: demoActivity(),
        session: fictionalPlaySession(),
        completed: true,
      ),
      throwsA(isA<TestFailure>()),
    );
  });

  test('event stream: wrong completed flag fails', () async {
    final sink = RecordingResultSink();
    final runner = ActivityRunner(
      preset: DemoTapPreset(),
      activity: demoActivity(),
      session: fictionalPlaySession(),
      sink: sink,
    );
    await runner.start();
    await runner.exitEarly();
    expect(sink.types, [
      ResultEventType.activityStarted,
      ResultEventType.activityEnded,
    ]);
    expect(
      () => expectValidEventStream(
        sink.events,
        activity: demoActivity(),
        session: fictionalPlaySession(),
        completed: true,
      ),
      throwsA(isA<TestFailure>()),
    );
  });
}
