import 'dart:async';

import '../outbox/outbox.dart';
import 'remote_result_api.dart';
import 'supabase_remote_result_api.dart' show SessionBoundRemote;
import 'sync_worker.dart';

/// What the sync is doing, in words a family or a specialist can be shown
/// (BK-051). Never shown in child mode (FR-CM-18).
enum SyncPhase {
  /// No backend configured in this build: results stay on the device.
  localOnly,

  /// Nothing to do, or waiting for the next trigger.
  idle,

  /// An upload is running.
  syncing,

  /// The last try found no network; it tries again by itself.
  waitingForNetwork,

  /// The session expired or nobody is signed in: results wait for sign-in.
  waitingForSignIn,

  /// The server did not take the last try; it tries again later.
  retrying,
}

/// Sync health of this device (FR-SY-04, NFR-OFF-08, NFR-REL-06). Counts
/// and times only, no child data.
final class SyncStatus {
  const SyncStatus({
    this.phase = SyncPhase.idle,
    this.pending = 0,
    this.rejected = 0,
    this.lastSentAt,
    this.lastError,
  });

  final SyncPhase phase;

  /// Results saved on the device and not yet stored by the server.
  final int pending;

  /// Results the server refused (kept on the device, not retried).
  final int rejected;

  /// When the server last confirmed results (UTC), if known.
  final DateTime? lastSentAt;

  /// Category of the last failed try, if the last try failed.
  final UploadErrorCategory? lastError;

  /// True when every saved result reached the server.
  bool get allSent => pending == 0;

  SyncStatus copyWith({
    SyncPhase? phase,
    int? pending,
    int? rejected,
    DateTime? lastSentAt,
    UploadErrorCategory? lastError,
    bool clearError = false,
  }) => SyncStatus(
    phase: phase ?? this.phase,
    pending: pending ?? this.pending,
    rejected: rejected ?? this.rejected,
    lastSentAt: lastSentAt ?? this.lastSentAt,
    lastError: clearError ? null : (lastError ?? this.lastError),
  );

  @override
  bool operator ==(Object other) =>
      other is SyncStatus &&
      other.phase == phase &&
      other.pending == pending &&
      other.rejected == rejected &&
      other.lastSentAt == lastSentAt &&
      other.lastError == lastError;

  @override
  int get hashCode =>
      Object.hash(phase, pending, rejected, lastSentAt, lastError);

  @override
  String toString() =>
      'SyncStatus(${phase.name}, pending: $pending, rejected: $rejected, '
      'lastSentAt: $lastSentAt, lastError: ${lastError?.name})';
}

/// Creates a one-shot timer (tests pass a fake).
typedef SyncTimerFactory = Timer Function(
  Duration delay,
  void Function() callback,
);

/// Runs the [SyncWorker] at the right moments and publishes a
/// [SyncStatus] stream (BK-050 triggers, BK-051 status).
///
/// Triggers (docs/12 §9.2; NFR-OFF-03): [start] (app start), [onAppForeground]
/// (resume), a new event in the outbox (after [newEventDelay]), the backoff
/// due time ([Outbox.nextDueAt]), a probe every [offlineProbe] while the
/// network seems gone (stands in for a connectivity listener: no plugin is
/// added), a periodic check every [periodic] while results are pending,
/// [onConnectivityRestored] if the app ever learns it, and [syncNow]
/// (manual "sync now", FR-SY-04). Timers stop in the background
/// ([onAppBackground]); nothing runs while the app is closed.
///
/// An expired session ([UploadErrorCategory.auth]) stops every automatic
/// try until [onSignedIn] (or a successful [syncNow]).
///
/// Without a remote (no backend configured) the service only keeps the
/// status: phase [SyncPhase.localOnly].
///
/// Nothing is logged.
class SyncService {
  SyncService({
    required this.outbox,
    RemoteResultApi? remote,
    SyncWorker? worker,
    this.newEventDelay = const Duration(seconds: 3),
    this.offlineProbe = const Duration(minutes: 1),
    this.periodic = const Duration(minutes: 5),
    DateTime Function()? now,
    SyncTimerFactory? timer,
  }) : _remote = remote,
       _worker =
           worker ??
           (remote == null ? null : SyncWorker(outbox: outbox, remote: remote)),
       _now = now ?? DateTime.now,
       _timer = timer ?? Timer.new {
    _status = SyncStatus(
      phase: _worker == null ? SyncPhase.localOnly : SyncPhase.idle,
    );
  }

