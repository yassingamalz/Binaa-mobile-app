/// W07 "support for the specialist" (BK-089): rule-based suggestions
/// (FR-AS-05 `recommend`, FR-AI-01, FR-AI-02) and the AI support entry
/// (FR-AI-06), both staff-only (FR-AI-03). Nothing here changes a plan,
/// a difficulty or a release: the specialist opens W06 and saves, or
/// dismisses. Suggestions are never a diagnosis (NFR-SAFE-05).
library;

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import '../router.dart';
import '../scope.dart';
import '../widgets/assign_panel.dart';
import '../widgets/common.dart';
import '../widgets/labels.dart';
import 'ai_support.dart';
import 'recommendations.dart';

/// Both cards, under the results of W07.
class SpecialistSupportSection extends StatelessWidget {
  const SpecialistSupportSection({
    super.key,
    required this.childId,
    required this.results,
    required this.onChanged,
  });

  final String childId;
  final ChildResults results;

  /// After the specialist saved a change in W06.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      RecommendationsCard(
        childId: childId,
        results: results,
        onChanged: onChanged,
      ),
      const SizedBox(height: BinaaSpacing.md),
      AiSupportCard(results: results),
    ],
  );
}

class _SupportData {
  const _SupportData(this.plan, this.library, this.locale);

  final ChildPlan? plan;
  final List<LibraryActivity> library;
  final ContentLocale? locale;
}

/// "Suggestions to review" (FR-AI-01, FR-AI-02).
class RecommendationsCard extends StatefulWidget {
  const RecommendationsCard({
    super.key,
    required this.childId,
    required this.results,
    required this.onChanged,
    this.rules = RecommendationRules.placeholder,
  });

  final String childId;
  final ChildResults results;
  final VoidCallback onChanged;
  final RecommendationRules rules;

  @override
  State<RecommendationsCard> createState() => _RecommendationsCardState();
}

class _RecommendationsCardState extends State<RecommendationsCard> {
  Future<_SupportData>? _data;

