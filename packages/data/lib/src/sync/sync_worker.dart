import 'dart:async';
import 'dart:math';

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:clock/clock.dart';

import '../cache/offline_cache.dart';
import '../outbox/outbox.dart';
import '../remote/remote_api.dart';
import '../store/local_store.dart';
import 'backoff.dart';

/// Why a sync run started.
enum SyncTrigger {
  /// App start.
  appStart,

  /// App came to the foreground.
  foreground,

  /// Connection came back.
  reconnect,

  /// An activity ended (its events were just queued).
  activityEnded,

  /// Periodic timer while in the foreground.
  periodic,

  /// Retry after a failure (backoff timer).
  retry,

  /// "Sync now" (P01 / A06, FR-SY-04).
  manual,
}

/// Result of a run.
enum SyncOutcome {
  /// Everything sent and pulled.
  success,

  /// Sent and pulled, but something is left (e.g. an asset failed its
  /// checksum, or the server did not accept this device yet). Retried with
  /// backoff.
  partial,

  /// Known to be offline: nothing tried; the next reconnect triggers a run.
  offline,

  /// No signed-in adult: nothing tried.
  signedOut,

  /// A remote call failed; retried with backoff.
  failed,
}

/// Summary of one run (counts only, no child data).
final class SyncReport {
  /// Creates the report.
  const SyncReport({
    required this.trigger,
    required this.outcome,
    this.sent = 0,
    this.rejected = 0,
    this.commandsSent = 0,
    this.assetsDownloaded = 0,
    this.assetsFailed = 0,
    this.removedChildren = 0,
    this.errorKind,
    this.nextRetryIn,
  });

  /// Why the run started.
  final SyncTrigger trigger;

  /// How it ended.
  final SyncOutcome outcome;

  /// Events confirmed stored (accepted or duplicate).
  final int sent;

  /// Events the server refused in this run.
  final int rejected;

  /// Setting changes sent.
  final int commandsSent;

  /// Media files downloaded.
  final int assetsDownloaded;

  /// Media files that failed their checksum.
  final int assetsFailed;

  /// Children no longer visible to the adult (cache purged).
  final int removedChildren;

  /// Kind of the remote failure, for [SyncOutcome.failed].
  final RemoteErrorKind? errorKind;

  /// When the next automatic retry runs, if one is scheduled.
  final Duration? nextRetryIn;
}

/// Sync state for the "last synced" indicator (FR-SY-04, NFR-OFF-08). Child
/// mode shows none of it (FR-CM-18).
final class SyncStatus {
  /// Creates the status.
  const SyncStatus({
    required this.lastSyncedAt,
    required this.pending,
    required this.rejected,
    required this.pendingCommands,
    required this.running,
    required this.consecutiveFailures,
    this.lastErrorKind,
  });

  /// Last successful exchange with the server, or null.
  final DateTime? lastSyncedAt;

  /// Results waiting to be sent.
  final int pending;

  /// Results the server refused.
  final int rejected;

  /// Setting changes waiting.
  final int pendingCommands;

  /// A run is in progress.
  final bool running;

  /// Failed runs in a row.
  final int consecutiveFailures;

  /// Kind of the last failure, if the last run failed.
  final RemoteErrorKind? lastErrorKind;
}

/// Structured log hook: event name and counts/codes only. Never child
/// data (docs/12 6.6, NFR-PRIV-04).
typedef SyncLogger = void Function(String event, Map<String, Object> fields);

/// Sends the outbox and pulls server changes (FR-SY-02, FR-SY-05,
/// NFR-OFF-03).
///
/// Runs on app start, foreground, reconnect, activity end, a periodic
/// timer while in the foreground and "sync now"; one run at a time (a
/// trigger during a run queues one more run). Failed runs are retried with
/// exponential backoff ([BackoffPolicy]). The order of a run is: register
/// device → send events → send setting changes → pull snapshot → fetch
/// missing activity versions, bundles, media → clean up.
final class SyncWorker {
  /// Creates the worker. [currentUserId] returns the signed-in adult (the
  /// session owner), or null when signed out.
  SyncWorker({
    required this._store,
    required this._outbox,
    required this._cache,
    required this._remote,
    required this._device,
    required this._context,
    required this._currentUserId,
    this._backoff = const BackoffPolicy(),
    this._periodicInterval = const Duration(minutes: 15),
    int batchSize = 200,
    this._syncedRetention = const Duration(days: 7),
    Clock? clock,
    Random? random,
    SyncLogger? log,
  }) : assert(batchSize > 0 && batchSize <= 500, 'ingest_events takes ≤ 500'),
       _batchSize = batchSize,
       _clockOverride = clock,
       _random = random ?? Random(),
       _log = log ?? _noLog;

