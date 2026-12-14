import 'dart:math';

import 'package:benaa_core_models/benaa_core_models.dart';

import '../activity.dart';
import '../clock.dart';
import '../emitter.dart';
import '../result_sink.dart';

/// Clock that only moves when told to (tests).
class FakeEngineClock implements EngineClock {
  /// Starts at [start] (default: a fixed fictional date, UTC).
  FakeEngineClock([DateTime? start])
    : _now = start ?? DateTime.utc(2026, 1, 5, 9);

  DateTime _now;

  @override
  DateTime now() => _now;

  /// Moves the clock forward by [by].
  void advance(Duration by) => _now = _now.add(by);
}

/// Sink that keeps every event in memory, in order (tests and the G3
/// integration test, docs/12-architecture.md 8.5).
class RecordingResultSink implements ResultSink {
  /// Creates an empty sink.
  RecordingResultSink();

  final List<ResultEvent> _events = [];

  /// Events written so far.
  List<ResultEvent> get events => List.unmodifiable(_events);

  /// Event types written so far.
  List<ResultEventType> get types => [for (final e in _events) e.eventType];

  /// Events of [type].
  List<ResultEvent> ofType(ResultEventType type) => [
    for (final e in _events)
      if (e.eventType == type) e,
  ];

  @override
  Future<void> write(ResultEvent event) async => _events.add(event);

  /// Forgets every event.
  void clear() => _events.clear();
}

/// Deterministic UUIDs for tests (seeded generator).
UuidV4 seededUuid([int seed = 52]) => UuidV4(Random(seed));

/// Fictional session (no real child data, CLAUDE.md section 2): fixed
/// pseudonymous UUIDs, home context, app version 0.1.0.
PlaySession fictionalPlaySession({
  PlayContext context = PlayContext.home,
  bool isFreePractice = false,
}) => PlaySession(
  childRef: '00000000-0000-4000-8000-00000000c001',
  sessionId: '00000000-0000-4000-8000-00000000a001',
  assignmentId: isFreePractice ? null : '00000000-0000-4000-8000-00000000b001',
  planVersionId: '00000000-0000-4000-8000-00000000d001',
  context: context,
  isFreePractice: isFreePractice,
  appVersion: '0.1.0',
);
