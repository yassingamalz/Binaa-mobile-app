import 'dart:typed_data';

import 'package:benaa_core_models/benaa_core_models.dart';

import '../cache/cache_models.dart';

/// Kind of a failed remote call; decides what the sync worker does next.
enum RemoteErrorKind {
  /// No connection, timeout, DNS: retry with backoff.
  network,

  /// 5xx or an unknown server error: retry with backoff.
  server,

  /// 401 / expired session: refresh the session, then retry once.
  auth,

  /// 4xx: the request itself is wrong (bug or outdated app). Retried with
  /// backoff, never in a tight loop.
  client,
}

/// A failed remote call. [message] must not contain child data.
final class RemoteException implements Exception {
  /// Creates the exception.
  const RemoteException(this.kind, this.message, {this.code});

  /// What kind of failure.
  final RemoteErrorKind kind;

  /// Short technical description (no payload, no names).
  final String message;

  /// Server error code if known (e.g. Postgres `42501`, HTTP `503`).
  final String? code;

  @override
  String toString() => 'RemoteException(${kind.name}, $code, $message)';
}

/// Per-event status returned by `ingest_events` (migration
/// 20261206090800_rpc.sql).
enum IngestStatus {
  /// Stored now.
  accepted,

  /// Already stored before (resend): also counts as stored.
  duplicate,

  /// Not stored; see [IngestItemResult.reason].
  rejected;

  /// Parses the wire value.
  static IngestStatus fromWire(String value) => switch (value) {
    'accepted' => accepted,
    'duplicate' => duplicate,
    'rejected' => rejected,
    _ => throw FormatException('unknown ingest status "$value"'),
  };
}

/// Rejection reason codes of `ingest_events` (migration, not docs/11).
abstract final class IngestRejectReason {
  /// Event fields missing or malformed.
  static const invalidPayload = 'invalid_payload';

  /// Device not registered, revoked, or of another center. Retryable after
  /// registering the device.
  static const unknownDevice = 'unknown_device';

  /// Caller not linked to / assigned to the child.
  static const notLinked = 'not_linked';

  /// Child deactivated.
  static const childInactive = 'child_inactive';

  /// Guardian sent a center event or specialist a home event.
  static const contextMismatch = 'context_mismatch';

  /// No active consent.
  static const noConsent = 'no_consent';

  /// Recorder was never on the case (D40).
  static const invalidRecorder = 'invalid_recorder';

  /// Activity version unknown or not playable.
  static const unknownActivity = 'unknown_activity';

  /// Assignment missing or of another child.
  static const unknownAssignment = 'unknown_assignment';

  /// Session exists with other child/activity/version/context.
  static const sessionMismatch = 'session_mismatch';
}

/// Result for one event of a batch.
final class IngestItemResult {
  /// Creates the result.
  const IngestItemResult(this.eventId, this.status, {this.reason});

  /// Parses `{eventId, status, reason?}`.
  factory IngestItemResult.fromJson(Map<String, Object?> json) =>
      IngestItemResult(
        json['eventId']! as String,
        IngestStatus.fromWire(json['status']! as String),
        reason: json['reason'] as String?,
      );

  /// The event.
  final String eventId;

  /// Outcome.
  final IngestStatus status;

  /// Reason code for [IngestStatus.rejected].
  final String? reason;
}

/// Reply of `ingest_events`.
final class IngestResponse {
  /// Creates the reply.
  const IngestResponse(this.results);

  /// Parses `{accepted, duplicate, rejected, results: [...]}`.
  factory IngestResponse.fromJson(Map<String, Object?> json) {
    final results = json['results'];
    if (results is! List) {
      throw const FormatException('ingest_events reply without results');
    }
    return IngestResponse([
      for (final r in results)
        IngestItemResult.fromJson((r as Map).cast<String, Object?>()),
    ]);
  }

  /// One entry per event of the batch.
  final List<IngestItemResult> results;
}

/// Kind of device (`devices.kind`).
enum DeviceKind {
  /// A family device (guardian session).
  home('home'),