  static void _noLog(String event, Map<String, Object> fields) {}

  final LocalStore _store;
  final Outbox _outbox;
  final OfflineCache _cache;
  final RemoteApi _remote;
  final DeviceRegistration _device;
  final PlayContext _context;
  final String? Function() _currentUserId;
  final BackoffPolicy _backoff;
  final Duration _periodicInterval;
  final int _batchSize;
  final Duration _syncedRetention;
  final Clock? _clockOverride;
  final Random _random;
  final SyncLogger _log;

  Clock get _clock => _clockOverride ?? clock;

  static const _meta = 'sync_meta';
  static const _retryable = {IngestRejectReason.unknownDevice};

  final StreamController<SyncStatus> _statusController =
      StreamController<SyncStatus>.broadcast();
  final List<StreamSubscription<bool>> _subscriptions = [];
  Future<SyncReport>? _running;
  Future<SyncReport>? _queued;
  Timer? _retryTimer;
  Timer? _periodicTimer;
  bool? _online;
  bool _deviceRegistered = false;
  int _failures = 0;
  RemoteErrorKind? _lastErrorKind;
  bool _disposed = false;

  /// Status updates (after every run and every queued event).
  Stream<SyncStatus> get statusStream => _statusController.stream;

  /// Last known connectivity (null = unknown, treated as online).
  bool? get isOnline => _online;

  /// Whether an automatic retry is scheduled.
  bool get retryScheduled => _retryTimer?.isActive ?? false;

  /// Listens to connectivity (true = online) and app foreground state
  /// (true = foreground). The app maps its platform plugins to these
  /// streams.
  void attach({Stream<bool>? connectivity, Stream<bool>? foreground}) {
    if (connectivity != null) {
      _subscriptions.add(
        connectivity.listen((online) {
          final was = _online;
          _online = online;
          if (online && was != true) {
            unawaited(syncNow(SyncTrigger.reconnect));
          }
        }),
      );
    }
    if (foreground != null) {
      _subscriptions.add(
        foreground.listen((inForeground) {
          if (inForeground) {
            _startPeriodic();
            unawaited(syncNow(SyncTrigger.foreground));
          } else {
            _periodicTimer?.cancel();
          }
        }),
      );
    }
  }

  /// Call at app start (after sign-in restore): first run and periodic
  /// timer.
  Future<SyncReport> start() {
    _startPeriodic();
    return syncNow(SyncTrigger.appStart);
  }

  void _startPeriodic() {
    _periodicTimer?.cancel();
    _periodicTimer = Timer.periodic(
      _periodicInterval,
      (_) => unawaited(syncNow(SyncTrigger.periodic)),
    );
  }

  /// Queues a result event (the data side of the engine's result sink)
  /// and, at the end of an activity, starts a run. Returns false for an
  /// `eventId` that is already queued.
  Future<bool> record(ResultEvent event) async {
    final added = await _outbox.add(
      event,
      recordedByUserId: _currentUserId(),
      enqueuedOffline: _online == false,
    );
    await _emitStatus();
    if (event.eventType == ResultEventType.activityEnded) {
      unawaited(syncNow(SyncTrigger.activityEnded));
    }
    return added;
  }

  /// Runs a sync now, or after the current run.
  Future<SyncReport> syncNow([SyncTrigger trigger = SyncTrigger.manual]) {
    if (_disposed) {
      return Future.value(
        SyncReport(trigger: trigger, outcome: SyncOutcome.signedOut),
      );
    }
    final running = _running;
    if (running == null) return _start(trigger);
    return _queued ??= running.then((_) {
      _queued = null;
      return _start(trigger);
    });
  }

  Future<SyncReport> _start(SyncTrigger trigger) {
    final run = _run(trigger).whenComplete(() => _running = null);
    _running = run;
    return run;
  }

