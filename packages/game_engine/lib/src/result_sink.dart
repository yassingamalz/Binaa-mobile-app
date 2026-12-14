import 'package:benaa_core_models/benaa_core_models.dart';

/// The only way results leave the engine framework
/// (docs/12-architecture.md 5.2, 8.3).
///
/// `packages/data` implements it as the encrypted outbox; the runner awaits
/// [write] before the UI continues, so no event is lost when the app is
/// closed. No network call happens in the play loop.
abstract interface class ResultSink {
  /// Stores [event] durably (idempotent by `eventId`).
  Future<void> write(ResultEvent event);
}

/// Sink for previews (dashboard W05): records no child data.
class DiscardingResultSink implements ResultSink {
  /// Creates the sink.
  const DiscardingResultSink();

  @override
  Future<void> write(ResultEvent event) async {}
}