  /// A shared center tablet (specialist sessions, D11).
  centerTablet('center_tablet');

  const DeviceKind(this.wire);

  /// Database value.
  final String wire;
}

/// Registration data of this install (`devices` row). [deviceId] is a
/// random install UUID, never a hardware or advertising ID (NFR-PRIV-05).
final class DeviceRegistration {
  /// Creates the registration.
  const DeviceRegistration({
    required this.deviceId,
    required this.centerId,
    required this.kind,
    required this.platform,
    required this.appVersion,
  });

  /// Random install ID.
  final String deviceId;

  /// Center of the signed-in adult.
  final String centerId;

  /// Home or center tablet.
  final DeviceKind kind;

  /// `android`, `ios`, `ipados` or `web`.
  final String platform;

  /// App version, e.g. `0.1.0`.
  final String appVersion;
}

/// Everything small and server-authoritative the device keeps for the
/// signed-in adult: visible children, their assignments and settings
/// (NFR-OFF-06 a). Pulled in full on every sync [Suggestion]: small rows,
/// and a full list also tells the device what is no longer visible (child
/// unlinked, assignment moved to `center`), which an `updated_at` cursor
/// cannot.
final class RemoteSnapshot {
  /// Creates the snapshot.
  const RemoteSnapshot({
    required this.children,
    required this.assignments,
    required this.comfort,
    required this.accommodations,
    this.planVersionIds = const {},
  });

  /// Children the adult may open (minimal profile, no admin note).
  final List<Child> children;

  /// Assignments of those children, all statuses.
  final List<Assignment> assignments;

  /// Comfort settings per child (D33).
  final List<ChildComfortSettings> comfort;

  /// Clinical accommodations per child (read-only on the device).
  final List<ChildAccommodations> accommodations;

  /// Current `plan_versions.id` per plan ID, when the adult may read it
  /// (specialists; guardians cannot read plans, so events go without it).
  final Map<String, String> planVersionIds;
}

/// Backend operations the data layer needs. The real implementation is
/// `SupabaseRemoteApi`; tests use a fake. Implementations throw
/// [RemoteException] for failed calls.
abstract interface class RemoteApi {
  /// Ensures the `devices` row of this install exists. [registeredBy] is
  /// the signed-in adult (RLS: `registered_by = auth.uid()`). An existing
  /// row (e.g. registered by another specialist on a shared tablet) is
  /// kept.
  Future<void> registerDevice(
    DeviceRegistration device, {
    required String registeredBy,
  });

  /// Sends a batch (≤ 500) of result events in wire format to
  /// `ingest_events`. [pendingAfter] is the number of events still queued
  /// on the device after this batch (shown in the dashboard, FR-SY-03).
  Future<IngestResponse> ingestEvents({
    required String deviceId,
    required List<Map<String, Object?>> events,
    int? pendingAfter,
  });

  /// Sets one comfort-setting column for a child. Returns false if the
  /// server did not apply it (no row visible / not allowed, e.g. locked).
  Future<bool> updateComfortField({
    required String childId,
    required String column,
    required Object value,
  });

  /// Pulls the [RemoteSnapshot].
  Future<RemoteSnapshot> fetchSnapshot();

  /// Fetches immutable activity versions with skills and locale rows.
  Future<List<CachedActivityVersion>> fetchActivityVersions(
    Set<VersionKey> keys,
  );

  /// Fetches immutable content set versions.
  Future<List<ContentBundle>> fetchContentBundles(Set<VersionKey> keys);

  /// Fetches media asset rows by ID, plus their variants
  /// (`low_stimulation`, `high_contrast`) for offline display modes.
  Future<List<MediaAssetRef>> fetchMediaAssets(Set<String> ids);

  /// Downloads the bytes of a media asset from Storage.
  Future<Uint8List> downloadMedia(MediaAssetRef asset);

  /// Refreshes the auth session after an [RemoteErrorKind.auth] error.
  Future<void> refreshSession();
}
