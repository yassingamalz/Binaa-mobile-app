/// One row of skill worlds to choose from (P07 ideas, P08 games; BK-135,
/// BK-136): the picture and the name of each world, "all" first and, when
/// asked for, the favourites. The row scrolls sideways, so it stays one
/// line on a small phone and with large text.
library;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../child/skill_world.dart';
import '../../common/illustrations.dart';

/// What the list shows: every world, the favourites or one world.
@immutable
class WorldChoice {
  const WorldChoice.all() : world = null, favourites = false;
  const WorldChoice.favourites() : world = null, favourites = true;
  const WorldChoice.world(SkillWorld this.world) : favourites = false;

  final SkillWorld? world;
  final bool favourites;

  bool get isAll => world == null && !favourites;

  @override
  bool operator ==(Object other) =>
      other is WorldChoice &&
      other.world == world &&
      other.favourites == favourites;

  @override
  int get hashCode => Object.hash(world, favourites);
}

class WorldFilterRow extends StatelessWidget {
  const WorldFilterRow({
    super.key,
    required this.worlds,
    required this.choice,
    required this.onChoose,
    this.withFavourites = false,
  });

  /// The worlds that have something to show.
  final Iterable<SkillWorld> worlds;
  final WorldChoice choice;
  final ValueChanged<WorldChoice> onChoose;
  final bool withFavourites;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);

    Widget chip(String key, String label, Widget picture, WorldChoice value) {
      final selected = value == choice;
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: BinaaSpacing.sm),
        child: ChoiceChip(
          key: Key('parentFilter_$key'),
          avatar: ExcludeSemantics(child: picture),
          label: Text(label),
          selected: selected,
          // The outline and the bold name mark the choice; a check would
          // cover the picture.
          showCheckmark: false,
          materialTapTargetSize: MaterialTapTargetSize.padded,
          labelStyle: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: tokens.ink,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
          selectedColor: tokens.surfaceTint,
          backgroundColor: tokens.surfaceCard,
          side: BorderSide(
            color: selected ? tokens.primary : tokens.outline,
            width: tokens.outlineWidth,
          ),
          onSelected: (_) => onChoose(value),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: BinaaSpacing.md),
      child: Semantics(
        container: true,
        label: l10n.parentIdeasFilterLabel,
        child: SingleChildScrollView(
          key: const Key('parentWorldFilter'),
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              chip(
                'all',
                l10n.parentIdeasAll,
                Icon(Icons.apps_rounded, color: tokens.primaryDark),
                const WorldChoice.all(),
              ),
              if (withFavourites)
                chip(
                  'favourites',
                  l10n.parentIdeasFavourites,
                  Icon(Icons.favorite_rounded, color: tokens.primaryDark),
                  const WorldChoice.favourites(),
                ),
              for (final w in SkillWorld.values)
                if (worlds.contains(w))
                  chip(
                    w.name,
                    w.title(l10n),
                    BinaaIllustration(w.icon),
                    WorldChoice.world(w),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
