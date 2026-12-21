/// Activity builder writes (BK-092, D28 later option), part of
/// [DashboardBackend].
///
/// The builder writes the same activity schema as the files of `content/`
/// (BK-053): one locale-neutral config and the texts per locale. A saved
/// version always starts as `draft` and reaches children only through the
/// W10 review (BK-062): draft → in review → approved by a specialist
/// reviewer who is not its author (docs/18 §2, NFR-CONT-01) → published by
/// an admin (D48). AI-drafted texts are marked `aiGenerated` and need
/// checklist section H (NFR-SAFE-08). The database side is
/// `20261221900001_activity_builder.sql`.
library;

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:flutter/foundation.dart';

import 'specialist_models.dart';

/// What the builder saves.
@immutable
class BuilderSubmission {
  const BuilderSubmission({
    required this.config,
    required this.texts,
    required this.engineId,
    required this.domain,
    required this.primarySkill,
    required this.contentSetId,
    this.secondarySkills = const [],
    this.difficulty,
    this.suitableForHome = true,
    this.aiGenerated = false,
  });

  /// The activity config (schema `activity.v1`); its `activityId` is
  /// replaced by the one the backend gives.
  final Map<String, Object?> config;

  /// Texts per locale (schema `locale-strings.v1`).
  final Map<ContentLocale, Map<String, Object>> texts;
  final String engineId;
  final String domain;
  final String primarySkill;
  final List<String> secondarySkills;
  final String contentSetId;
  final String? difficulty;
  final bool suitableForHome;
  final bool aiGenerated;
}

/// A builder version as the builder lists it.
@immutable
class BuilderVersion {
  const BuilderVersion({
    required this.activity,
    required this.files,
    required this.authorName,
    required this.createdAt,
  });

  final LibraryActivity activity;

  /// The version as content files, path relative to `content/` → JSON
  /// text (for the preview and for copying into the repository).
  final Map<String, String> files;
  final String authorName;
  final DateTime createdAt;
}

abstract interface class BuilderBackend {
  /// Saves a new activity as version 1 in `draft`. The backend gives the
  /// activity ID (`ACT-<domain>-<nnnn>`, builder range from 5001
  /// **[Assumption]**). Specialists and admins of the center only.
  Future<BuilderVersion> saveBuilderDraft(BuilderSubmission submission);

  /// Versions made with the builder, newest first: the author's drafts and
  /// every version already sent to review.
  Future<List<BuilderVersion>> builderVersions();

  /// draft → in review (the author, or an admin). The version then
  /// appears in W10 for a reviewer.
  Future<void> submitForReview(String activityId, int version);
}
