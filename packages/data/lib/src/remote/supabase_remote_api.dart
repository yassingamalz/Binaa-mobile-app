import 'dart:typed_data';

import 'package:benaa_core_models/benaa_core_models.dart';

import '../cache/cache_models.dart';
import 'remote_api.dart';

/// The few PostgREST / Storage / Auth operations [SupabaseRemoteApi] uses.
///
/// The app implements it with the `supabase` client (a thin adapter in the
/// app's DI root), mapping errors to [RemoteException]. Keeping it here as
/// an interface leaves `packages/data` pure Dart and lets tests check the
/// exact table, column and parameter names against the migrations.
abstract interface class PostgrestGateway {
  /// `POST /rpc/<function>`; returns the decoded JSON reply.
  Future<Object?> rpc(String function, Map<String, Object?> params);

  /// `GET /<table>?select=<columns>` with `eq` and `in` filters. RLS limits
  /// the rows to what the signed-in adult may read.
  Future<List<Map<String, Object?>>> select(
    String table, {
    required String columns,
    Map<String, Object> eq = const {},
    Map<String, List<Object>> inFilter = const {},
  });

  /// `PATCH /<table>?<eq filters>` with `Prefer: return=representation`;
  /// returns the updated rows (empty if RLS hid the row).
  Future<List<Map<String, Object?>>> update(
    String table,
    Map<String, Object?> values, {
    required Map<String, Object> eq,
  });

  /// `POST /<table>` with `Prefer: resolution=ignore-duplicates`
  /// (insert, do nothing on a primary-key conflict).
  Future<void> insertIgnoreDuplicates(String table, Map<String, Object?> row);

  /// Downloads `<bucket>/<path>` from Storage.
  Future<Uint8List> download(String bucket, String path);

  /// Refreshes the auth session.
  Future<void> refreshSession();
}

/// [RemoteApi] on Supabase, following the migrations in
/// `backend/supabase/migrations` (they win over docs/11 where they differ:
/// there is no `sync_pull` RPC, so the pull reads tables through RLS).
final class SupabaseRemoteApi implements RemoteApi {
  /// Creates the API on [gateway].
  SupabaseRemoteApi(this._gateway);

  final PostgrestGateway _gateway;

  /// Columns of `children` the device needs. No `birth_year`/`birth_month`
  /// (not needed offline); the admin note is in an admin-only table.
  static const childColumns =
      'id,center_id,display_name,content_locale,status,created_at,deactivated_at';

  /// Columns of `assignments` (20261206090400_clinical_plans.sql).
  static const assignmentColumns =
      'id,center_id,child_id,plan_id,goal_id,skill_id,kind,activity_id,'
      'activity_version,task_text,place,frequency_per_week,days,order_index,'
      'overrides,difficulty_mode,difficulty_bounds,difficulty_locked,'
      'locked_by,parent_guidance,status,replaced_by,row_version,created_by,'
      'created_at,updated_by,updated_at';

  /// Columns of `child_comfort_settings`.
  static const comfortColumns =
      'child_id,center_id,sound_on,sound_volume,animation_on,low_stimulation,'
      'high_contrast,row_version,updated_by,updated_at';

  /// Columns of `child_accommodations`.
  static const accommodationColumns =
      'child_id,center_id,tap_to_place,numeral_style,reinforcement_density,'
      'hint_defaults,row_version,updated_by,updated_at';

  /// Columns of `activity_versions` (20261206090300_content.sql).
  static const activityVersionColumns =
      'activity_id,version,center_id,schema_version,engine_id,domain_code,'
      'developmental_level_id,difficulty_label,locales,suitable_for_home,'
      'content_set_id,content_set_version,config,config_sha256,review_status,'
      'ai_generated,authored_by_ref,approved_by,approved_at,published_by,'
      'published_at';

  /// Columns of `media_assets` the device needs (no origin/licence notes).
  static const mediaColumns =
      'id,bucket,path,kind,locale,variant_of,variant,mirror_in_rtl,bytes,sha256';

  @override
  Future<void> registerDevice(
    DeviceRegistration device, {
    required String registeredBy,
  }) => _gateway.insertIgnoreDuplicates('devices', {
    'id': device.deviceId,
    'center_id': device.centerId,
    'registered_by': registeredBy, // RLS: must be auth.uid()
    'kind': device.kind.wire,
    'platform': device.platform,
    'app_version': device.appVersion,
  });

  @override
  Future<IngestResponse> ingestEvents({
    required String deviceId,
    required List<Map<String, Object?>> events,
    int? pendingAfter,
  }) async {
    if (events.length > 500) {
      throw ArgumentError.value(events.length, 'events', 'max 500 per batch');
    }
    final reply = await _gateway.rpc('ingest_events', {
      'p_device_id': deviceId,
      'p_events': events,
      'p_pending_after': ?pendingAfter,
    });
    if (reply is! Map) {
      throw const RemoteException(
        RemoteErrorKind.server,
        'unexpected ingest_events reply',
      );
    }
    return IngestResponse.fromJson(reply.cast<String, Object?>());
  }

  @override
  Future<bool> updateComfortField({
    required String childId,
    required String column,
    required Object value,
  }) async {
    ComfortField.fromColumn(column).validate(value);
    final rows = await _gateway.update(
      'child_comfort_settings',
      {column: value},
      eq: {'child_id': childId},
    );
    return rows.isNotEmpty;
  }