  /// Dismissed in this view only: a suggestion is not a record.
  final Set<String> _dismissed = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= _load();
  }

  Future<_SupportData> _load() async {
    final backend = DashboardScope.of(context).backend;
    final plan = await backend.childPlan(widget.childId);
    final library = await backend.library(includeUnpublished: true);
    final children = await backend.listAssignedChildren();
    final locale = children
        .where((c) => c.id == widget.childId)
        .firstOrNull
        ?.contentLocale;
    return _SupportData(plan, library, locale);
  }

  Future<void> _apply(Recommendation r, _SupportData data) async {
    final a = r.assignment;
    if (r.kind == RecommendationKind.activityForGoal ||
        r.kind == RecommendationKind.tryRelatedActivity) {
      context.go(DashRoutes.libraryFor(widget.childId));
      return;
    }
    if (a == null) return;
    final activity = data.library
        .where(
          (x) => x.activityId == a.activityId && x.version == a.activityVersion,
        )
        .firstOrNull;
    if (activity == null) return;
    final saved = await showAssignPanel(
      context,
      childId: widget.childId,
      activity: activity,
      plan: data.plan,
      childLocale: data.locale,
      existing: a,
      initialDifficulty: r.suggestedDifficulty,
      initialHintsOn: r.kind == RecommendationKind.hintsBackOn ? true : null,
    );
    if (saved && mounted) {
      setState(() => _data = _load());
      widget.onChanged();
    }
  }

  String _text(AppLocalizations l, Recommendation r) {
    final title = r.assignment == null
        ? ''
        : activityTitle(context, r.assignment!.title, r.assignment!.activityId);
    final other = r.activity == null
        ? ''
        : activityTitle(context, r.activity!.title, r.activity!.activityId);
    return switch (r.kind) {
      RecommendationKind.raiseDifficulty => l.dashRecRaise(
        title,
        r.assignment?.difficulty ?? '',
        r.suggestedDifficulty ?? '',
      ),
      RecommendationKind.lowerDifficulty => l.dashRecLower(
        title,
        r.assignment?.difficulty ?? '',
        r.suggestedDifficulty ?? '',
      ),
      RecommendationKind.hintsBackOn => l.dashRecHints(title),
      RecommendationKind.tryRelatedActivity => l.dashRecRelated(title, other),
      RecommendationKind.activityForGoal => l.dashRecGoal(
        r.goal?.clinicalText.isNotEmpty ?? false
            ? '${r.skillId} – ${r.goal!.clinicalText}'
            : r.skillId,
        other,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    return SectionCard(
      key: const Key('recommendationsCard'),
      title: l.dashRecTitle,
      icon: Icons.tips_and_updates_outlined,
      child: FutureBuilder<_SupportData>(
        future: _data,
        builder: (context, snap) {
          final data = snap.data;
          if (data == null) {
            return const SizedBox(
              height: 48,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final list = [
            for (final r in recommend(
              results: widget.results,
              plan: data.plan,
              library: data.library,
              rules: widget.rules,
            ))
              if (!_dismissed.contains(r.key)) r,
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.dashRecNotice,
                key: const Key('recNotice'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.inkMuted,
                ),
              ),
              const SizedBox(height: BinaaSpacing.xs),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatusChip(
                  l.dashRecPendingD6(
                    '${widget.rules.minTrials}',
                    '${widget.rules.raiseAtIndependentPct}',
                    '${widget.rules.lowerBelowIndependentPct}',
                  ),
                  key: const Key('recThresholds'),
                  tone: ChipTone.attention,
                  icon: Icons.rule_outlined,
                ),
              ),
              const SizedBox(height: BinaaSpacing.sm),
              if (list.isEmpty)
                Text(
                  l.dashRecNone,
                  key: const Key('recNone'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.inkMuted,
                  ),
                ),
              for (final r in list)
                Container(
                  key: Key('rec_${r.key}'),
                  margin: const EdgeInsets.only(bottom: BinaaSpacing.sm),
                  padding: const EdgeInsets.all(BinaaSpacing.sm),
                  decoration: BoxDecoration(
                    color: tokens.surfaceTint,
                    borderRadius: const BorderRadius.all(
                      Radius.circular(BinaaRadius.sm),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _text(l, r),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: tokens.ink,
                          fontWeight: BinaaFonts.bold,
                        ),
                      ),
                      if (r.evidence case final e?)
                        Text(
                          l.dashRecEvidence(
                            '${e.trials}',
                            '${e.independentPct}',
                            '${e.assistedPct}',
                          ),
                          key: Key('recEvidence_${r.key}'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      const SizedBox(height: BinaaSpacing.xs),
                      Wrap(
                        spacing: BinaaSpacing.sm,
                        runSpacing: BinaaSpacing.xs,
                        children: [
                          FilledButton.tonalIcon(
                            key: Key('recApply_${r.key}'),
                            icon: const Icon(Icons.edit_outlined),
                            label: Text(
                              r.assignment != null &&
                                      r.kind !=
                                          RecommendationKind.tryRelatedActivity
                                  ? l.dashRecOpenW06
                                  : l.dashRecOpenLibrary,
                            ),
                            onPressed: () => _apply(r, data),
                          ),
                          TextButton(
                            key: Key('recDismiss_${r.key}'),
                            onPressed: () =>
                                setState(() => _dismissed.add(r.key)),
                            child: Text(l.dashRecDismiss),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// AI support (FR-AI-06). Off by default (pending D7).
class AiSupportCard extends StatefulWidget {
  const AiSupportCard({super.key, required this.results});

  final ChildResults results;

  @override
  State<AiSupportCard> createState() => _AiSupportCardState();
}

class _AiSupportCardState extends State<AiSupportCard> {
  final _draft = TextEditingController();
  bool _busy = false;
  bool _hasDraft = false;
  String? _error;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _ask(AiSupport ai) async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final draft = await ai.draftProgressSummary(
        DeidentifiedResults.from(widget.results),
        languageCode: uiLanguage(context),
      );
      if (!mounted) return;
      setState(() {
        _draft.text = draft.text;
        _hasDraft = true;
      });
    } on Object {
      if (mounted) setState(() => _error = l.dashAiFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final ai = AiSupportScope.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: tokens.inkMuted);
    return SectionCard(
      key: const Key('aiSupportCard'),
      title: l.dashAiTitle,
      icon: Icons.auto_awesome_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.dashAiRules, style: muted),
          const SizedBox(height: BinaaSpacing.sm),
          if (!ai.available)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: StatusChip(
                l.dashAiOff,
                key: const Key('aiOff'),
                tone: ChipTone.neutral,
                icon: Icons.block_outlined,
              ),
            )
          else ...[
            Text(l.dashAiPrivacy, key: const Key('aiPrivacy'), style: muted),
            const SizedBox(height: BinaaSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.tonalIcon(
                key: const Key('aiDraftSummary'),
                icon: const Icon(Icons.auto_awesome_outlined),
                label: Text(l.dashAiDraftSummary),
                onPressed: _busy ? null : () => _ask(ai),
              ),
            ),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: BinaaSpacing.sm),
              child: Text(_error!, style: TextStyle(color: tokens.error)),
            ),
          if (_hasDraft) ...[
            const SizedBox(height: BinaaSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: StatusChip(
                l.dashAiDraftLabel,
                key: const Key('aiDraftLabel'),
                tone: ChipTone.attention,
                icon: Icons.auto_awesome_outlined,
              ),
            ),
            const SizedBox(height: BinaaSpacing.xs),
            TextField(
              key: const Key('aiDraftText'),
              controller: _draft,
              minLines: 3,
              maxLines: 8,
            ),
            const SizedBox(height: BinaaSpacing.xs),
            Text(l.dashAiDraftNote, style: muted),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: const Key('aiDiscard'),
                onPressed: () => setState(() {
                  _draft.clear();
                  _hasDraft = false;
                }),
                child: Text(l.dashAiDiscard),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