  final Outbox outbox;
  final RemoteResultApi? _remote;
  final SyncWorker? _worker;
  final DateTime Function() _now;
  final SyncTimerFactory _timer;

  /// Wait after a new event before sending (several events of one trial
  /// go together).
  final Duration newEventDelay;

  /// Retry interval while the network seems gone.
  final Duration offlineProbe;

  /// Longest wait between tries while results are pending.
  final Duration periodic;

  final _controller = StreamController<SyncStatus>.broadcast();
  late SyncStatus _status;
  StreamSubscription<void>? _changes;
  StreamSubscription<void>? _inserts;
  Timer? _nextRun;
  Timer? _newEvent;
  bool _started = false;
  bool _foreground = true;
  bool _disposed = false;
  bool _purging = false;
  bool _refreshQueued = false;

  /// True when a backend is configured (uploads can happen).
  bool get canSync => _worker != null;

  /// The latest status.
  SyncStatus get current => _status;

  /// The status now and after every change.
  Stream<SyncStatus> get status async* {
    yield _status;
    yield* _controller.stream;
  }

  /// App start: watches the outbox, publishes the status and sends what is
  /// queued. Safe to call more than once.
  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;
    _changes = outbox.changes().listen((_) => _queueRefresh());
    _inserts = outbox.changes(inserts: true).listen((_) => _onNewEvent());
    await refresh();
    await _runAuto();
  }

  /// App came to the foreground.
  Future<void> onAppForeground() async {
    _foreground = true;
    await _runAuto();
  }

  /// App went to the background: no timers run there.
  void onAppBackground() {
    _foreground = false;
    _cancelTimers();
  }

  /// Network is back (if the app can tell).
  Future<void> onConnectivityRestored() async {
    await outbox.makeDueNow(UploadErrorCategory.offline.name);
    await outbox.makeDueNow(UploadErrorCategory.timeout.name);
    await _runAuto();
  }

  /// Someone signed in (or the session was renewed): send what waited.
  Future<void> onSignedIn() async {
    final remote = _remote;
    if (remote is SessionBoundRemote) {
      (remote as SessionBoundRemote).sessionChanged();
    }
    if (_status.phase == SyncPhase.waitingForSignIn) {
      _publish(_status.copyWith(phase: SyncPhase.idle, clearError: true));
    }
    await outbox.makeDueNow(UploadErrorCategory.auth.name);
    await _runAuto();
  }

  /// Manual "sync now" (FR-SY-04; also before sign-out, FR-ID-10). Tries
  /// even while waiting for sign-in or in backoff. Returns null without a
  /// backend.
  Future<SyncReport?> syncNow() async {
    if (_worker == null || _disposed || _purging) return null;
    for (final c in UploadErrorCategory.values) {
      await outbox.makeDueNow(c.name);
    }
    await outbox.makeDueNow('retryable');
    return _run();
  }

  /// Sign-out purge (FR-ID-10, NFR-OFF-10; called by BK-044): stops
  /// sending, waits for a running upload, deletes the outbox rows (all, or
  /// all but pending with [keepPending]) and forgets the session's device
  /// check. Warn the user first when [current] has pending results.
  /// Returns the number of deleted rows.
  Future<int> purgeAll({bool keepPending = false}) async {
    _purging = true;
    _cancelTimers();
    try {
      final worker = _worker;
      if (worker != null && worker.isRunning) {
        await worker.runOnce(); // joins the running run
      }
      final n = await outbox.purgeAll(keepPending: keepPending);
      final remote = _remote;
      if (remote is SessionBoundRemote) {
        (remote as SessionBoundRemote).sessionChanged();
      }
      _publish(
        SyncStatus(
          phase: _worker == null ? SyncPhase.localOnly : SyncPhase.idle,
        ),
      );
      await refresh();
      return n;
    } finally {
      _purging = false;
    }
  }

  /// Reads the counts again and publishes them.
  Future<void> refresh() async {
    if (_disposed) return;
    final pending = await outbox.count();
    final rejected = await outbox.count(status: OutboxStatus.rejected);
    final lastSent = await outbox.lastSentAt();
    if (_disposed) return;
    _publish(
      SyncStatus(
        phase: _status.phase,
        pending: pending,
        rejected: rejected,
        lastSentAt: lastSent ?? _status.lastSentAt,
        lastError: _status.lastError,
      ),
    );
  }

  /// Stops timers and closes the stream.
  Future<void> dispose() async {
    _disposed = true;
    _cancelTimers();
    await _changes?.cancel();
    await _inserts?.cancel();
    await _controller.close();
  }

  // ---------------------------------------------------------------------

  bool get _blocked =>
      _worker == null ||
      _disposed ||
      _purging ||
      !_foreground ||
      _status.phase == SyncPhase.waitingForSignIn;

  Future<void> _runAuto() async {
    if (_blocked) return;
    await _run();
  }

  Future<SyncReport?> _run() async {
    final worker = _worker;
    if (worker == null) return null;
    _nextRun?.cancel();
    _publish(_status.copyWith(phase: SyncPhase.syncing));
    final SyncReport report;
    try {
      report = await worker.runOnce();
    } on Object {
      // The outbox itself failed (e.g. database closed): stay calm, retry.
      _publish(
        _status.copyWith(
          phase: SyncPhase.retrying,
          lastError: UploadErrorCategory.unknown,
        ),
      );
      _schedule(periodic);
      return null;
    }
    if (_disposed) return report;
    final phase = switch (report.error) {
      UploadErrorCategory.auth => SyncPhase.waitingForSignIn,
      UploadErrorCategory.offline ||
      UploadErrorCategory.timeout => SyncPhase.waitingForNetwork,
      UploadErrorCategory.server ||
      UploadErrorCategory.unknown => SyncPhase.retrying,
      null => report.failed > 0 ? SyncPhase.retrying : SyncPhase.idle,
    };
    _publish(
      _status.copyWith(
        phase: phase,
        lastSentAt: report.sent > 0 ? _now().toUtc() : null,
        lastError: report.error,
        clearError: report.error == null,
      ),
    );
    await refresh();
    await _scheduleNext(report);
    return report;
  }

  Future<void> _scheduleNext(SyncReport report) async {
    if (_blocked || report.remaining == 0) return;
    if (_status.phase == SyncPhase.waitingForNetwork) {
      _nextRun?.cancel();
      _nextRun = _timer(offlineProbe, () {
        unawaited(onConnectivityRestored());
      });
      return;
    }
    final due = await outbox.nextDueAt();
    if (due == null) return;
    var wait = due.difference(_now().toUtc());
    if (wait < Duration.zero) wait = Duration.zero;
    if (wait > periodic) wait = periodic;
    _schedule(wait);
  }

  void _schedule(Duration wait) {
    if (_blocked) return;
    _nextRun?.cancel();
    _nextRun = _timer(wait, () {
      unawaited(_runAuto());
    });
  }

  void _onNewEvent() {
    if (_blocked) return;
    _newEvent?.cancel();
    _newEvent = _timer(newEventDelay, () {
      unawaited(_runAuto());
    });
  }

  void _queueRefresh() {
    if (_refreshQueued || _disposed) return;
    _refreshQueued = true;
    scheduleMicrotask(() async {
      _refreshQueued = false;
      try {
        await refresh();
      } on Object {
        // Database not available: keep the last status.
      }
    });
  }

  void _cancelTimers() {
    _nextRun?.cancel();
    _newEvent?.cancel();
    _nextRun = null;
    _newEvent = null;
  }

  void _publish(SyncStatus s) {
    if (_disposed || s == _status) return;
    _status = s;
    _controller.add(s);
  }
}
