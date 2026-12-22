/// Summary to keep or share (BK-088, FR-RP-03): opened from P03.
///
/// Holds only what the specialist released to the guardian (D26): per-skill
/// summaries, goal progress, recommendations and notes, in the specialist's
/// parent-facing words, with the non-diagnostic notice (FR-RA-09). No raw
/// data, accuracy or percentages (NFR-PRIV-13). The guardian copies it as
/// plain text to paste in a message or a note: no file and no extra
/// package.
library;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/gradient_button.dart';
import '../../data/local_results.dart' show clockProvider;
import '../common/adult_widgets.dart';
import 'parent_models.dart';
import 'parent_providers.dart';
import 'parent_widgets.dart';

/// The summary text of [overview] for [childName] made on [madeOn].
String parentExportText({
  required AppLocalizations l10n,
  required String languageCode,
  required String childName,
  required DateTime madeOn,
  required List<ReleasedItem> releases,
}) {
  final b = StringBuffer()
    ..writeln(l10n.parentExportHeading(childName))
    ..writeln(l10n.parentExportMade(formatDate(madeOn)));
  for (final item in releases) {
    final kind = switch (item.kind) {
      ReleaseKind.skillSummary => l10n.parentKindSkill,
      ReleaseKind.goalProgress => l10n.parentKindGoal,
      ReleaseKind.recommendation => l10n.parentKindRecommendation,
      ReleaseKind.observation => l10n.parentKindObservation,
    };
    final world = worldOfDomain(item.domainCode);
    b
      ..writeln()
      ..writeln([kind, if (world != null) world.title(l10n)].join(' · '))
      ..writeln(item.text.resolve(languageCode));
    if (item.periodFrom case final from?) {
      if (item.periodTo case final to?) {
        b.writeln(l10n.parentPeriod(formatDate(from), formatDate(to)));
      }
    }
    b.writeln(l10n.parentSharedOn(formatDate(item.releasedAt.toLocal())));
  }
  b
    ..writeln()
    ..write(l10n.parentNotDiagnosis);
  return b.toString();
}

/// The summary page.
class ParentExportScreen extends ConsumerWidget {
  const ParentExportScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final child = ref.watch(parentChildProvider);
    return AdultPage(
      key: const Key('parentExportScreen'),
      title: l10n.parentExportTitle,
      subtitle: child?.displayName,
      onBack: onBack,
      picture: AdultPicture.family,
      children: [
        if (child == null)
          AdultMessage(l10n.parentNoChildren)
        else
          ...switch (ref.watch(parentOverviewProvider(child.childRef))) {
            AsyncData(:final value) when value.releases.isEmpty => [
              AdultMessage(
                key: const Key('parentExportEmpty'),
                l10n.parentExportEmpty,
              ),
            ],
            AsyncData(:final value) => () {
              final text = parentExportText(
                l10n: l10n,
                languageCode: Localizations.localeOf(context).languageCode,
                childName: child.displayName,
                madeOn: ref.read(clockProvider)(),
                releases: [...value.progressReleases, ...value.noteReleases],
              );
              return [
                AdultMessage(l10n.parentExportHelp),
                AdultCard(
                  key: const Key('parentExportText'),
                  child: SelectableText(
                    text,
                    style: textTheme.bodyLarge?.copyWith(color: tokens.ink),
                  ),
                ),
                const SizedBox(height: BinaaSpacing.sm),
                GradientButton(
                  key: const Key('parentExportCopy'),
                  label: l10n.parentExportCopy,
                  centerLabel: true,
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.maybeOf(context);
                    await Clipboard.setData(ClipboardData(text: text));
                    messenger?.showSnackBar(
                      SnackBar(content: Text(l10n.parentExportCopied)),
                    );
                  },
                ),
              ];
            }(),
            AsyncError() => [
              ParentLoadError(
                onRetry: () =>
                    ref.invalidate(parentOverviewProvider(child.childRef)),
              ),
            ],
            _ => [const ParentLoading()],
          },
      ],
    );
  }
}
