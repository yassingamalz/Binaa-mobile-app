part of 'demo_backend.dart';

/// Content files of a builder version, as in `content/` (D17).
Map<String, String> builderFiles(
  String activityId,
  Map<String, Object?> config,
  Map<ContentLocale, Map<String, Object>> texts,
) {
  const json = JsonEncoder.withIndent('  ');
  return {
    'shared/activities/$activityId.json': json.convert(config),
    for (final e in texts.entries)
      '${e.key.wire}/activities/$activityId.json': json.convert(e.value),
  };
}

/// [config] with the given activity ID, version 1 and review `draft`
/// (the builder never claims a later state, docs/18 §2.3).
Map<String, Object?> builderConfig(
  Map<String, Object?> config,
  String activityId,
) => {
  ...config,
  'activityId': activityId,
  'version': 1,
  'review': {
    'status': ReviewStatus.draft.wire,
    'approvedBy': null,
    'date': null,
    'note': 'Made with the dashboard activity builder (BK-092).',
  },
};

/// The builder of the demo backend: the same rules as
/// `20261221900001_activity_builder.sql`.
mixin _DemoBuilder on _DemoSpecialist {
  /// First number of builder activity IDs **[Assumption]**: the files of
  /// `content/` use other ranges.
  static const int firstBuilderNumber = 5001;

  void _requireAuthorRole() {
    final roles = _rolesOf(_me().id);
    if (!roles.contains(AppRole.specialist) && !roles.contains(AppRole.admin)) {
      throw const BackendException(BackendErrorKind.notAllowed);
    }
  }

  LibraryActivity _withStatus(LibraryActivity a, ReviewStatus status) =>
      LibraryActivity(
        activityId: a.activityId,
        version: a.version,
        engineId: a.engineId,
        domain: a.domain,
        primarySkill: a.primarySkill,
        secondarySkills: a.secondarySkills,
        level: a.level,
        difficulty: a.difficulty,
        title: a.title,
        locales: a.locales,
        reviewStatus: status,
        suitableForHome: a.suitableForHome,
        questionCount: a.questionCount,
        distractorCount: a.distractorCount,
        hintLevels: a.hintLevels,
        timeLimitSeconds: a.timeLimitSeconds,
        objective: a.objective,
        aiGenerated: a.aiGenerated,
        hasTts: a.hasTts,
        assetNotesComplete: a.assetNotesComplete,
      );

  BuilderVersion _builderView(_ContentState c) => BuilderVersion(
    activity: c.activity,
    files: c.builderFiles ?? const {},
    authorName: _nameOf(c.authorId),
    createdAt: c.createdAt ?? _clock(),
  );

  Future<BuilderVersion> saveBuilderDraft(BuilderSubmission s) async {
    await _delay();
    _requireAuthorRole();
    final me = _me();
    final locales = {
      for (final l in (s.config['locales'] as List?) ?? const [])
        ContentLocale.fromWire(l),
    };
    String title(ContentLocale l) => '${s.texts[l]?['title'] ?? ''}'.trim();
    if (locales.isEmpty ||
        locales.any((l) => title(l).isEmpty) ||
        s.primarySkill.split('.').first != s.domain ||
        s.config['engineId'] != s.engineId) {
      throw const BackendException(BackendErrorKind.invalidInput, 'builder');
    }
    final used = {for (final c in _content.values) c.activity.activityId};
    var n = firstBuilderNumber;
    String id() => 'ACT-${s.domain}-$n';
    while (used.contains(id())) {
      n++;
    }
    final activityId = id();
    final config = builderConfig(s.config, activityId);
    final hints = (config['hints'] as Map?)?['levels'] as List?;
    final activity = LibraryActivity(
      activityId: activityId,
      version: 1,
      engineId: s.engineId,
      domain: s.domain,
      primarySkill: s.primarySkill,
      secondarySkills: s.secondarySkills,
      difficulty: s.difficulty,
      title: BiText(
        ar: '${s.texts[ContentLocale.ar]?['title'] ?? ''}',
        en: '${s.texts[ContentLocale.en]?['title'] ?? ''}',
      ),
      locales: locales,
      reviewStatus: ReviewStatus.draft,
      suitableForHome: s.suitableForHome,
      questionCount: (config['questionCount'] as num?)?.toInt(),
      distractorCount: (config['distractorCount'] as num?)?.toInt(),
      hintLevels: [for (final h in hints ?? const []) (h as num).toInt()],
      aiGenerated: s.aiGenerated,
    );
    final state = _ContentState(activity)
      ..authorId = me.id
      ..createdAt = _clock()
      ..builderFiles = builderFiles(activityId, config, s.texts);
    _content[activity.key] = state;
    _log('content.builder_draft_saved', target: '$activityId/1');
    return _builderView(state);
  }

  Future<List<BuilderVersion>> builderVersions() async {
    await _delay();
    _requireAuthorRole();
    final me = _me().id;
    final admin = _rolesOf(me).contains(AppRole.admin);
    final list = [
      for (final c in _content.values)
        if (c.builderFiles != null &&
            (c.activity.reviewStatus != ReviewStatus.draft ||
                c.authorId == me ||
                admin))
          c,
    ]..sort((a, b) => (b.createdAt ?? _clock()).compareTo(a.createdAt!));
    return [for (final c in list) _builderView(c)];
  }

  Future<void> submitForReview(String activityId, int version) async {
    await _delay();
    _requireAuthorRole();
    final me = _me();
    final c = _content['$activityId@$version'];
    if (c == null || c.builderFiles == null) {
      throw const BackendException(BackendErrorKind.notFound);
    }
    if (c.authorId != me.id && !_rolesOf(me.id).contains(AppRole.admin)) {
      throw const BackendException(BackendErrorKind.notAllowed);
    }
    final from = c.activity.reviewStatus;
    if (from != ReviewStatus.draft) {
      throw const BackendException(BackendErrorKind.invalidInput, 'move');
    }
    c.activity = _withStatus(c.activity, ReviewStatus.inReview);
    c.history.add(
      ContentReviewEntry(
        from: from,
        to: ReviewStatus.inReview,
        actorName: me.displayName,
        at: _clock(),
      ),
    );
    _log('content.status_changed', target: '$activityId/$version');
  }
}
