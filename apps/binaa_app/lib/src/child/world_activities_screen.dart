import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../common/fading_edges.dart';
import '../choice/child_gender.dart';
import '../common/gradient_button.dart';
import '../common/illustrations.dart';
import '../common/portrait_backdrop.dart' show PortraitBackButton;
import '../play/activity_catalog.dart';
import 'path_card_picture.dart';
import 'skill_world.dart';
import 'topic_tiles.dart';
import 'world_activities.dart';
import 'world_topics.dart';

/// One skill world opened from the skills world C02 (BK-064, FR-CM-03):
/// the child's assigned activities of the world's domain as cards like
/// the today's-activities reference C03_01 (white rounded card, picture,
/// title, purple «العب» pill). Inside the child shell, rail B (D68).
///
/// - The picture of a card is drawn from the activity's own content set,
///   the way the engines draw it (no new image assets).
/// - Nothing about results, scores or times (D23, CLAUDE.md §10); only a
///   light check on a card the child already finished today (user
///   decision 2026-12-19): the card stays playable, no score, no penalty.
/// - A world with no assigned activity shows a calm empty state, never
///   locked items (FR-CM-03, D27).
/// - A world with many games ([topicsAbove], BK-143) first shows its topics
///   as large tiles; a tile opens the cards of that topic ([topic]), and
///   back returns to the tiles. Never with a specialist's plan.
///
/// D61: text, buttons and the back button have fixed sizes
/// ([BinaaFixedSizes.factor], as C02); the cards take the room left: one row
/// on phones, two on tablets for more than four games, more scroll sideways.
class WorldActivitiesScreen extends ConsumerWidget {
  const WorldActivitiesScreen({
    super.key,
    required this.world,
    required this.compact,
    this.topic,
    required this.onBack,
    required this.onOpenTopic,
    required this.onPlay,
  });

  final SkillWorld world;

  /// The topic opened in a world with many games; without effect in a
  /// world that has no topics (any more).
  final WorldTopic? topic;

  /// Phone layout (short side < 600).
  final bool compact;

  /// Back to the skills world C02.
  final VoidCallback onBack;

  /// Opens a topic of the world, or its topic tiles (null).
  final ValueChanged<WorldTopic?> onOpenTopic;

  /// Opens the activity player C05 for an activity id, chosen in a topic of
  /// the world or in the world itself (null).
  final void Function(String activityId, WorldTopic? topic) onPlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = BinaaTokens.of(context);
    final f = BinaaFixedSizes.factor(MediaQuery.sizeOf(context));
    final activities = ref.watch(worldActivitiesProvider(world));
    // No check while the results load or cannot be read.
    final playedToday = ref.watch(playedTodayProvider).value ?? const {};

    final topics = ref.watch(topicsAllowedProvider)
        ? topicsOf(activities.value ?? const [])
        : const <TopicGames>[];
    final open = topics.where((t) => t.topic == topic).firstOrNull;

