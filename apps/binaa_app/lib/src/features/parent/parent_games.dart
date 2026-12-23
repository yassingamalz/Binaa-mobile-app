/// P08 – What each game is for / فائدة كل لعبة (BK-136, FR-PA-10).
///
/// The games of the app by skill world, each with what it trains and how to
/// help. The text comes from the general guide of the domain
/// (`content/<locale>/parent-guidance/`, key `games`), found by the game's
/// primary skill: a new game or engine has its explanation without new
/// texts. General advice: nothing about this child, no codes, no promise of
/// a result. Drafts until the clinical owner reviews them
/// **[Assumption – pending D6]**.
library;

import 'package:binaa_core_models/binaa_core_models.dart' show ContentLocale;
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../child/skill_world.dart';
import '../../child/world_activities.dart';
import '../../play/activity_catalog.dart';
import '../common/adult_widgets.dart';
import 'parent_general_guidance.dart';
import 'parent_ideas.dart' show WorldBadge;
import 'parent_providers.dart';
import 'parent_widgets.dart';
import 'parent_world_filter.dart';

/// The explanation of a game that trains [skillId], or null when no guide
/// knows the skill. A sub-skill (`COG.MEM.01`) has the text of its skill.
GameHelp? helpForSkill(Iterable<GeneralGuide> guides, String skillId) {
  final skill = skillId.split('.').take(2).join('.');
  for (final g in guides) {
    if (g.games[skill] case final help?) return help;
  }
  return null;
}

/// Every game a family can meet: those of the app, and those of the plan of
/// the child shown.
final parentGamesProvider = FutureProvider.autoDispose<List<LoadedActivity>>((
  ref,
) async {
  final offered = ref.watch(offeredHereProvider);
  final child = ref.watch(parentChildProvider);
  final plan = child == null
      ? null
      : ref.watch(parentOverviewProvider(child.childRef)).value;
  final ids = {
    ...demoActivityIds,
    for (final a in plan?.assignments ?? const []) ?a.activityId as String?,
  };
  final loaded = await Future.wait([
    for (final id in ids) firstActivityResult(ref, id),
  ]);
  return [
    for (final a in loaded)
      if (a != null && offered(a)) a,
  ];
});

class ParentGamesScreen extends ConsumerStatefulWidget {
  const ParentGamesScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<ParentGamesScreen> createState() => _ParentGamesScreenState();
}

class _ParentGamesScreenState extends ConsumerState<ParentGamesScreen> {
  WorldChoice _choice = const WorldChoice.all();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final code = Localizations.localeOf(context).languageCode;
    final guides =
        ref
            .watch(
              generalGuidanceProvider((
                domains: guideDomains(
                  SkillWorld.values.map((w) => w.domainCode),
                ),
                languageCode: code,
              )),
            )
            .value ??
        const <GeneralGuide>[];
    final games = ref.watch(parentGamesProvider).value;
    final byWorld = <SkillWorld, List<LoadedActivity>>{
      for (final w in SkillWorld.values)
        w: [
          for (final a in games ?? const <LoadedActivity>[])
            if (worldOfDomain(a.config.domain.value) == w) a,
        ],
    }..removeWhere((_, list) => list.isEmpty);
    final shown = [
      for (final e in byWorld.entries)
        if (_choice.isAll || _choice.world == e.key)
          _WorldGames(world: e.key, games: e.value, guides: guides),
    ];
    // Two columns of whole worlds on wide screens, in reading order.
    final half = AdultPage.isWide(context)
        ? (shown.length + 1) ~/ 2
        : shown.length;
    return AdultPage.twoColumns(
      key: const Key('parentGamesScreen'),
      title: l10n.parentGamesTitle,
      subtitle: l10n.parentGamesSubtitle,
      onBack: widget.onBack,
      picture: childPictureOf(ref, ref.watch(parentChildProvider)?.childRef),
      first: games == null
          ? const [ParentLoading()]
          : [
              WorldFilterRow(
                worlds: byWorld.keys,
                choice: _choice,
                onChoose: (c) => setState(() => _choice = c),
              ),
              ...shown.take(half),
            ],
      second: [...shown.skip(half), AdultMessage(l10n.parentGamesNote)],
    );
  }
}

/// The games of one world; variants with the same name once.
class _WorldGames extends StatelessWidget {
  const _WorldGames({
    required this.world,
    required this.games,
    required this.guides,
  });

  final SkillWorld world;
  final List<LoadedActivity> games;
  final List<GeneralGuide> guides;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).languageCode == 'en'
        ? ContentLocale.en
        : ContentLocale.ar;
    final seen = <(String, String)>{};
    final rows = [
      for (final a in games)
        if (seen.add((
          activityCardTitle(a, locale, l10n),
          a.config.targetSkills.primary.value,
        )))
          (
            id: a.config.activityId.value,
            title: activityCardTitle(a, locale, l10n),
            help: helpForSkill(guides, a.config.targetSkills.primary.value),
          ),
    ];
    return AdultCard(
      key: Key('parentGames_${world.name}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              WorldBadge(world: world),
              const SizedBox(width: BinaaSpacing.md),
              Expanded(
                child: Text(
                  world.title(l10n),
                  style: text.titleMedium?.copyWith(
                    color: tokens.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          for (final row in rows)
            Theme(
              data: Theme.of(context)
                  .copyWith(dividerColor: tokens.surfaceCard),
              child: ExpansionTile(
                key: Key('parentGame_${row.id}'),
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: BinaaSpacing.sm),
                title: Text(
                  row.title,
                  style: text.titleSmall?.copyWith(color: tokens.primaryDark),
                ),
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (title, body) in [
                    (l10n.parentGuidanceTrains, row.help?.whatItTrains),
                    (l10n.parentGuidanceHelp, row.help?.howToHelp),
                  ])
                    if (body != null) ...[
                      Text(
                        title,
                        style: text.titleSmall?.copyWith(
                          color: tokens.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: BinaaSpacing.sm),
                        child: Text(
                          body,
                          style: text.bodyLarge?.copyWith(color: tokens.ink),
                        ),
                      ),
                    ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
