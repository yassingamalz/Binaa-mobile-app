/// General "how to help at home" guidance in P02 (BK-090, FR-PA-10).
///
/// Beyond the guidance of each assignment (FR-AS-06), the guardian sees
/// general tips for the skill domains of the child's home assignments. The
/// texts come from the bundled content (`content/<locale>/parent-guidance/`,
/// one guide per domain, D17), never from code. They are general advice,
/// never about this child's results and never a diagnosis (NFR-SAFE-05).
/// The guides are demo drafts until the clinical owner reviews them
/// **[Assumption – pending D6]**.
library;

import 'dart:convert';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../play/activity_catalog.dart' show contentReaderProvider;
import '../common/adult_widgets.dart';

/// One general guide of one domain in one language.
@immutable
class GeneralGuide {
  const GeneralGuide({
    required this.guideId,
    required this.domain,
    required this.title,
    required this.intro,
    required this.tips,
    this.games = const {},
  });

  final String guideId;
  final String domain;
  final String title;
  final String intro;
  final List<String> tips;

  /// Per skill ID (`COG.MEM`): what its games train and how to help
  /// (BK-136, P08).
  final Map<String, GameHelp> games;
}

/// What a game trains and how to help, in one language.
typedef GameHelp = ({String whatItTrains, String howToHelp});

Map<String, GameHelp> _games(Object? json) => {
  if (json is Map)
    for (final e in json.entries)
      if (e.value case {
        'whatItTrains': final String trains,
        'howToHelp': final String help,
      })
        '${e.key}': (whatItTrains: trains, howToHelp: help),
};

/// The guides for a set of domains in one language.
typedef GuideRequest = ({String domains, String languageCode});

/// Loads the guide `PG-<domain>` of each domain in [GuideRequest.domains]
/// (comma separated, in order). A domain without a guide, or a guide
/// without texts in the language, is skipped; Arabic is the fallback text
/// (the center's language).
final generalGuidanceProvider =
    FutureProvider.family<List<GeneralGuide>, GuideRequest>((
      ref,
      request,
    ) async {
      final read = ref.watch(contentReaderProvider);
      final out = <GeneralGuide>[];
      for (final domain in request.domains.split(',')) {
        if (domain.isEmpty) continue;
        final id = 'PG-$domain';
        try {
          final shared = jsonDecode(
            await read('shared/parent-guidance/$id.json'),
          ) as Map<String, Object?>;
          final locales = [
            for (final l in (shared['locales'] as List?) ?? const []) '$l',
          ];
          final code = locales.contains(request.languageCode)
              ? request.languageCode
              : 'ar';
          final texts = jsonDecode(
            await read('$code/parent-guidance/$id.json'),
          ) as Map<String, Object?>;
          out.add(
            GeneralGuide(
              guideId: id,
              domain: domain,
              title: texts['title']! as String,
              intro: texts['intro']! as String,
              tips: [for (final t in texts['tips']! as List) '$t'],
              games: _games(texts['games']),
            ),
          );
        } on Object {
          // No guide for this domain in the bundle: nothing to show.
        }
      }
      return out;
    });

/// Domain codes (`COG` of `COG.MEM`) of [skillIds], in first-seen order.
String guideDomains(Iterable<String?> skillIds) {
  final seen = <String>[];
  for (final s in skillIds) {
    if (s == null || s.isEmpty) continue;
    final d = s.split('.').first;
    if (!seen.contains(d)) seen.add(d);
  }
  return seen.join(',');
}

/// "How to help at home": one closed tile per guide, after the
/// assignments of P02.
class GeneralGuidanceSection extends ConsumerWidget {
  const GeneralGuidanceSection({super.key, required this.skillIds});

  /// Skills of the child's home assignments.
  final List<String?> skillIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final domains = guideDomains(skillIds);
    if (domains.isEmpty) return const SizedBox.shrink();
    final code = Localizations.localeOf(context).languageCode;
    final guides = ref.watch(
      generalGuidanceProvider((domains: domains, languageCode: code)),
    );
    final list = guides.value ?? const <GeneralGuide>[];
    if (list.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    return AdultCard(
      key: const Key('parentGeneralGuidance'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.parentGeneralGuidanceTitle,
            style: text.titleMedium?.copyWith(
              color: tokens.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: BinaaSpacing.xs),
          Text(
            l10n.parentGeneralGuidanceIntro,
            style: text.bodyMedium?.copyWith(color: tokens.inkMuted),
          ),
          for (final g in list)
            Theme(
              data: Theme.of(context)
                  .copyWith(dividerColor: tokens.surfaceCard),
              child: ExpansionTile(
                key: Key('parentGuide_${g.guideId}'),
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: BinaaSpacing.sm),
                leading: Icon(
                  Icons.tips_and_updates_outlined,
                  color: tokens.primaryDark,
                ),
                title: Text(
                  g.title,
                  style: text.titleSmall?.copyWith(
                    color: tokens.primaryDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    g.intro,
                    style: text.bodyLarge?.copyWith(color: tokens.ink),
                  ),
                  const SizedBox(height: BinaaSpacing.xs),
                  for (final tip in g.tips)
                    Padding(
                      padding: const EdgeInsets.only(top: BinaaSpacing.xs),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                              end: BinaaSpacing.sm,
                              top: BinaaSpacing.xs,
                            ),
                            child: Icon(
                              Icons.check_circle_outline_rounded,
                              size: 18,
                              color: tokens.primaryDark,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              tip,
                              style: text.bodyLarge?.copyWith(
                                color: tokens.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: BinaaSpacing.xs),
          Text(
            l10n.parentGeneralGuidanceNote,
            style: text.bodySmall?.copyWith(color: tokens.inkMuted),
          ),
        ],
      ),
    );
  }
}