  @override
  Future<RemoteSnapshot> fetchSnapshot() async {
    final childRows = await _gateway.select('children', columns: childColumns);
    final children = [
      for (final r in childRows)
        if (r['display_name'] != null) Child.fromJson(r),
    ];
    final ids = [for (final c in children) c.id];
    if (ids.isEmpty) {
      return const RemoteSnapshot(
        children: [],
        assignments: [],
        comfort: [],
        accommodations: [],
      );
    }
    final assignments = [
      for (final r in await _gateway.select(
        'assignments',
        columns: assignmentColumns,
        inFilter: {'child_id': ids},
      ))
        Assignment.fromJson(r),
    ];
    final comfort = [
      for (final r in await _gateway.select(
        'child_comfort_settings',
        columns: comfortColumns,
        inFilter: {'child_id': ids},
      ))
        ChildComfortSettings.fromJson(r),
    ];
    final accommodations = [
      for (final r in await _gateway.select(
        'child_accommodations',
        columns: accommodationColumns,
        inFilter: {'child_id': ids},
      ))
        ChildAccommodations.fromJson(r),
    ];
    return RemoteSnapshot(
      children: children,
      assignments: assignments,
      comfort: comfort,
      accommodations: accommodations,
      planVersionIds: await _planVersionIds({
        for (final a in assignments)
          if (a.status == AssignmentStatus.active) a.planId,
      }),
    );
  }

  /// `plans` and `plan_versions` are readable by assigned specialists only
  /// (RLS); for a guardian both selects return nothing and events go
  /// without `planVersionId` (optional in `ingest_events`).
  Future<Map<String, String>> _planVersionIds(Set<String> planIds) async {
    if (planIds.isEmpty) return const {};
    final plans = await _gateway.select(
      'plans',
      columns: 'id,current_version_no',
      inFilter: {'id': planIds.toList()},
    );
    if (plans.isEmpty) return const {};
    final current = {
      for (final p in plans)
        p['id']! as String: (p['current_version_no']! as num).toInt(),
    };
    final versions = await _gateway.select(
      'plan_versions',
      columns: 'id,plan_id,version_no',
      inFilter: {'plan_id': current.keys.toList()},
    );
    return {
      for (final v in versions)
        if (current[v['plan_id']] == (v['version_no']! as num).toInt())
          v['plan_id']! as String: v['id']! as String,
    };
  }

  @override
  Future<List<CachedActivityVersion>> fetchActivityVersions(
    Set<VersionKey> keys,
  ) async {
    if (keys.isEmpty) return const [];
    final filter = {
      'activity_id': [for (final k in keys) k.id],
      'version': [for (final k in keys) k.version],
    };
    final rows = await _gateway.select(
      'activity_versions',
      columns: activityVersionColumns,
      inFilter: filter,
    );
    final skills = await _gateway.select(
      'activity_version_skills',
      columns: 'activity_id,version,skill_id,role',
      inFilter: filter,
    );
    final locales = await _gateway.select(
      'activity_version_locales',
      columns: 'activity_id,version,locale,texts,instruction_audio_id',
      inFilter: filter,
    );
    final result = <CachedActivityVersion>[];
    for (final r in rows) {
      final key = VersionKey(
        r['activity_id']! as String,
        (r['version']! as num).toInt(),
      );
      if (!keys.contains(key)) continue; // the `in` filters over-select
      bool same(Map<String, Object?> s) =>
          s['activity_id'] == key.id &&
          (s['version']! as num).toInt() == key.version;
      final own = [
        for (final s in skills)
          if (same(s)) ActivityVersionSkill.fromJson(s),
      ];
      final primary = own.where((s) => s.role == SkillRole.primary);
      if (primary.isEmpty) continue; // not playable without a primary skill
      result.add(
        CachedActivityVersion(
          version: ActivityVersion.fromJson(r),
          skills: TargetSkills(
            primary: primary.first.skillId,
            secondary: [
              for (final s in own)
                if (s.role == SkillRole.secondary) s.skillId,
            ]..sort(),
          ),
          locales: {
            for (final l in locales)
              if (same(l))
                l['locale']! as String: {
                  'texts': l['texts'],
                  'instruction_audio_id': l['instruction_audio_id'],
                },
          },
        ),
      );
    }
    return result;
  }

  @override
  Future<List<ContentBundle>> fetchContentBundles(Set<VersionKey> keys) async {
    if (keys.isEmpty) return const [];
    final rows = await _gateway.select(
      'content_set_versions',
      columns: 'content_set_id,version,items,scenes,paths',
      inFilter: {
        'content_set_id': [for (final k in keys) k.id],
        'version': [for (final k in keys) k.version],
      },
    );
    return [
      for (final r in rows)
        if (ContentBundle.fromJson(r) case final b when keys.contains(b.key)) b,
    ];
  }

  @override
  Future<List<MediaAssetRef>> fetchMediaAssets(Set<String> ids) async {
    if (ids.isEmpty) return const [];
    final base = await _gateway.select(
      'media_assets',
      columns: mediaColumns,
      inFilter: {'id': ids.toList()},
    );
    final variants = await _gateway.select(
      'media_assets',
      columns: mediaColumns,
      inFilter: {'variant_of': ids.toList()},
    );
    return [
      for (final r in [...base, ...variants]) MediaAssetRef.fromJson(r),
    ];
  }

  @override
  Future<Uint8List> downloadMedia(MediaAssetRef asset) =>
      _gateway.download(asset.bucket, asset.path);

  @override
  Future<void> refreshSession() => _gateway.refreshSession();
}
