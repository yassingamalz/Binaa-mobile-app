import 'dart:math';

import 'package:benaa_core_models/benaa_core_models.dart';

import 'activity.dart';
import 'clock.dart';
import 'result_sink.dart';

/// Generates random (version 4) UUIDs for `eventId`.
class UuidV4 {
  /// Uses [random], or a cryptographically secure generator.
  UuidV4([Random? random]) : _random = random ?? Random.secure();

  final Random _random;

  /// A new UUID in canonical lower-case form.
  String next() {
    final b = List<int>.generate(16, (_) => _random.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40; // version 4
    b[8] = (b[8] & 0x3f) | 0x80; // RFC 4122 variant
    final hex = [for (final x in b) x.toRadixString(16).padLeft(2, '0')];
    return '${hex.sublist(0, 4).join()}-${hex.sublist(4, 6).join()}-'
        '${hex.sublist(6, 8).join()}-${hex.sublist(8, 10).join()}-'
        '${hex.sublist(10).join()}';
  }
}

/// Result emitter (docs/12-architecture.md 8.3): builds [ResultEvent]s with
/// a UUID v4 `eventId`, the common fields of FR-RA-01, device time and
/// time zone offset, and writes them to the [ResultSink].
///
/// Events hold pseudonymous IDs only; nothing is logged.
class ResultEmitter {
  /// Creates an emitter for one activity run.
  ResultEmitter({
    required this.sink,
    required this.session,
    required this.activity,
    this.clock = const SystemEngineClock(),
    UuidV4? uuid,
  }) : _uuid = uuid ?? UuidV4();

  /// Destination of every event.
  final ResultSink sink;

  /// Session info.
  final PlaySession session;

  /// Activity being played.
  final ResolvedActivity activity;

  /// Time source of `deviceTimestamp`.
  final EngineClock clock;

  final UuidV4 _uuid;

  /// Builds an event of [type] with [payload] (not written).
  ResultEvent build(ResultEventType type, Map<String, Object?> payload) {
    final now = clock.now();
    return ResultEvent(
      eventId: _uuid.next(),
      eventType: type,
      childRef: session.childRef,
      sessionId: session.sessionId,
      assignmentId: session.assignmentId,
      planVersionId: session.planVersionId,
      activityId: activity.activityId,
      activityVersion: activity.activityVersion,
      engineId: activity.engineId,
      skillIds: activity.skills,
      context: session.context,
      isFreePractice: session.isFreePractice,
      deviceTime: now,
      deviceTzOffsetMin: now.timeZoneOffset.inMinutes,
      appVersion: session.appVersion,
      payload: payload,
    );
  }

  /// Builds and writes an event; completes when the sink stored it.
  Future<ResultEvent> emit(
    ResultEventType type, [
    Map<String, Object?> payload = const {},
  ]) async {
    final event = build(type, payload);
    await sink.write(event);
    return event;
  }
}
