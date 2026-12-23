import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../play/activity_catalog.dart';
import 'child_widgets.dart';
import 'skill_world.dart';
import 'world_topics.dart';

/// Size and rows of the topic tiles: the largest tiles that all fit in
/// [room], so nothing scrolls and nothing is hidden (BK-143).
class TopicTilesLayout {
  factory TopicTilesLayout(int count, Size room, double f) {
    final gap = BinaaChildSizes.tileGap * f;
    var best = TopicTilesLayout._(1, 1, Size.zero, gap);
    for (var perRow = 1; perRow <= count; perRow++) {
      final rows = (count / perRow).ceil();
      final fullHeight = math.max(0.0, (room.height - (rows - 1) * gap) / rows);
      final width = [
        maxWidth * f,
        fullHeight * _widest,
        math.max(0.0, (room.width - (perRow - 1) * gap) / perRow),
      ].reduce(math.min);
      final tile = Size(width, math.min(fullHeight, width / _narrowest));
      if (tile.width * tile.height > best.tile.width * best.tile.height) {
        best = TopicTilesLayout._(perRow, rows, tile, gap);
      }
    }
    return best;
  }

  const TopicTilesLayout._(this.perRow, this.rows, this.tile, this.gap);

  /// Widest tile, before `f`.
  static const double maxWidth = 200;

  /// Width of a tile for a height of 1: at least and at most.
  static const double _narrowest = 1.1;
  static const double _widest = 1.4;

  final int perRow;
  final int rows;
  final Size tile;
  final double gap;

  double get height => rows * tile.height + (rows - 1) * gap;
}

/// The topics of a world with many games (BK-143): large tiles with two
/// pictures of the topic's own games and its name, all visible at once. The
/// colours are those of the world, as on its cards. No numbers, no locks.
class TopicTiles extends StatelessWidget {
  const TopicTiles({
    super.key,
    required this.groups,
    required this.world,
    required this.layout,
    required this.f,
    required this.onOpen,
  });

  final List<TopicGames> groups;
  final SkillWorld world;
  final TopicTilesLayout layout;
  final double f;
  final ValueChanged<WorldTopic> onOpen;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < groups.length; i += layout.perRow) ...[
        if (i > 0) SizedBox(height: layout.gap),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final (k, group)
                in groups.skip(i).take(layout.perRow).indexed) ...[
              if (k > 0) SizedBox(width: layout.gap),
              SizedBox.fromSize(
                size: layout.tile,
                child: _TopicTile(
                  group: group,
                  world: world,
                  f: f,
                  onTap: () => onOpen(group.topic),
                ),
              ),
            ],
          ],
        ),
      ],
    ],
  );
}

class _TopicTile extends StatelessWidget {
  const _TopicTile({
    required this.group,
    required this.world,
    required this.f,
    required this.onTap,
  });

  final TopicGames group;
  final SkillWorld world;
  final double f;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final standard = tokens.mode == BinaaThemeMode.standard;
    final title = group.topic.title(AppLocalizations.of(context));
    final radius = BorderRadius.circular(BinaaChildSizes.tileRadius * f);
    return Semantics(
      button: true,
      label: title,
      excludeSemantics: true,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: tokens.cardShadow,
        ),
        child: Material(
          color: switch (tokens.mode) {
            BinaaThemeMode.standard => world.colors.background,
            BinaaThemeMode.lowStimulation => world.colors.calmBackground,
            BinaaThemeMode.highContrast => tokens.surfaceCard,
          },
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: standard
                ? BorderSide(color: tokens.surfaceCard, width: 3 * f)
                : BorderSide(color: tokens.outline, width: tokens.outlineWidth),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: Key('topic_${group.topic.name}'),
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.fromLTRB(10 * f, 8 * f, 10 * f, 6 * f),
              child: Column(
                children: [
                  Expanded(child: _Pictures(items: topicPictures(group))),
                  SizedBox(height: 4 * f),
                  TileLabel(
                    title,
                    fontSize: BinaaChildTypeScale.tileLabel * f,
                    color: standard ? tokens.primaryDark : tokens.ink,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The pictures of a tile side by side, as large as the tile allows.
class _Pictures extends StatelessWidget {
  const _Pictures({required this.items});

  final List<ContentItem> items;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final gap = box.maxWidth * 0.05;
      final side = math.max(
        0.0,
        math.min(
          box.maxHeight,
          (box.maxWidth - gap * (items.length - 1)) / items.length,
        ),
      );
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        // Content pictures are not mirrored in RTL (catalog §2.8).
        textDirection: TextDirection.ltr,
        children: [
          for (final (i, item) in items.indexed) ...[
            if (i > 0) SizedBox(width: gap),
            ItemPicture(
              key: Key('topicItem_$i'),
              item: item,
              size: side,
              assetRoot: contentAssetRoot,
            ),
          ],
        ],
      );
    },
  );
}
