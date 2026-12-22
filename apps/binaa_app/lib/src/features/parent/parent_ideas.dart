/// P07 – Ideas to play together / أفكار للعب معًا (BK-128, FR-PA-10).
///
/// Short activities away from the screen that a family can do with things
/// from home, one of them as the idea of the day on P01. The parent can
/// choose a skill world and keep favourites on the device (BK-135). The texts are the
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
import '../../common/secondary_button.dart';
import '../../data/local_results.dart' show clockProvider;
import '../../play/activity_catalog.dart'
    show bundledContentFilesProvider, contentReaderProvider;
import '../common/adult_widgets.dart';
import 'parent_device_store.dart';
import 'parent_general_guidance.dart';
import 'parent_widgets.dart';
import 'parent_world_filter.dart';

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

/// The ideas of each domain, in the order of the skill worlds.
List<List<HomeIdea>> _byWorld(List<HomeIdea> ideas) {
  final groups = <String, List<HomeIdea>>{
    for (final w in SkillWorld.values) w.domainCode: [],
  };
  for (final i in ideas) {
    groups.putIfAbsent(i.domain, () => []).add(i);
  }
  return [...groups.values.where((g) => g.isNotEmpty)];
}

/// One idea of each world, then the next of each: the list "all" is varied
/// from the first lines.
List<HomeIdea> mixedIdeas(List<HomeIdea> ideas) {
  final groups = _byWorld(ideas);
  return [
    for (var i = 0; groups.any((g) => i < g.length); i++)
      for (final g in groups)
        if (i < g.length) g[i],
  ];
}

/// The idea of [day]: another world every day, and in each world the next
/// idea when its turn comes again, so that all come round (BK-135). The
/// same day always gives the same idea.
HomeIdea? ideaOfTheDay(List<HomeIdea> ideas, DateTime day) {
  if (ideas.isEmpty) return null;
  final n =
      DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  final groups = _byWorld(ideas);
  final group = groups[n % groups.length];
  return group[(n ~/ groups.length) % group.length];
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
class ParentIdeasScreen extends ConsumerStatefulWidget {
  const ParentIdeasScreen({super.key, required this.onBack, this.onOpenGames});

  final VoidCallback onBack;

  /// P08, what each game is for (BK-136); no tile when null.
  final VoidCallback? onOpenGames;

  @override
  ConsumerState<ParentIdeasScreen> createState() => _ParentIdeasScreenState();
}

class _ParentIdeasScreenState extends ConsumerState<ParentIdeasScreen> {
  /// Ideas shown at first and added by "more ideas": the tips below stay
  /// within reach.
  static const int _step = 9;

  WorldChoice _choice = const WorldChoice.all();
  int _shown = _step;

  void _choose(WorldChoice choice) => setState(() {
    _choice = choice;
    _shown = _step;
  });

  List<Widget> _ideas(AppLocalizations l10n, List<HomeIdea> all) {
    final favourites = ref.watch(favouriteIdeasProvider);
    final world = _choice.world;
    final list = [
      for (final i in mixedIdeas(all))
        if (_choice.isAll ||
            (_choice.favourites && favourites.contains(i.id)) ||
            (world != null && worldOfDomain(i.domain) == world))
          i,
    ];
    return [
      WorldFilterRow(
        worlds: {for (final i in all) ?worldOfDomain(i.domain)},
        withFavourites: true,
        choice: _choice,
        onChoose: _choose,
      ),
      if (list.isEmpty && _choice.favourites)
        AdultMessage(
          key: const Key('parentNoFavourites'),
          l10n.parentIdeasNoFavourites,
        ),
      for (final idea in list.take(_shown)) _IdeaCard(idea: idea),
      if (list.length > _shown)
        Padding(
          padding: const EdgeInsets.only(bottom: BinaaSpacing.md),
          child: SecondaryButton(
            key: const Key('parentIdeasShowMore'),
            label: l10n.parentIdeasShowMore,
            icon: Icons.expand_more_rounded,
            centerLabel: true,
            onPressed: () => setState(() => _shown += _step),
          ),
        ),
      AdultMessage(l10n.parentIdeasNote),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final code = Localizations.localeOf(context).languageCode;
    final world = _choice.world;
    return AdultPage.twoColumns(
      key: const Key('parentIdeasScreen'),
      title: l10n.parentIdeasTitle,
      subtitle: l10n.parentIdeasSubtitle,
      onBack: widget.onBack,
      picture: AdultPicture.family,
      first: switch (ref.watch(homeIdeasProvider(code))) {
        AsyncData(:final value) => _ideas(l10n, value),
        AsyncError() => [
          ParentLoadError(
            onRetry: () => ref.invalidate(homeIdeasProvider(code)),
          ),
        ],
        _ => [const ParentLoading()],
      },
      second: [
        if (widget.onOpenGames case final open?) ParentGamesTile(onTap: open),
        // Tips for every skill world, not only those of the plan; for the
        // chosen world only when there is one.
        GeneralGuidanceSection(
          skillIds: [
            for (final w in SkillWorld.values)
              if (world == null || w == world) w.domainCode,
          ],
        ),
      ],
    );
  }
}

/// The way to P08 (BK-136), from P02 and P07.
class ParentGamesTile extends StatelessWidget {
  const ParentGamesTile({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ParentNavTile(
      key: const Key('parentGamesOpen'),
      icon: Icons.extension_outlined,
      title: l10n.parentGamesTile,
      hint: l10n.parentGamesTileHint,
      onTap: onTap,
    );
  }
}

class _IdeaCard extends ConsumerWidget {
  const _IdeaCard({required this.idea});

  final HomeIdea idea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final kept = ref.watch(
      favouriteIdeasProvider.select((f) => f.contains(idea.id)),
    );
    return AdultCard(
      key: Key('parentIdea_${idea.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _IdeaHead(idea: idea)),
              IconButton(
                key: Key('parentIdeaKeep_${idea.id}'),
                tooltip: kept
                    ? l10n.parentIdeaUnkeep(idea.title)
                    : l10n.parentIdeaKeep(idea.title),
                isSelected: kept,
                constraints: const BoxConstraints(
                  minWidth: BinaaSizes.minTouchTarget,
                  minHeight: BinaaSizes.minTouchTarget,
                ),
                color: tokens.primaryDark,
                icon: const Icon(Icons.favorite_border_rounded),
                selectedIcon: const Icon(Icons.favorite_rounded),
                onPressed: () =>
                    ref.read(favouriteIdeasProvider.notifier).toggle(idea.id),
              ),
            ],
          ),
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
