/// Where the child put the stickers in the garden (BK-133): kept on this
/// device only, per child, removed with the child's device data. Nothing
/// is sent, bought or lost (D24).
library;

import 'dart:async';
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'child_data.dart';
import 'child_device_store.dart';
import 'child_progress.dart';

/// The placed stickers, the last one on top. A place is the middle of the
/// sticker as a share (0 – 1) of the garden's width and height, so it fits
/// every screen.
@immutable
class StickerBoard {
  const StickerBoard([this.placed = const []]);

  factory StickerBoard.fromJson(Object? json) {
    final seen = <ChildReward>{};
    return StickerBoard([
      if (json is List)
        for (final e in json)
          if (e
              case {
                'sticker': final String name,
                'x': final num x,
                'y': final num y,
              }
              when x.isFinite && y.isFinite)
            if (ChildReward.values.asNameMap()[name] case final sticker?
                when seen.add(sticker))
              (
                sticker: sticker,
                at: Offset(x.toDouble().clamp(0, 1), y.toDouble().clamp(0, 1)),
              ),
    ]);
  }

  final List<({ChildReward sticker, Offset at})> placed;

  bool holds(ChildReward sticker) => placed.any((p) => p.sticker == sticker);

  /// [sticker] now at [at], on top of the others.
  StickerBoard place(ChildReward sticker, Offset at) => StickerBoard([
    for (final p in placed)
      if (p.sticker != sticker) p,
    (sticker: sticker, at: Offset(at.dx.clamp(0, 1), at.dy.clamp(0, 1))),
  ]);

  /// [sticker] back in the tray: still the child's own.
  StickerBoard takeBack(ChildReward sticker) => StickerBoard([
    for (final p in placed)
      if (p.sticker != sticker) p,
  ]);

  Object? toJson() => [
    for (final p in placed)
      {'sticker': p.sticker.name, 'x': p.at.dx, 'y': p.at.dy},
  ];

  @override
  bool operator ==(Object other) =>
      other is StickerBoard && listEquals(other.placed, placed);

  @override
  int get hashCode => Object.hashAll(placed);
}

final stickerBoardStoreProvider = Provider<ChildDeviceStore<StickerBoard>>(
  (ref) => ChildDeviceStore(
    ref.watch(optionalCacheProvider),
    prefix: 'stickers',
    fromJson: StickerBoard.fromJson,
    toJson: (board) => board.toJson(),
  ),
);

/// The garden of the current child.
final stickerBoardProvider =
    AsyncNotifierProvider<StickerBoardController, StickerBoard>(
      StickerBoardController.new,
    );

class StickerBoardController extends AsyncNotifier<StickerBoard> {
  @override
  Future<StickerBoard> build() async {
    final childRef = ref.watch(childResultRefProvider);
    return await ref.watch(stickerBoardStoreProvider).load(childRef) ??
        const StickerBoard();
  }

  void place(ChildReward sticker, Offset at) =>
      _keep((board) => board.place(sticker, at));

  void takeBack(ChildReward sticker) =>
      _keep((board) => board.takeBack(sticker));

  void _keep(StickerBoard Function(StickerBoard board) change) {
    // Not read from the device yet: a change now would lose what is there.
    final current = state.value;
    if (current == null) return;
    final next = change(current);
    state = AsyncData(next);
    unawaited(
      ref
          .read(stickerBoardStoreProvider)
          .save(ref.read(childResultRefProvider), next),
    );
  }
}
