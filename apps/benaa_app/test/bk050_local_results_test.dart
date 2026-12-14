// BK-050 in the app: result events of the player go to the encrypted
// outbox of packages/data; a failed write never reaches the child.
import 'package:benaa_app/src/data/local_results.dart';
import 'package:benaa_app/src/play/activity_catalog.dart';
import 'package:benaa_data/benaa_data.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Store implements OutboxResultStore {
  _Store({this.fail = false});
  final bool fail;
  final List<ResultEvent> stored = [];

  @override
  Future<bool> enqueue(ResultEvent event) async {
    if (fail) throw StateError('no cipher');
    stored.add(event);
    return true;
  }
}

/// A fictional trial event (no child data, CLAUDE.md section 2).
ResultEvent _event() => ResultEvent(
  eventId: 'aaaaaaaa-aaaa-4aaa-8aaa-000000000001',
  eventType: ResultEventType.trialResult,
  childRef: demoChildRefUuid,
  sessionId: '33333333-3333-4333-8333-333333333333',
  activityId: ActivityId('ACT-ODD_SHAPE-0001'),
  activityVersion: 1,
  engineId: EngineId('ENG.ODD_ONE_OUT'),
  skillIds: TargetSkills(primary: SkillId('VIS.DSC')),
  context: PlayContext.home,
  isFreePractice: true,
  deviceTime: DateTime.utc(2026, 12, 14, 10),
  deviceTzOffsetMin: 120,
  appVersion: benaaAppVersion,
  payload: TrialResultPayload(
    trialIndex: 0,
    itemId: 'shape_circle_blue',
    outcome: TrialOutcome.correct,
    attempts: 1,
    responseTimeMs: ResponseTimes(first: 900, last: 900),
    hintsUsed: 0,
    highestHintLevel: 0,
    assisted: false,
    independent: true,
  ).toJson(),
);

void main() {
  test('the player writes into the outbox', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(
      container.read(resultSinkProvider.select((s) => s.runtimeType)),
      OutboxResultSink,
    );
  });

  test('stored events go to the store, failed ones stay in memory', () async {
    final ok = _Store();
    OutboxResultSink(ok).add(_event());
    await Future<void>.delayed(Duration.zero);
    expect(ok.stored, hasLength(1));

    final broken = OutboxResultSink(_Store(fail: true));
    broken.add(_event());
    await Future<void>.delayed(Duration.zero);
    expect(broken.unsaved, hasLength(1));
  });
}
