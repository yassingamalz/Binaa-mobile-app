/// Result events (docs/04-game-engine-catalog.md §2.5) leave the runner
/// only through a [ResultSink] (docs/12-architecture.md §8.2): the engine
/// never stores results itself. No Flutter imports.
library;

import 'dart:math';

import 'package:benaa_core_models/benaa_core_models.dart';

/// Receives the result events of a play session (the app's outbox later,
/// BK-050; a fake in tests and previews).
abstract interface class ResultSink {
  void add(ResultEvent event);
}

/// Keeps events in memory (tests, demo until the outbox exists).
class MemoryResultSink implements ResultSink {
  final List<ResultEvent> events = [];

  @override
  void add(ResultEvent event) => events.add(event);
}

/// Who plays, where and with which app: the fields every event carries.
/// Only the pseudonymous `childRef` identifies the child (CLAUDE.md §10).
class PlaySessionInfo {
  const PlaySessionInfo({
    required this.childRef,
    required this.appVersion,
    this.assignmentId,
    this.context = PlayContext.home,
  });

  /// Pseudonymous child ID (UUID), never a name.
  final String childRef;

  /// Semantic app version, e.g. `0.1.0`.
  final String appVersion;

  /// Assignment played; null = free practice.
  final String? assignmentId;
  final PlayContext context;
}

/// Source of time and IDs; replaced in tests.
abstract interface class PlayClock {
  DateTime now();
}

class SystemPlayClock implements PlayClock {
  const SystemPlayClock();

  @override
  DateTime now() => DateTime.now();
}

/// Random UUID v4 from a secure source (event and session IDs, §2.5).
String randomUuid([Random? random]) {
  final r = random ?? Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final hex = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
