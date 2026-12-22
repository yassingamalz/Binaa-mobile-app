/// "How did it go?" after a home activity (BK-136, decision D82, FR-PA-12):
/// ready answers, optional, without free text. The child's specialist sees
/// them in W07 beside the home activity. They can be changed or taken back
/// on the same day. The parent's words, never a measurement.
///
/// Like the "we did it" mark (FR-PA-07) an answer needs a connection: when
/// it cannot be saved, the page says so and shows the last saved answers.
library;

import 'package:binaa_core_models/binaa_core_models.dart'
    show HomeFeedbackAnswer;
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/local_results.dart' show clockProvider;
import '../auth/auth_models.dart';
import '../common/adult_widgets.dart';
import 'parent_models.dart';
import 'parent_providers.dart';

/// Name of a ready answer on the parent's side.
String feedbackLabel(AppLocalizations l10n, HomeFeedbackAnswer answer) =>
    switch (answer) {
      HomeFeedbackAnswer.liked => l10n.parentFeedbackLiked,
      HomeFeedbackAnswer.tired => l10n.parentFeedbackTired,
      HomeFeedbackAnswer.tooEasy => l10n.parentFeedbackTooEasy,
      HomeFeedbackAnswer.tooDifficult => l10n.parentFeedbackTooDifficult,
      HomeFeedbackAnswer.neededHelp => l10n.parentFeedbackNeededHelp,
    };

/// [answers] with [tapped] chosen or taken back. "Too easy" and "too
/// difficult" replace each other.
Set<HomeFeedbackAnswer> toggleAnswer(
  Set<HomeFeedbackAnswer> answers,
  HomeFeedbackAnswer tapped,
) {
  if (answers.contains(tapped)) return {...answers}..remove(tapped);
  return {
    ...answers.where(
      (a) => switch (tapped) {
        HomeFeedbackAnswer.tooEasy => a != HomeFeedbackAnswer.tooDifficult,
        HomeFeedbackAnswer.tooDifficult => a != HomeFeedbackAnswer.tooEasy,
        _ => true,
      },
    ),
    tapped,
  };
}

/// Whether the parent can say how [assignment] went: it was done today and
/// the family agreed to the use of data.
bool canSayHowItWent(
  LinkedChild child,
  ParentOverview overview,
  HomeAssignment assignment,
  DateTime today,
) => child.consentGiven != false && overview.doneOn(assignment.id, today);

/// The question and its answers for one activity done today; nothing on
/// other days.
class HowItWent extends ConsumerStatefulWidget {
  const HowItWent({
    super.key,
    required this.child,
    required this.overview,
    required this.assignment,
  });

  final LinkedChild child;
  final ParentOverview overview;
  final HomeAssignment assignment;

  @override
  ConsumerState<HowItWent> createState() => _HowItWentState();
}

class _HowItWentState extends ConsumerState<HowItWent> {
  /// Answers on their way to the server; null = show the saved ones.
  Set<HomeFeedbackAnswer>? _sending;
  bool _failed = false;

  Future<void> _tap(
    Set<HomeFeedbackAnswer> now,
    HomeFeedbackAnswer tapped,
  ) async {
    final next = toggleAnswer(now, tapped);
    final running = _sending != null;
    setState(() {
      _sending = next;
      _failed = false;
    });
    // The running call sends the newest answers when it is done.
    if (running) return;
    final repository = ref.read(parentRepositoryProvider);
    final childRef = widget.child.childRef;
    final day = dateOnly(ref.read(clockProvider)());
    try {
      Set<HomeFeedbackAnswer>? sent;
      while (sent != _sending) {
        sent = _sending;
        await repository.saveFeedback(
          childRef: childRef,
          assignmentId: widget.assignment.id,
          day: day,
          answers: sent!,
        );
        if (!mounted) return;
      }
      ref.invalidate(parentOverviewProvider(childRef));
      await ref.read(parentOverviewProvider(childRef).future);
    } on Object {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _sending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = dateOnly(ref.watch(clockProvider)());
    final assignment = widget.assignment;
    if (!canSayHowItWent(widget.child, widget.overview, assignment, today)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final chosen = _sending ?? widget.overview.feedbackOn(assignment.id, today);
    return Padding(
      key: Key('parentFeedback_${assignment.id}'),
      padding: const EdgeInsets.only(top: BinaaSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.parentFeedbackTitle,
            style: text.titleSmall?.copyWith(
              color: tokens.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            l10n.parentFeedbackHint,
            style: text.bodyMedium?.copyWith(color: tokens.inkMuted),
          ),
          const SizedBox(height: BinaaSpacing.xs),
          Wrap(
            spacing: BinaaSpacing.sm,
            children: [
              for (final a in HomeFeedbackAnswer.values)
                FilterChip(
                  key: Key('parentFeedback_${assignment.id}_${a.wire}'),
                  label: Text(feedbackLabel(l10n, a)),
                  selected: chosen.contains(a),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  labelStyle: text.bodyLarge?.copyWith(color: tokens.ink),
                  checkmarkColor: tokens.primaryDark,
                  selectedColor: tokens.surfaceTint,
                  backgroundColor: tokens.surfaceCard,
                  side: BorderSide(
                    color: chosen.contains(a) ? tokens.primary : tokens.outline,
                    width: tokens.outlineWidth,
                  ),
                  onSelected: (_) => _tap(chosen, a),
                ),
            ],
          ),
          if (_failed)
            Padding(
              padding: const EdgeInsets.only(top: BinaaSpacing.sm),
              child: AdultMessage(l10n.parentFeedbackFailed, error: true),
            ),
        ],
      ),
    );
  }
}