  /// Completes when no run is running or queued (e.g. after a trigger).
  Future<void> whenIdle() async {
    while (true) {
      final next = _queued ?? _running;
      if (next == null) return;
      await next;
    }
  }

  /// The current status.
  Future<SyncStatus> status() async {
    final counts = await _outbox.counts();
    final at = (await _store.get(_meta, 'last'))?['synced_at'] as String?;
    return SyncStatus(
      lastSyncedAt: at == null ? null : DateTime.parse(at),
      pending: counts.pending,
      rejected: counts.rejected,
      pendingCommands: counts.pendingCommands,
      running: _running != null,
      consecutiveFailures: _failures,
      lastErrorKind: _lastErrorKind,
    );
  }

  Future<void> _emitStatus() async {
    if (_disposed || !_statusController.hasListener) return;
    _statusController.add(await status());
  }

  Future<T> _authRetry<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on RemoteException catch (e) {
      if (e.kind != RemoteErrorKind.auth) rethrow;
      await _remote.refreshSession();
      return call();
    }
  }

  Future<SyncReport> _run(SyncTrigger trigger) async {
    _retryTimer?.cancel();
    final userId = _currentUserId();
    if (userId == null) {
      return SyncReport(trigger: trigger, outcome: SyncOutcome.signedOut);
    }
    if (_online == false) {
      await _emitStatus();
      return SyncReport(trigger: trigger, outcome: SyncOutcome.offline);
    }
    await _emitStatus();
    var sent = 0, rejected = 0, commands = 0;
    try {
      await _registerDevice(userId);
      final push = await _pushEvents(userId);
      sent = push.sent;
      rejected = push.rejected;
      commands = await _pushCommands();
      // Events and commands reached the server: "last synced" (FR-SY-04).
      await _store.write([
        StoreOp.put(_meta, 'last', {
          'synced_at': _clock.now().toUtc().toIso8601String(),
        }),
      ]);
      final pull = await _pull();
      await _outbox.purgeSynced(_syncedRetention);
      final partial = push.deviceRefused || pull.assetsFailed > 0;
      Duration? retryIn;
      if (partial) {
        retryIn = _scheduleRetry();
      } else {
        _failures = 0;
      }
      _lastErrorKind = null;
      final report = SyncReport(
        trigger: trigger,
        outcome: partial ? SyncOutcome.partial : SyncOutcome.success,
        sent: sent,
        rejected: rejected,
        commandsSent: commands,
        assetsDownloaded: pull.assetsDownloaded,
        assetsFailed: pull.assetsFailed,
        removedChildren: pull.removedChildren,
        nextRetryIn: retryIn,
      );
      _log('sync.done', {
        'trigger': trigger.name,
        'outcome': report.outcome.name,
        'sent': sent,
        'rejected': rejected,
        'commands': commands,
        'assets': pull.assetsDownloaded,
        'assetsFailed': pull.assetsFailed,
      });
      return report;
    } on Object catch (e) {
      final kind = e is RemoteException ? e.kind : RemoteErrorKind.client;
      _lastErrorKind = kind;
      final retryIn = _scheduleRetry();
      // Error type only: messages may echo server data.
      _log('sync.failed', {
        'trigger': trigger.name,
        'kind': kind.name,
        'error': e.runtimeType.toString(),
        'failures': _failures,
        'retryInMs': retryIn.inMilliseconds,
      });
      return SyncReport(
        trigger: trigger,
        outcome: SyncOutcome.failed,
        sent: sent,
        rejected: rejected,
        commandsSent: commands,
        errorKind: kind,
        nextRetryIn: retryIn,
      );
    } finally {
      // _running is cleared after this future completes; report idle.
      scheduleMicrotask(() => unawaited(_emitStatus()));
    }
  }

  Duration _scheduleRetry() {
    _failures++;
    final delay = _backoff.delay(_failures, _random);
    _retryTimer?.cancel();
    if (!_disposed) {
      _retryTimer = Timer(delay, () => unawaited(syncNow(SyncTrigger.retry)));
    }
    return delay;
  }

  Future<void> _registerDevice(String userId, {bool force = false}) async {
    if (_deviceRegistered && !force) return;
    await _authRetry(
      () => _remote.registerDevice(_device, registeredBy: userId),
    );
    _deviceRegistered = true;
  }

  Future<({int sent, int rejected, bool deviceRefused})> _pushEvents(
    String userId,
  ) async {
    var sent = 0, rejected = 0;
    var reRegistered = false, deviceRefused = false;
    final tried = <String>{};
    while (true) {
      final pending = await _outbox.pending();
      final batch = pending
          .where((e) => !tried.contains(e.eventId))
          .take(_batchSize)
          .toList();
      if (batch.isEmpty) break;
      final ids = [for (final e in batch) e.eventId];
      tried.addAll(ids);
      final IngestResponse response;
      try {
        response = await _authRetry(
          () => _remote.ingestEvents(
            deviceId: _device.deviceId,
            events: [for (final e in batch) e.toWire()],
            pendingAfter: pending.length - batch.length,
          ),
        );
      } on Object {
        // No reply: the server may or may not have stored the batch. The
        // events stay pending; a resend is safe (idempotent by eventId).
        await _outbox.recordFailedAttempt(ids);
        rethrow;
      }
      await _outbox.applyIngest(response, retryableReasons: _retryable);
      final unknownDevice = <String>[];
      for (final r in response.results) {
        switch (r.status) {
          case IngestStatus.accepted || IngestStatus.duplicate:
            sent++;
          case IngestStatus.rejected
              when r.reason == IngestRejectReason.unknownDevice:
            unknownDevice.add(r.eventId);
          case IngestStatus.rejected:
            rejected++;
        }
      }
      if (unknownDevice.isNotEmpty) {
        if (!reRegistered) {
          reRegistered = true;
          await _registerDevice(userId, force: true);
          tried.removeAll(unknownDevice); // send once more in this run
        } else {
          deviceRefused = true; // revoked device: keep events, tell staff
        }
      }
    }
    return (sent: sent, rejected: rejected, deviceRefused: deviceRefused);
  }

  Future<int> _pushCommands() async {
    var sent = 0;
    for (final c in await _outbox.commands()) {
      try {
        await _authRetry(
          () => _remote.updateComfortField(
            childId: c.childId,
            column: c.field.column,
            value: c.value,
          ),
        );
      } on RemoteException catch (e) {
        if (e.kind == RemoteErrorKind.client) {
          // The server will never take it (e.g. not allowed): drop it; the
          // pull below restores the server value (NFR-OFF-06 a).
          await _outbox.completeCommand(c.id);
          continue;
        }
        await _outbox.recordCommandAttempt(c.id);
        rethrow;
      }
      // Applied or refused (row not visible / locked): either way the
      // server decided; the pull below shows its value.
      await _outbox.completeCommand(c.id);
      sent++;
    }
    return sent;
  }

  Future<({int assetsDownloaded, int assetsFailed, int removedChildren})>
  _pull() async {
    final snapshot = await _authRetry(_remote.fetchSnapshot);
    final removed = await _cache.applySnapshot(snapshot);

    final missingActivities = await _cache.missingActivityVersions(_context);
    if (missingActivities.isNotEmpty) {
      await _cache.putActivityVersions(
        await _authRetry(
          () => _remote.fetchActivityVersions(missingActivities),
        ),
      );
    }
    final missingBundles = await _cache.missingBundles(_context);
    if (missingBundles.isNotEmpty) {
      await _cache.putBundles(
        await _authRetry(() => _remote.fetchContentBundles(missingBundles)),
      );
    }
    final missingRefs = await _cache.missingAssetRefs(_context);
    if (missingRefs.isNotEmpty) {
      await _cache.putAssetRefs(
        await _authRetry(() => _remote.fetchMediaAssets(missingRefs)),
      );
    }
    var downloaded = 0, failed = 0;
    for (final asset in await _cache.assetsToDownload(_context)) {
      final bytes = await _authRetry(() => _remote.downloadMedia(asset));
      if (await _cache.putAssetBytes(asset, bytes)) {
        downloaded++;
      } else {
        failed++;
      }
    }
    await _cache.collectGarbage(_context);
    return (
      assetsDownloaded: downloaded,
      assetsFailed: failed,
      removedChildren: removed.length,
    );
  }

  /// Stops timers and listeners. Queued data stays in the store.
  Future<void> dispose() async {
    _disposed = true;
    _retryTimer?.cancel();
    _periodicTimer?.cancel();
    for (final s in _subscriptions) {
      await s.cancel();
    }
    await _running;
    await _statusController.close();
  }
}
