import 'child_plan.dart';

/// Server side of the plan pull (BK-050, FR-SY-01, FR-SY-05): in
/// production the Supabase RPCs `child_device_plan`,
/// `set_child_comfort_settings` and `set_child_avatar`
/// (`SupabaseRemotePlanApi`); in tests `FakeRemotePlanApi`.
///
/// Every failure throws [RemotePlanException] with a category only (no
/// server message, no payload; CLAUDE.md section 10).
abstract interface class RemotePlanApi {
  /// Pulls the current snapshot of [childId].
  Future<ChildPlanSnapshot> fetch(String childId);

  /// Saves comfort settings with `settings.rowVersion` as the expected
  /// server row version; returns the stored settings (new row version).
  /// A stale version fails with [PlanErrorCategory.conflict] (NFR-OFF-06:
  /// the server value wins).
  Future<PlanComfortSettings> saveComfort(
    String childId,
    PlanComfortSettings settings,
  );

  /// Saves the avatar (preset IDs only); returns the stored avatar.
  Future<Map<String, String>> saveAvatar(
    String childId,
    Map<String, String> avatar,
  );
}

/// Why a plan call failed.
enum PlanErrorCategory {
  /// No reply (no connection or timeout).
  offline,

  /// Not signed in, or the session could not be refreshed.
  auth,

  /// Signed in but not allowed (not linked / not assigned / no consent /
  /// child not active).
  forbidden,

  /// Stale row version (optimistic concurrency).
  conflict,

  /// The server refused the input.
  invalid,

  /// 5xx, a malformed reply or anything else.
  server,
}

/// Thrown by a [RemotePlanApi].
class RemotePlanException implements Exception {
  const RemotePlanException(this.category);

  final PlanErrorCategory category;

  @override
  String toString() => 'RemotePlanException(${category.name})';
}
