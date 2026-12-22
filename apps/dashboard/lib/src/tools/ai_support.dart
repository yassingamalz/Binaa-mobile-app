/// AI support for specialists behind one interface (BK-089; FR-AI-04,
/// FR-AI-06, NFR-PRIV-12, NFR-SAFE-08).
///
/// What AI may do (docs/08 §9 "AI", docs/18 §2.4, CLAUDE.md §10):
/// - draft texts for the specialist: a progress summary (FR-AI-06) or the
///   texts of a new activity (FR-AI-04);
/// - every draft is marked AI-generated, stays editable and is never saved,
///   released or assigned without a specialist action; AI activities enter
///   `draft` with `ai_generated = true` and follow the same review
///   (NFR-SAFE-08, docs/18: "AI never approves or publishes").
///
/// What AI may not do: diagnose, decide, approve, publish, change a plan or
/// a difficulty, or talk to a child or a guardian. It never receives
/// identifiable child data (NFR-PRIV-12): only [DeidentifiedResults].
///
/// The default is [DisabledAiSupport]: no AI service is connected until the
/// hosting and data protection decision is made **[Assumption – pending
/// D7]**. A provider is plugged in by wrapping the app in [AiSupportScope].
library;

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';

/// Thrown when AI support is not available (the default).
class AiUnavailableException implements Exception {
  const AiUnavailableException();

  @override
  String toString() => 'AiUnavailableException(pending D7)';
}

/// One skill row without anything that identifies the child: skill code,
/// place and counts only.
@immutable
class DeidentifiedSkill {
  const DeidentifiedSkill({
    required this.skillId,
    required this.context,
    required this.trials,
    required this.correctIndependent,
    required this.correctAssisted,
    required this.hints,
  });

  final String skillId;
  final String context;
  final int trials;
  final int correctIndependent;
  final int correctAssisted;
  final int hints;

  Map<String, Object> toJson() => {
    'skillId': skillId,
    'context': context,
    'trials': trials,
    'correctIndependent': correctIndependent,
    'correctAssisted': correctAssisted,
    'hints': hints,
  };
}

/// The only child input an AI service may receive (NFR-PRIV-12): no name,
/// no ID, no birth date, no dates (only the length of the period), no
/// free text written about the child.
@immutable
class DeidentifiedResults {
  const DeidentifiedResults({required this.periodDays, required this.skills});

  /// Game results, primary skills, free practice left out (FR-RA-06).
  factory DeidentifiedResults.from(ChildResults results) => DeidentifiedResults(
    periodDays: results.to.difference(results.from).inDays + 1,
    skills: [
      for (final r in results.skills)
        if (r.role == SkillRole.primary &&
            r.source == ResultSource.game &&
            !r.freePractice &&
            r.trials > 0)
          DeidentifiedSkill(
            skillId: r.skillId,
            context: r.context.wire,
            trials: r.trials,
            correctIndependent: r.correctIndependent,
            correctAssisted: r.correctAssisted,
            hints: r.hints,
          ),
    ],
  );

  final int periodDays;
  final List<DeidentifiedSkill> skills;

  Map<String, Object> toJson() => {
    'periodDays': periodDays,
    'skills': [for (final s in skills) s.toJson()],
  };
}

/// A text drafted by AI: always marked, always for the specialist to edit.
@immutable
class AiDraft {
  const AiDraft(this.text);

  final String text;

  /// Always true: the marking travels with the text (NFR-SAFE-08).
  bool get aiGenerated => true;
}

/// Texts of a new activity drafted by AI (FR-AI-04).
@immutable
class AiActivityTexts {
  const AiActivityTexts({required this.title, required this.instruction});

  final BiText title;
  final BiText instruction;
}

abstract interface class AiSupport {
  /// False until an AI service is connected (pending D7).
  bool get available;

  /// A draft progress summary for the specialist (FR-AI-06), in
  /// [languageCode] (`ar` or `en`).
  Future<AiDraft> draftProgressSummary(
    DeidentifiedResults input, {
    required String languageCode,
  });

  /// Draft title and instruction of a new activity (FR-AI-04): the
  /// engine and skill only, never child data.
  Future<AiActivityTexts> draftActivityTexts({
    required String engineId,
    required String primarySkill,
  });
}

/// The default: no AI service (pending D7).
class DisabledAiSupport implements AiSupport {
  const DisabledAiSupport();

  @override
  bool get available => false;

  @override
  Future<AiDraft> draftProgressSummary(
    DeidentifiedResults input, {
    required String languageCode,
  }) => Future.error(const AiUnavailableException());

  @override
  Future<AiActivityTexts> draftActivityTexts({
    required String engineId,
    required String primarySkill,
  }) => Future.error(const AiUnavailableException());
}

/// Gives the screens the AI support of this build. Without a scope the
/// screens use [DisabledAiSupport].
class AiSupportScope extends InheritedWidget {
  const AiSupportScope({super.key, required this.ai, required super.child});

  final AiSupport ai;

  static AiSupport of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AiSupportScope>()?.ai ??
      const DisabledAiSupport();

  @override
  bool updateShouldNotify(AiSupportScope oldWidget) => ai != oldWidget.ai;
}
