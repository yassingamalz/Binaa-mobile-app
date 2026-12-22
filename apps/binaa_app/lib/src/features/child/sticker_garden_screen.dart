import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/game_sounds.dart';
import '../../common/illustrations.dart';
import '../../common/painted_decor.dart';
import 'child_data.dart';
import 'child_page.dart';
import 'child_progress.dart';
import 'game_sound_setting.dart' show gameSoundsOnProvider;
import 'sticker_board.dart';

/// The sticker garden (BK-133): the child puts the stickers won in the
/// games where they like. Two ways, both always there: drag a sticker, or
/// tap it and then tap the place. Moving again or back to the tray is
/// always possible; nothing is right or wrong, sold or lost (D24).
class StickerGardenScreen extends ConsumerStatefulWidget {
  const StickerGardenScreen({super.key, required this.onBack});

  /// Back to the rewards C08.
  final VoidCallback onBack;

  @override
  ConsumerState<StickerGardenScreen> createState() =>
      _StickerGardenScreenState();
}

class _StickerGardenScreenState extends ConsumerState<StickerGardenScreen> {
  /// The sticker picked by a tap, waiting for its place.
  ChildReward? _picked;
  int _trayPage = 0;
  final GlobalKey _scene = GlobalKey();

  GameSounds get _sounds => ref.read(gameSoundsProvider);

  void _pick(ChildReward sticker) {
    _sounds.play(GameSound.touch);
    setState(() => _picked = _picked == sticker ? null : sticker);
  }

  /// Puts the middle of [sticker] at [at] of a garden of [size]; the whole
  /// sticker stays inside.
  void _place(ChildReward sticker, Offset at, Size size, double side) {
    final half = side / 2;
    double inside(double v, double length) =>
        length <= side ? 0.5 : v.clamp(half, length - half) / length;
    _sounds.play(GameSound.match);
    ref
        .read(stickerBoardProvider.notifier)
        .place(
          sticker,
          Offset(inside(at.dx, size.width), inside(at.dy, size.height)),
        );
    setState(() => _picked = null);
  }

  void _takeBack(ChildReward sticker) {
    _sounds.play(GameSound.touch);
    ref.read(stickerBoardProvider.notifier).takeBack(sticker);
    setState(() => _picked = null);
  }

