import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import 'common.dart';

String parentAnswerLabel(AppLocalizations l, HomeFeedbackAnswer answer) =>
    switch (answer) {
      HomeFeedbackAnswer.liked => l.dashFeedbackLiked,
      HomeFeedbackAnswer.tired => l.dashFeedbackTired,
      HomeFeedbackAnswer.tooEasy => l.dashFeedbackTooEasy,
      HomeFeedbackAnswer.tooDifficult => l.dashFeedbackTooDifficult,
      HomeFeedbackAnswer.neededHelp => l.dashFeedbackNeededHelp,
    };

/// W07, under a home activity: the ready answers the parent chose after it
/// (D82, BK-136), day by day. No totals and no score: the family's words,
/// not a measurement.
class ParentSaid extends StatefulWidget {
  const ParentSaid({super.key, required this.adherence});

  final HomeAdherence adherence;

  @override
  State<ParentSaid> createState() => _ParentSaidState();
}

class _ParentSaidState extends State<ParentSaid> {
  static const int _first = 5;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final feedback = widget.adherence.feedback;
    return Padding(
      key: Key('parentSaid_${widget.adherence.assignment.id}'),
      padding: const EdgeInsets.only(top: BinaaSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.dashFeedbackTitle,
            style: text.labelLarge?.copyWith(color: tokens.ink),
          ),
          Text(
            l.dashFeedbackHelp,
            style: text.bodySmall?.copyWith(color: tokens.inkMuted),
          ),
          for (final f in _all ? feedback : feedback.take(_first))
            Padding(
              padding: const EdgeInsets.only(top: BinaaSpacing.xxs),
              child: Text(
                '${formatDay(context, f.day)} · '
                '${[for (final a in HomeFeedbackAnswer.values)
                  if (f.answers.contains(a)) parentAnswerLabel(l, a)].join(' · ')}',
                style: text.bodyMedium?.copyWith(color: tokens.ink),
              ),
            ),
          if (!_all && feedback.length > _first)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const Key('parentSaidAll'),
                onPressed: () => setState(() => _all = true),
                child: Text(l.dashFeedbackAll),
              ),
            ),
        ],
      ),
    );
  }
}
