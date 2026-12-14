import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_game_engine/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/demo_engine.dart';

void main() {
  group('UuidV4', () {
    test('canonical version-4 form, accepted by ResultEvent', () {
      final u = UuidV4();
      final pattern = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      final ids = {for (var i = 0; i < 200; i++) u.next()};
      expect(ids, hasLength(200));
      expect(ids.every(pattern.hasMatch), isTrue);
    });
  });

  group('ResultEmitter', () {
    test(
      'common fields, device time zone offset, written to the sink',
      () async {
        final sink = RecordingResultSink();
        final clock = FakeEngineClock(DateTime.utc(2026, 3, 1, 8));
        final e = await ResultEmitter(
          sink: sink,
          session: fictionalPlaySession(context: PlayContext.centerSession),
          activity: demoActivity(),
          clock: clock,
          uuid: seededUuid(),
        ).emit(ResultEventType.adultAssist, {'trialIndex': 0});
        expect(sink.events.single, e);
        expect(e.context, PlayContext.centerSession);
        expect(e.source, ResultSource.game);
        expect(e.queuedOffline, isFalse);
        expect(e.deviceTzOffsetMin, 0);
        expect(e.deviceTime, DateTime.utc(2026, 3, 1, 8));
      },
    );
  });

  group('HintConfig', () {
    test('levels must be 1-4', () {
      expect(
        () => HintLadder(const HintConfig(levels: [0])),
        throwsArgumentError,
      );
      expect(
        () => HintLadder(const HintConfig(levels: [5])),
        throwsArgumentError,
      );
      expect(
        () => HintLadder(
          const HintConfig(levels: [1], autoAfterWrongAttempts: 0),
        ),
        throwsArgumentError,
      );
    });
  });

  group('ResolvedActivity', () {
    test('rejects values the runner cannot play', () {
      expect(() => demoActivity(questionCount: 0), throwsArgumentError);
      expect(
        () => demoActivity(maxAttemptsBeforeModel: 0),
        throwsArgumentError,
      );
    });
  });

  group('PlayAreaMetrics (NFR-A11Y-01)', () {
    test('never below the minimum target; pages instead', () {
      const m = PlayAreaMetrics(Size(300, 200));
      final fit = m.fitGrid(12);
      expect(fit.targetSize, greaterThanOrEqualTo(BenaaSizes.childTouchTarget));
      expect(fit.paged, isTrue);
      expect(fit.itemsPerPage, lessThan(12));
      expect(fit.columns * fit.rows, greaterThanOrEqualTo(fit.itemsPerPage));
    });

    test('few items on a tablet: one page, large targets, capped', () {
      const m = PlayAreaMetrics(Size(1194, 780));
      final fit = m.fitGrid(4);
      expect(fit.paged, isFalse);
      expect(fit.targetSize, 200);
      expect(m.sizeClass, WindowSizeClass.expanded);
    });

    test('rejects zero items', () {
      expect(
        () => const PlayAreaMetrics(Size(100, 100)).fitGrid(0),
        throwsArgumentError,
      );
    });
  });

  group('DirectionHelper (docs/04 2.8)', () {
    test('reading order starts at the start edge', () {
      const rtl = DirectionHelper(TextDirection.rtl);
      const ltr = DirectionHelper(TextDirection.ltr);
      expect(rtl.visualOrder([1, 2, 3]), [3, 2, 1]);
      expect(ltr.visualOrder([1, 2, 3]), [1, 2, 3]);
    });

    test('content images are not mirrored unless the asset asks', () {
      const rtl = DirectionHelper(TextDirection.rtl);
      expect(rtl.mirrorImage(mirrorInRtl: false), isFalse);
      expect(rtl.mirrorImage(mirrorInRtl: true), isTrue);
      expect(
        const DirectionHelper(TextDirection.ltr).mirrorImage(mirrorInRtl: true),
        isFalse,
      );
    });
  });

  group('ActivityTotals', () {
    test('keeps independent and assisted apart (FR-RA-05)', () {
      TrialResultPayload p(TrialOutcome o, {required bool assisted}) =>
          TrialResultPayload(
            trialIndex: 0,
            itemId: 'item-1',
            outcome: o,
            attempts: 1,
            responseTimeMs: ResponseTimes(first: 1, last: 1),
            hintsUsed: assisted ? 1 : 0,
            highestHintLevel: assisted ? 1 : 0,
            assisted: assisted,
            independent: !assisted,
          );
      final t = ActivityTotals.of([
        p(TrialOutcome.correct, assisted: false),
        p(TrialOutcome.correct, assisted: true),
        p(TrialOutcome.timedOut, assisted: false),
      ]);
      expect(t.toJson(), {
        'correct': 2,
        'incorrect': 0,
        'timedOut': 1,
        'modelled': 0,
        'attempts': 3,
        'hintsUsed': 1,
        'assisted': 1,
        'independent': 2,
      });
    });
  });
}