  /// A free place for a sticker put down without pointing (screen reader):
  /// the next cell of a loose grid.
  Offset _freePlace(StickerBoard board, Size size) {
    const columns = 5;
    const rows = 3;
    for (var i = 0; i < columns * rows; i++) {
      final at = Offset(
        (i % columns + 0.5) / columns,
        (rows - i ~/ columns - 0.5) / rows,
      );
      if (board.placed.every((p) => (p.at - at).distance > 0.12)) {
        return Offset(at.dx * size.width, at.dy * size.height);
      }
    }
    return size.center(Offset.zero);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    ref.watch(gameSoundsOnProvider);
    final progress = ref.watch(childProgressProvider).value;
    final board = ref.watch(stickerBoardProvider).value;
    final own = [
      for (final r in ChildReward.values)
        if (progress != null && r.unlockedBy(progress)) r,
    ];
    return KeyedSubtree(
      key: const Key('stickerGardenScreen'),
      child: ChildPage(
        title: l10n.stickersTitle,
        showCharacter: false,
        action: (context, box, f) => Align(
          alignment: AlignmentDirectional.bottomStart,
          child: RoundChildButton(
            key: const Key('stickersBack'),
            icon: Icons.arrow_back_rounded,
            label: l10n.stickersBack,
            size: 52 * f,
            onTap: widget.onBack,
          ),
        ),
        builder: (context, box, f) {
          if (progress == null || board == null) return const SizedBox();
          final side = math.max(76 * f, BinaaSizes.childTouchTarget);
          final gap = 10 * f;
          const trayColumns = 2;
          final trayWidth = trayColumns * side + 3 * gap;
          final sceneSize = Size(
            math.max(0, box.width - trayWidth - gap),
            box.height,
          );
          final waiting = [
            for (final r in own)
              if (!board.holds(r)) r,
          ];
          final radius = BorderRadius.circular(24 * f);
          final edge = Border.all(
            color: tokens.mode == BinaaThemeMode.standard
                ? tokens.surfaceCard
                : tokens.outlineStrong,
            width: tokens.mode == BinaaThemeMode.standard
                ? 4 * f
                : tokens.outlineWidth,
          );

          final scene = DragTarget<ChildReward>(
            onAcceptWithDetails: (d) {
              final at =
                  (_scene.currentContext!.findRenderObject()! as RenderBox)
                      .globalToLocal(d.offset);
              _place(d.data, at + Offset(side / 2, side / 2), sceneSize, side);
            },
            builder: (context, dragged, _) => Semantics(
              label: l10n.stickersGarden,
              container: true,
              explicitChildNodes: true,
              onTap: _picked == null
                  ? null
                  : () => _place(
                      _picked!,
                      _freePlace(board, sceneSize),
                      sceneSize,
                      side,
                    ),
              child: GestureDetector(
                key: const Key('stickersScene'),
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTapUp: (d) {
                  final picked = _picked;
                  if (picked == null) return;
                  _place(picked, d.localPosition, sceneSize, side);
                },
                child: SizedBox.fromSize(
                  key: _scene,
                  size: sceneSize,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: radius,
                          child: const _Garden(),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: radius,
                              border: edge,
                            ),
                          ),
                        ),
                      ),
                      if (board.placed.isEmpty)
                        Align(
                          alignment: const Alignment(0, -0.35),
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 24 * f),
                            child: Text(
                              own.isEmpty
                                  ? l10n.stickersSoon
                                  : l10n.stickersHint(childGenderArg(ref)),
                              key: const Key('stickersHint'),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    fontSize: f * 21,
                                    fontWeight: BinaaFonts.extraBold,
                                    color: tokens.ink,
                                  ),
                            ),
                          ),
                        ),
                      for (final p in board.placed)
                        Positioned(
                          key: Key('placed_${p.sticker.name}'),
                          left: p.at.dx * sceneSize.width - side / 2,
                          top: p.at.dy * sceneSize.height - side / 2,
                          child: _Sticker(
                            sticker: p.sticker,
                            side: side,
                            picked: _picked == p.sticker,
                            // With another sticker in hand the tap is for
                            // the place, also on top of this one.
                            onTap: _picked == null || _picked == p.sticker
                                ? () => _pick(p.sticker)
                                : null,
                            onDragStarted: () => setState(() => _picked = null),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );

          return Row(
            children: [
              scene,
              SizedBox(width: gap),
              SizedBox(
                width: trayWidth,
                height: box.height,
                child: _tray(waiting, board, side, gap, box.height, f),
              ),
            ],
          );
        },
      ),
    );
  }

  /// The stickers not in the garden, page by page: no scrolling, so a
  /// finger can pull a sticker in any direction.
  Widget _tray(
    List<ChildReward> waiting,
    StickerBoard board,
    double side,
    double gap,
    double height,
    double f,
  ) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    const columns = 2;
    final inner = height - 2 * gap;
    int rowsIn(double h) => math.max(1, ((h + gap) / (side + gap)).floor());
    final moreHeight = math.max(BinaaSizes.childTouchTarget, 64 * f);
    final paged = waiting.length > rowsIn(inner) * columns;
    final perPage = rowsIn(paged ? inner - moreHeight - gap : inner) * columns;
    final pages = math.max(1, (waiting.length / perPage).ceil());
    final page = _trayPage % pages;
    final shown = waiting.skip(page * perPage).take(perPage).toList();
    final picked = _picked;
    final canTakeBack = picked != null && board.holds(picked);
    return DragTarget<ChildReward>(
      onWillAcceptWithDetails: (d) => board.holds(d.data),
      onAcceptWithDetails: (d) => _takeBack(d.data),
      builder: (context, _, _) => Semantics(
        label: l10n.stickersTray,
        container: true,
        explicitChildNodes: true,
        onTap: canTakeBack ? () => _takeBack(picked) : null,
        child: GestureDetector(
          key: const Key('stickersTray'),
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: canTakeBack ? () => _takeBack(picked) : null,
          child: DecoratedBox(
            decoration: tokens.cardDecoration(radius: 24 * f),
            child: Padding(
              padding: EdgeInsets.all(gap),
              child: Column(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < shown.length; i += columns) ...[
                          if (i > 0) SizedBox(height: gap),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (final (j, r)
                                  in shown.skip(i).take(columns).indexed) ...[
                                if (j > 0) SizedBox(width: gap),
                                _Sticker(
                                  key: Key('tray_${r.name}'),
                                  sticker: r,
                                  side: side,
                                  picked: picked == r,
                                  onTap: canTakeBack ? null : () => _pick(r),
                                  onDragStarted: () =>
                                      setState(() => _picked = null),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (paged) ...[
                    SizedBox(height: gap),
                    RoundChildButton(
                      key: const Key('stickersMore'),
                      icon: Icons.more_horiz_rounded,
                      label: l10n.childRewardsNext,
                      size: moreHeight * 0.8,
                      onTap: () => setState(() => _trayPage = page + 1),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One sticker: a tap picks it (a ring shows it is in hand), a drag carries
/// it at once.
class _Sticker extends StatelessWidget {
  const _Sticker({
    super.key,
    required this.sticker,
    required this.side,
    required this.picked,
    required this.onTap,
    required this.onDragStarted,
  });

  final ChildReward sticker;
  final double side;
  final bool picked;
  final VoidCallback? onTap;
  final VoidCallback onDragStarted;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final picture = SizedBox.square(
      dimension: side,
      child: Padding(
        padding: EdgeInsets.all(side * 0.05),
        child: ExcludeSemantics(child: ChildAssetPicture(sticker.assetPath)),
      ),
    );
    return Semantics(
      button: true,
      selected: picked,
      label: AppLocalizations.of(context).stickerName(sticker.name),
      onTap: onTap,
      child: Draggable<ChildReward>(
        data: sticker,
        // The finger holds the middle of the sticker.
        dragAnchorStrategy: (_, _, _) => Offset(side / 2, side / 2),
        feedback: picture,
        childWhenDragging: SizedBox.square(dimension: side),
        onDragStarted: onDragStarted,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: picked ? tokens.surfaceTint : null,
              border: picked
                  ? Border.all(color: tokens.primary, width: side * 0.05)
                  : null,
            ),
            child: picture,
          ),
        ),
      ),
    );
  }
}

/// The scene: sky and green hills; plain ground in the calm modes.
class _Garden extends StatelessWidget {
  const _Garden();

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    if (!tokens.decorativeWaves) {
      final ground = BinaaWorldColors.sounds;
      return ColoredBox(
        color: tokens.surfaceCard,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: FractionallySizedBox(
            widthFactor: 1,
            heightFactor: 0.34,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: ground.calmBackground,
                border: tokens.mode == BinaaThemeMode.highContrast
                    ? Border(
                        top: BorderSide(
                          color: tokens.outline,
                          width: tokens.outlineWidth,
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        // The visible hills are the band 0.47 – 0.87 of the picture.
        final height = math.max(size.width / 3, size.height * 0.95);
        return Stack(
          children: [
            const Positioned.fill(child: PaintedSky()),
            Positioned(
              left: 0,
              right: 0,
              bottom: -height * 0.17,
              height: height,
              child: const BinaaIllustration(
                BinaaIllustrations.decoHills,
                fit: BoxFit.cover,
                alignment: Alignment.bottomCenter,
                showPlaceholder: false,
              ),
            ),
          ],
        );
      },
    );
  }
}
