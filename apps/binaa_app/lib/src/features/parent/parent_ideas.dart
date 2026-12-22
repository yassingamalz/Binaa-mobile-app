/// P07 – Ideas to play together / أفكار للعب معًا (BK-128, FR-PA-10).
///
/// Short activities away from the screen that a family can do with things
/// from home, one of them as the idea of the day on P01. The texts are the
/// off-screen tasks of the bundled content (folder
/// `offscreen-tasks/` of each language, D17), never code. General ideas: not the child's
/// plan (FR-PA-09), nothing about the child's results, nothing recorded.
/// Drafts until the clinical owner reviews them
/// **[Assumption – pending D6]**.
library;

import 'dart:convert';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../child/skill_world.dart';
import '../../common/illustrations.dart';
import '../../data/local_results.dart' show clockProvider;
import '../../play/activity_catalog.dart'
    show bundledContentFilesProvider, contentReaderProvider;
import '../common/adult_widgets.dart';
import 'parent_general_guidance.dart';
import 'parent_widgets.dart';

/// One idea in one language.
@immutable
class HomeIdea {
  const HomeIdea({
    required this.id,
    required this.domain,
    required this.title,
    required this.task,
    required this.whatItTrains,
    required this.howToHelp,
    required this.howLong,
    required this.ifFrustrated,
  });

  final String id;
  final String domain;
  final String title;
  final String task;
  final String whatItTrains;
  final String howToHelp;
  final String howLong;
  final String ifFrustrated;
}

const String _folder = 'shared/offscreen-tasks/';

/// Every idea of the bundle in the given language, by ID. An idea without
/// texts in the language is left out.
final homeIdeasProvider = FutureProvider.family<List<HomeIdea>, String>((
  ref,
  languageCode,
) async {
  final read = ref.watch(contentReaderProvider);
  final files = await ref.watch(bundledContentFilesProvider.future);
  final ids = [
    for (final f in files)
      if (f.startsWith(_folder) && f.endsWith('.json'))
        f.substring(_folder.length, f.length - '.json'.length),
  ]..sort();
  final out = <HomeIdea>[];
  for (final id in ids) {
    try {
      final shared =
          jsonDecode(await read('$_folder$id.json')) as Map<String, Object?>;
      final t = jsonDecode(
        await read('$languageCode/offscreen-tasks/$id.json'),
      ) as Map<String, Object?>;
      out.add(
        HomeIdea(
          id: id,
          domain: shared['domain']! as String,
          title: t['title']! as String,
          task: t['task']! as String,
          whatItTrains: t['whatItTrains']! as String,
          howToHelp: t['howToHelp']! as String,
          howLong: t['howLong']! as String,
          ifFrustrated: t['ifFrustrated']! as String,
        ),
      );
    } on Object {
      // Not complete in this language: not shown.
    }
  }
  return out;
});

/// The idea of [day]: the next one every day, all in turn.
HomeIdea? ideaOfTheDay(List<HomeIdea> ideas, DateTime day) {
  if (ideas.isEmpty) return null;
  final n =
      DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  return ideas[n % ideas.length];
}

/// P01: the idea of the day, with the way to all of them.
class IdeaOfTheDayCard extends ConsumerWidget {
  const IdeaOfTheDayCard({super.key, required this.onOpenAll});

  final VoidCallback onOpenAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = Localizations.localeOf(context).languageCode;
    final ideas = ref.watch(homeIdeasProvider(code)).value ?? const [];
    final idea = ideaOfTheDay(ideas, ref.watch(clockProvider)());
    if (idea == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    return AdultCard(
      key: const Key('parentIdeaOfTheDay'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.parentIdeaToday,
            style: text.labelLarge?.copyWith(color: tokens.primaryDark),
          ),
          const SizedBox(height: BinaaSpacing.xs),
          _IdeaHead(idea: idea),
          const SizedBox(height: BinaaSpacing.sm),
          Text(
            idea.howToHelp,
            style: text.bodyLarge?.copyWith(color: tokens.ink),
          ),
          AdultLink(
            key: const Key('parentIdeasOpen'),
            label: l10n.parentIdeaMore,
            onPressed: onOpenAll,
          ),
        ],
      ),
    );
  }
}

/// Picture of the skill world, title and task.
class _IdeaHead extends StatelessWidget {
  const _IdeaHead({required this.idea});

  final HomeIdea idea;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final world = worldOfDomain(idea.domain);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (world != null) ...[
          WorldBadge(world: world),
          const SizedBox(width: BinaaSpacing.md),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                idea.title,
                style: text.titleMedium?.copyWith(
                  color: tokens.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                idea.task,
                style: text.bodyLarge?.copyWith(color: tokens.ink),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The picture of a skill world on its own colour.
class WorldBadge extends StatelessWidget {
  const WorldBadge({super.key, required this.world, this.size = 52});

  final SkillWorld world;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: BinaaIllustration(world.icon),
    ),
  );
}

/// P07.
class ParentIdeasScreen extends ConsumerWidget {
  const ParentIdeasScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final code = Localizations.localeOf(context).languageCode;
    return AdultPage.twoColumns(
      key: const Key('parentIdeasScreen'),
      title: l10n.parentIdeasTitle,
      subtitle: l10n.parentIdeasSubtitle,
      onBack: onBack,
      picture: AdultPicture.family,
      first: switch (ref.watch(homeIdeasProvider(code))) {
        AsyncData(:final value) => [
          for (final idea in value) _IdeaCard(idea: idea),
          AdultMessage(l10n.parentIdeasNote),
        ],
        AsyncError() => [
          ParentLoadError(
            onRetry: () => ref.invalidate(homeIdeasProvider(code)),
          ),
        ],
        _ => [const ParentLoading()],
      },
      second: [
        // Tips for every skill world, not only those of the plan.
        GeneralGuidanceSection(
          skillIds: [for (final w in SkillWorld.values) w.domainCode],
        ),
      ],
    );
  }
}

class _IdeaCard extends StatelessWidget {
  const _IdeaCard({required this.idea});

  final HomeIdea idea;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AdultCard(
      key: Key('parentIdea_${idea.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _IdeaHead(idea: idea),
          HowToHelpTile(
            key: Key('parentIdeaHelp_${idea.id}'),
            parts: [
              (l10n.parentGuidanceTrains, idea.whatItTrains),
              (l10n.parentGuidanceHelp, idea.howToHelp),
              (l10n.parentGuidanceDuration, idea.howLong),
              (l10n.parentGuidanceFrustrated, idea.ifFrustrated),
            ],
          ),
        ],
      ),
    );
  }
}
