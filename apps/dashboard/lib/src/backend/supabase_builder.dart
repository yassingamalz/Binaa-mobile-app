part of 'supabase_backend.dart';

/// Activity builder on the database (BK-092): RPCs of
/// `20261221900001_activity_builder.sql`. The RPC gives the activity ID,
/// writes the version as `draft` with `authored_by_ref = 'builder:<uid>'`
/// and checks the role; approval by the author is refused there too.
mixin _SupabaseBuilder on _SupabaseSpecialist {
  Future<BuilderVersion> saveBuilderDraft(BuilderSubmission s) =>
      _call(() async {
        final center = _staffUser?.centerId;
        if (center == null) {
          throw const BackendException(BackendErrorKind.notAllowed);
        }
        final saved = await _db.rpc(
          'builder_save_draft',
          params: {
            'p_center': center,
            'p_engine': s.engineId,
            'p_domain': s.domain,
            'p_primary': s.primarySkill,
            'p_secondary': s.secondarySkills,
            'p_config': s.config,
            'p_texts': {for (final e in s.texts.entries) e.key.wire: e.value},
            'p_content_set': s.contentSetId,
            'p_difficulty': s.difficulty,
            'p_home': s.suitableForHome,
            'p_ai': s.aiGenerated,
          },
        );
        final id = (saved as Map)['activityId'] as String;
        final version = (saved['version'] as num).toInt();
        return (await builderVersions()).firstWhere(
          (v) => v.activity.activityId == id && v.activity.version == version,
        );
      });

  Future<List<BuilderVersion>> builderVersions() => _call(() async {
    final rows = _SupabaseSpecialist._list(
      await _db
          .from('activity_versions')
          .select(
            'activity_id, version, config, created_at, authored_by_ref, '
            'activity_version_locales(locale, texts)',
          )
          .like('authored_by_ref', 'builder:%')
          .order('created_at', ascending: false),
    );
    final lib = {for (final a in await _library(true)) a.key: a};
    final names = await _names({
      for (final r in rows) (r['authored_by_ref'] as String).substring(8),
    });
    const json = JsonEncoder.withIndent('  ');
    return [
      for (final r in rows)
        if (lib['${r['activity_id']}@${r['version']}'] case final a?)
          BuilderVersion(
            activity: a,
            authorName:
                names[(r['authored_by_ref'] as String).substring(8)] ?? '',
            createdAt: _SupabaseSpecialist._at(r['created_at'])!,
            files: {
              'shared/activities/${a.activityId}.json': json.convert(
                r['config'],
              ),
              for (final l in _SupabaseSpecialist._list(
                r['activity_version_locales'],
              ))
                '${l['locale']}/activities/${a.activityId}.json': json.convert(
                  l['texts'],
                ),
            },
          ),
    ];
  });

  Future<void> submitForReview(String activityId, int version) => _call(
    () => _db.rpc(
      'builder_submit_for_review',
      params: {'p_activity': activityId, 'p_version': version},
    ),
  );
}