    return LayoutBuilder(
      key: const Key('worldActivitiesScreen'),
      builder: (context, constraints) {
        final m = _WorldSizes(
          f,
          constraints.biggest,
          compact: compact,
          cards: (open?.games ?? activities.value)?.length ?? 0,
          topics: open == null ? topics.length : 0,
          scaler: MediaQuery.textScalerOf(context),
        );
        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: m.padSide,
            vertical: m.padVertical,
          ),
          // Header and cards as one group in the middle (as C02): on
          // tablets it stays clear of the corner waves.
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(
                world: world,
                title: (open?.topic.title ?? world.title)(
                  AppLocalizations.of(context),
                ),
                m: m,
                // One step at a time: games, topics, worlds.
                onBack: open == null ? onBack : () => onOpenTopic(null),
              ),
              SizedBox(height: m.gapHeader),
              SizedBox(
                height: m.listHeight,
                child: switch (activities) {
                  AsyncData(:final value) when value.isEmpty => _EmptyWorld(
                    world: world,
                    m: m,
                    onBack: onBack,
                  ),
                  AsyncData() when m.topicTiles != null => TopicTiles(
                    key: const Key('worldTopics'),
                    groups: topics,
                    world: world,
                    layout: m.topicTiles!,
                    f: f,
                    onOpen: onOpenTopic,
                  ),
                  AsyncData(:final value) => _CardRow(
                    activities: open?.games ?? value,
                    playedToday: playedToday,
                    world: world,
                    m: m,
                    onPlay: (id) => onPlay(id, open?.topic),
                  ),
                  // The provider leaves out activities that fail; an error
                  // here is unexpected: show the calm empty state.
                  AsyncError() => _EmptyWorld(
                    world: world,
                    m: m,
                    onBack: onBack,
                  ),
                  _ => Center(
                    child: SizedBox.square(
                      dimension: 40 * f,
                      child: CircularProgressIndicator(
                        key: const Key('worldActivitiesLoading'),
                        color: tokens.primary,
                      ),
                    ),
                  ),
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Sizes of the world screen (D61). [f] is 1 on the 393-dp phone and 1.5
/// on tablets.
class _WorldSizes {
  _WorldSizes(
    this.f,
    Size content, {
    required this.compact,
    required int cards,
    required int topics,
    required TextScaler scaler,
  }) {
    headerHeight = math.max(backButton, scaler.scale(titleFont) * 1.4);
    titleBox = scaler.scale(cardTitleFont) * 1.25 * 2;
    final width = content.width - 2 * padSide;
    final height = content.height - 2 * padVertical - headerHeight - gapHeader;
    // Many games on a tablet: two rows, so the child sees more of them at
    // once (BK-131). A phone keeps one row of large cards. The rows leave
    // some height free, so the centred title stays below the corner waves.
    final half = (height - gap - 2 * 16 * f) / 2;
    rows = cards > 4 && half >= minHalfCard * f ? 2 : 1;
    final rowHeight = rows == 2 ? half : height;
    final columns = (cards / rows).ceil();
    // Three cards side by side when the room allows; a card is about as
    // tall as the reference card (0.75 : 1), never taller than the room; in
    // two rows it is wider, so the titles keep their two lines.
    final widest = math.max(
      1.0,
      math.min(
        BinaaChildSizes.activityCardMaxWidth * f,
        math.min(rowHeight * (rows == 2 ? 0.95 : 0.8), (width - 2 * gap) / 3),
      ),
    );
    if (columns * (widest + gap) - gap <= width + 0.01) {
      cardWidth = widest;
    } else {
      // More than fit: the next card shows its edge, so the child sees that
      // the row goes on.
      const edge = 0.35;
      var full = math.max(1, ((width + gap) / (widest + gap)).floor());
      // In two rows the cards may be wider than [widest] instead: the
      // titles need the width.
      if (rows == 1 && (width - full * gap) / (full + edge) > widest) full++;
      cardWidth = math.max(0, (width - full * gap) / (full + edge));
    }
    cardHeight = math.max(0, math.min(rowHeight, cardWidth / 0.75));
    topicTiles = topics == 0
        ? null
        : TopicTilesLayout(topics, Size(width, math.max(0, height)), f);
    listHeight = topicTiles?.height ?? rows * cardHeight + (rows - 1) * gap;
  }

  /// Least height of a card for two rows, before [f].
  static const double minHalfCard = 170;

  final double f;
  final bool compact;

  late final double headerHeight;
  late final double titleBox;
  late final double cardWidth;
  late final double cardHeight;

  /// Rows of cards, and their height together.
  late final int rows;
  late final double listHeight;

  /// The topic tiles in place of the cards (BK-143), or null.
  late final TopicTilesLayout? topicTiles;

  double get padSide => BinaaChildSizes.pageSide(compact: compact);
  double get padVertical => BinaaChildSizes.pageVertical(compact: compact);
  double get gapHeader => 10 * f;
  double get gap => BinaaChildSizes.cardGap * f;

  double get titleFont => BinaaChildTypeScale.pageTitle * f;
  double get worldIcon => BinaaChildSizes.titleIcon * f;
  double get backButton =>
      math.max(BinaaChildSizes.backButton * f, BinaaSizes.childTouchTarget);

  double get cardRadius => BinaaChildSizes.cardRadius * f;
  double get cardPadding => 12 * f;
  double get cardTitleFont => BinaaChildTypeScale.cardTitle * f;
  double get buttonHeight =>
      math.max(BinaaChildSizes.buttonHeight * f, BinaaSizes.childTouchTarget);
  double get buttonFont => BinaaChildTypeScale.button * f;

  /// The "played today" check: about 26 dp on phones, 28 on tablets.
  double get doneBadge => f > 1 ? 28 : 26;

  double get emptyTitleFont => BinaaChildTypeScale.messageTitle * f;
  double get emptyHintFont => BinaaChildTypeScale.hint * f;
}

/// Back button on the start side, the world's icon and the name of the
/// world (or of its open topic) in the middle.
class _Header extends StatelessWidget {
  const _Header({
    required this.world,
    required this.title,
    required this.m,
    required this.onBack,
  });

  final SkillWorld world;
  final String title;
  final _WorldSizes m;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final highContrast = tokens.mode == BinaaThemeMode.highContrast;
    return SizedBox(
      height: m.headerHeight,
      child: Row(
        children: [
          PortraitBackButton(
            key: const Key('worldBackButton'),
            onPressed: onBack,
            width: m.backButton,
            height: m.backButton,
          ),
          SizedBox(width: BinaaSpacing.sm * m.f),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BinaaIllustration(
                      world.icon,
                      width: m.worldIcon,
                      height: m.worldIcon,
                    ),
                    SizedBox(width: BinaaSpacing.sm * m.f),
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        key: const Key('worldActivitiesTitle'),
                        maxLines: 1,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontSize: m.titleFont,
                              fontWeight: BinaaFonts.extraBold,
                              color: highContrast
                                  ? tokens.ink
                                  : tokens.primaryDark,
                              height: 1.3,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Balances the back button, so the title stays in the middle.
          SizedBox(width: m.backButton + BinaaSpacing.sm * m.f),
        ],
      ),
    );
  }
}

/// The cards side by side, centred, in one or two rows ([_WorldSizes.rows],
/// column by column); more than fit scroll sideways. Cards are only built
/// when they come near the screen (BK-143).
class _CardRow extends StatelessWidget {
  const _CardRow({
    required this.activities,
    required this.playedToday,
    required this.world,
    required this.m,
    required this.onPlay,
  });

  final List<LoadedActivity> activities;

  /// Ids of the activities finished today (BK-064).
  final Set<String> playedToday;
  final SkillWorld world;
  final _WorldSizes m;
  final ValueChanged<String> onPlay;

  @override
  Widget build(BuildContext context) {
    final columns = (activities.length / m.rows).ceil();
    final width = columns * (m.cardWidth + m.gap) - m.gap;
    return LayoutBuilder(
      builder: (context, box) => FadingEdges(
        child: ListView.separated(
          key: const Key('worldActivitiesList'),
          scrollDirection: Axis.horizontal,
          // Centred while all cards fit.
          padding: EdgeInsets.symmetric(
            horizontal: math.max(0, (box.maxWidth - width) / 2),
          ),
          itemCount: columns,
          separatorBuilder: (_, _) => SizedBox(width: m.gap),
          itemBuilder: (context, column) => Column(
            children: [
              for (var row = 0; row < m.rows; row++) ...[
                if (row > 0) SizedBox(height: m.gap),
                if (column * m.rows + row < activities.length)
                  _card(activities[column * m.rows + row]),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(LoadedActivity a) {
    final id = a.config.activityId.value;
    return SizedBox(
      width: m.cardWidth,
      height: m.cardHeight,
      child: _ActivityCard(
        activity: a,
        playedToday: playedToday.contains(id),
        world: world,
        m: m,
        onPlay: () => onPlay(id),
      ),
    );
  }
}

/// White rounded card (reference C03_01): picture of the activity's own
/// items on the world's pastel, the title (two lines) and «العب». A card
/// finished today carries a small check in its top end corner (BK-064).
class _ActivityCard extends ConsumerWidget {
  const _ActivityCard({
    required this.activity,
    required this.playedToday,
    required this.world,
    required this.m,
    required this.onPlay,
  });

  final LoadedActivity activity;

  /// The child finished this activity today: shows the check.
  final bool playedToday;
  final SkillWorld world;
  final _WorldSizes m;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = BinaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode == 'en'
        ? ContentLocale.en
        : ContentLocale.ar;
    final addressee = ref.watch(childGenderProvider) == ChildGender.girl
        ? Addressee.girl
        : Addressee.boy;
    final title = activityCardTitle(
      activity,
      locale,
      l10n,
      addressee: addressee,
    );
    final id = activity.config.activityId.value;

    return Semantics(
      key: Key('activityCard_$id'),
      container: true,
      label: title,
      child: Stack(
        children: [
          Positioned.fill(child: _cardBody(context, tokens, l10n, title, id)),
          if (playedToday)
            // Top end corner, on the edge of the picture: its items stay
            // in view (they are centred).
            PositionedDirectional(
              top: m.cardPadding / 2,
              end: m.cardPadding / 2,
              child: _PlayedTodayBadge(
                key: Key('playedToday_$id'),
                size: m.doneBadge,
              ),
            ),
        ],
      ),
    );
  }

  Widget _cardBody(
    BuildContext context,
    BinaaTokens tokens,
    AppLocalizations l10n,
    String title,
    String id,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final standard = tokens.mode == BinaaThemeMode.standard;
    final colors = world.colors;
    final pictureBackground = switch (tokens.mode) {
      BinaaThemeMode.standard => colors.background,
      BinaaThemeMode.lowStimulation => colors.calmBackground,
      BinaaThemeMode.highContrast => tokens.surfaceCard,
    };
    final inner = BorderRadius.circular(m.cardRadius - m.cardPadding);
    return Container(
      padding: EdgeInsets.all(m.cardPadding),
      decoration: tokens.cardDecoration(radius: m.cardRadius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: pictureBackground,
                  borderRadius: inner,
                  border: standard
                      ? null
                      : Border.all(
                          color: tokens.outline,
                          width: tokens.outlineWidth,
                        ),
                ),
                child: Padding(
                  padding: EdgeInsets.all(m.cardPadding),
                  child: ActivityCardPicture(activity: activity),
                ),
              ),
            ),
          ),
          SizedBox(height: 6 * m.f),
          SizedBox(
            height: m.titleBox,
            child: LayoutBuilder(
              builder: (context, box) => FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: box.maxWidth,
                  child: ExcludeSemantics(
                    child: Text(
                      title,
                      key: Key('activityTitle_$id'),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: textTheme.titleLarge?.copyWith(
                        fontSize: m.cardTitleFont,
                        fontWeight: BinaaFonts.extraBold,
                        color: standard ? tokens.primaryDark : tokens.ink,
                        height: 1.25,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: 6 * m.f),
          GradientButton(
            key: Key('playActivity_$id'),
            label: l10n.skillWorldPlay,
            centerLabel: true,
            height: m.buttonHeight,
            horizontalPadding: BinaaSpacing.sm * m.f,
            textStyle: textTheme.titleLarge?.copyWith(fontSize: m.buttonFont),
            onPressed: onPlay,
          ),
        ],
      ),
    );
  }
}

/// The light "played today" check (BK-064): a small green circle with a
/// white check. Static (no animation, any comfort mode); its label is read
/// by screen readers after the card title.
class _PlayedTodayBadge extends StatelessWidget {
  const _PlayedTodayBadge({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return Semantics(
      label: AppLocalizations.of(context).skillWorldPlayedToday,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: tokens.success,
          shape: BoxShape.circle,
          border: Border.all(color: tokens.surfaceCard, width: 2),
        ),
        child: ExcludeSemantics(
          child: Icon(
            Icons.check_rounded,
            size: size * 0.7,
            color: tokens.onPrimary,
          ),
        ),
      ),
    );
  }
}

/// Items of the activity's content set in a row, drawn by the engines'
/// [ItemPicture] (no new image assets); a path game shows its path
/// ([PathCardPicture]).
class ActivityCardPicture extends StatelessWidget {
  const ActivityCardPicture({super.key, required this.activity});

  final LoadedActivity activity;

  @override
  Widget build(BuildContext context) {
    if (PathCardPicture.handles(activity)) {
      return PathCardPicture(activity: activity);
    }
    final items = activityPreviewItems(activity);
    return LayoutBuilder(
      builder: (context, box) {
        final n = items.length;
        final gap = box.maxWidth * 0.04;
        // Four stand in two rows of two where that makes them larger.
        final square = math.max(
          0.0,
          math.min((box.maxHeight - gap) / 2, (box.maxWidth - gap) / 2),
        );
        if (n == 4 && square > (box.maxWidth - gap * 3) / 4) {
          return Center(
            child: SizedBox(
              width: square * 2 + gap,
              child: Wrap(
                textDirection: TextDirection.ltr,
                spacing: gap * 0.99,
                runSpacing: gap * 0.99,
                children: [
                  for (final (i, item) in items.indexed)
                    ItemPicture(
                      key: Key('cardItem_$i'),
                      item: item,
                      size: square,
                      assetRoot: contentAssetRoot,
                    ),
                ],
              ),
            ),
          );
        }
        final side = math.max(
          0.0,
          math.min(box.maxHeight * 0.8, (box.maxWidth - gap * (n - 1)) / n),
        );
        return Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            // Content pictures are not mirrored in RTL (catalog §2.8).
            textDirection: TextDirection.ltr,
            children: [
              for (final (i, item) in items.indexed) ...[
                if (i > 0) SizedBox(width: gap),
                ItemPicture(
                  key: Key('cardItem_$i'),
                  item: item,
                  size: side,
                  assetRoot: contentAssetRoot,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Calm empty state (FR-CM-03): the world's picture, a short line, a hint
/// to pick another world and a button back to the worlds. No lock, no
/// "coming soon", no blame.
class _EmptyWorld extends ConsumerWidget {
  const _EmptyWorld({
    required this.world,
    required this.m,
    required this.onBack,
  });

  final SkillWorld world;
  final _WorldSizes m;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = BinaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final highContrast = tokens.mode == BinaaThemeMode.highContrast;
    final gender = ref.watch(childGenderProvider) == ChildGender.girl
        ? 'female'
        : 'other';
    return LayoutBuilder(
      key: const Key('worldEmptyState'),
      builder: (context, box) {
        final scaler = MediaQuery.textScalerOf(context);
        final texts =
            scaler.scale(m.emptyTitleFont) * 1.4 +
            scaler.scale(m.emptyHintFont) * 1.5;
        final picture = math.max(
          0.0,
          math.min(
            160 * m.f,
            box.maxHeight - texts - m.buttonHeight - 2 * m.gap,
          ),
        );
        return Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BinaaIllustration(world.icon, width: picture, height: picture),
                Text(
                  l10n.skillWorldEmptyTitle,
                  key: const Key('worldEmptyTitle'),
                  maxLines: 1,
                  style: textTheme.headlineSmall?.copyWith(
                    fontSize: m.emptyTitleFont,
                    fontWeight: BinaaFonts.extraBold,
                    color: highContrast ? tokens.ink : tokens.primaryDark,
                    height: 1.4,
                  ),
                ),
                Text(
                  l10n.skillWorldEmptyHint(gender),
                  maxLines: 1,
                  style: textTheme.bodyLarge?.copyWith(
                    fontSize: m.emptyHintFont,
                    color: tokens.ink,
                    height: 1.5,
                  ),
                ),
                SizedBox(height: m.gap),
                GradientButton(
                  key: const Key('worldEmptyBack'),
                  label: l10n.skillWorldOtherWorlds,
                  centerLabel: true,
                  height: m.buttonHeight,
                  textStyle: textTheme.titleLarge?.copyWith(
                    fontSize: m.buttonFont,
                  ),
                  onPressed: onBack,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
