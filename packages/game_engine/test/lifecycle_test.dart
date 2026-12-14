import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LifecycleMachine (docs/04 2.4)', () {
    test('happy path to summary', () {
      final m = LifecycleMachine();
      for (final p in const [
        ActivityPhase.intro,
        ActivityPhase.instructions,
        ActivityPhase.play,
        ActivityPhase.hint,
        ActivityPhase.play,
        ActivityPhase.feedbackTryAgain,
        ActivityPhase.play,
        ActivityPhase.feedbackPositive,
        ActivityPhase.play,
        ActivityPhase.timeout,
        ActivityPhase.endReward,
        ActivityPhase.summary,
      ]) {
        m.moveTo(p);
        expect(m.phase, p);
      }
      expect(m.phase.isTerminal, isTrue);
    });

    test('illegal transitions throw', () {
      final m = LifecycleMachine();
      expect(
        () => m.moveTo(ActivityPhase.play),
        throwsA(isA<LifecycleException>()),
      );
      m
        ..moveTo(ActivityPhase.intro)
        ..moveTo(ActivityPhase.instructions);
      expect(
        () => m.moveTo(ActivityPhase.summary),
        throwsA(isA<LifecycleException>()),
      );
    });

    test('pause returns only to the phase before it', () {
      final m = LifecycleMachine()
        ..moveTo(ActivityPhase.intro)
        ..moveTo(ActivityPhase.paused);
      expect(m.beforePause, ActivityPhase.intro);
      expect(m.canMoveTo(ActivityPhase.play), isFalse);
      m.moveTo(ActivityPhase.intro);
      expect(m.beforePause, isNull);
    });

    test('exited_early from any non-terminal phase, then nothing', () {
      final m = LifecycleMachine()
        ..moveTo(ActivityPhase.paused)
        ..moveTo(ActivityPhase.exitedEarly);
      expect(m.canMoveTo(ActivityPhase.loading), isFalse);
      expect(m.canMoveTo(ActivityPhase.exitedEarly), isFalse);
    });

    test('play area only in play phases', () {
      expect(
        ActivityPhase.values.where((p) => p.showsPlayArea),
        unorderedEquals(const [
          ActivityPhase.play,
          ActivityPhase.hint,
          ActivityPhase.feedbackPositive,
          ActivityPhase.feedbackTryAgain,
          ActivityPhase.timeout,
        ]),
      );
    });
  });
}
