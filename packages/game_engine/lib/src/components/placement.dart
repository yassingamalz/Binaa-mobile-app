import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// State of a drag-or-tap placement (docs/04 5.2 "Drag-and-drop with
/// `tapToPlace` alternative"; NFR-A11Y-09).
///
/// With [tapToPlace] on, no drag widget is built: the child taps an item
/// (it is picked up), then taps a target. With it off, items can be
/// dragged and the tap path still works, so every drag has a tap
/// alternative (FR-CM-12). Drags are direction-neutral (NFR-L10N-04).
class PlacementController<T extends Object> extends ChangeNotifier {
  /// Creates a controller.
  PlacementController({required this.tapToPlace});

  /// Tap item, then tap target, instead of dragging.
  final bool tapToPlace;

  T? _picked;

  /// Item picked up by a tap, waiting for a target.
  T? get picked => _picked;

  /// Picks [item] up; tapping the picked item again puts it down.
  void pick(T item) {
    _picked = _picked == item ? null : item;
    notifyListeners();
  }

  /// Puts the picked item down without placing it.
  void clear() {
    if (_picked == null) return;
    _picked = null;
    notifyListeners();
  }

  /// Takes the picked item for a target (null if none) and clears it.
  T? take() {
    final item = _picked;
    if (item != null) {
      _picked = null;
      notifyListeners();
    }
    return item;
  }
}

/// Builds a placeable item or target in its current state.
typedef PlacementWidgetBuilder = Widget Function(
  BuildContext context,
  bool active,
);

/// An item the child moves to a [PlaceTarget].
///
/// Builds a [Draggable] only when the controller is not in tap-to-place
/// mode; the tap path is always available. [builder] gets `active = true`
/// while the item is picked up (show it with an outline and lift, not by
/// colour alone).
class PlaceSource<T extends Object> extends StatelessWidget {
  /// Creates a source.
  const PlaceSource({
    super.key,
    required this.controller,
    required this.item,
    required this.builder,
    this.enabled = true,
  });

  /// Shared placement state.
  final PlacementController<T> controller;

  /// Item data.
  final T item;

  /// Visual of the item.
  final PlacementWidgetBuilder builder;

  /// False once the item is placed.
  final bool enabled;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final picked = controller.picked == item;
      final visual = builder(context, picked);
      final tappable = Semantics(
        button: true,
        selected: picked,
        hint: picked ? AppLocalizations.of(context).playPickedUp : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => controller.pick(item) : null,
          child: visual,
        ),
      );
      if (controller.tapToPlace || !enabled) return tappable;
      return Draggable<T>(
        data: item,
        onDragStarted: controller.clear,
        feedback: Material(
          type: MaterialType.transparency,
          child: Opacity(opacity: 0.9, child: builder(context, true)),
        ),
        childWhenDragging: Opacity(opacity: 0.4, child: visual),
        child: tappable,
      );
    },
  );
}

/// A place an item can go. [onPlace] receives the item (from a tap after
/// a pick, or from a drop) and decides whether it is right; the engine
/// reports the attempt.
class PlaceTarget<T extends Object> extends StatelessWidget {
  /// Creates a target.
  const PlaceTarget({
    super.key,
    required this.controller,
    required this.onPlace,
    required this.builder,
  });

  /// Shared placement state.
  final PlacementController<T> controller;

  /// Called with the item placed here.
  final ValueChanged<T> onPlace;

  /// Visual; `active = true` while an item is picked up or dragged over.
  final PlacementWidgetBuilder builder;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      Widget tappable(bool active) => Semantics(
        button: true,
        label: AppLocalizations.of(context).playPlaceHere,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            final item = controller.take();
            if (item != null) onPlace(item);
          },
          child: builder(context, active),
        ),
      );
      final picked = controller.picked != null;
      if (controller.tapToPlace) return tappable(picked);
      return DragTarget<T>(
        onAcceptWithDetails: (d) => onPlace(d.data),
        builder: (context, candidates, _) =>
            tappable(picked || candidates.isNotEmpty),
      );
    },
  );
}

/// Outline that marks a picked item or an active target: thicker border
/// and focus colour, so the state is not shown by colour alone.
BoxDecoration placementDecoration(
  BuildContext context, {
  required bool active,
}) {
  final t = BenaaTokens.of(context);
  return BoxDecoration(
    color: t.surfaceCard,
    borderRadius: BorderRadius.circular(BenaaRadius.lg),
    border: Border.all(
      color: active ? t.focus : t.outlineStrong,
      width: active ? t.focusWidth : t.outlineWidth,
    ),
    boxShadow: active ? t.cardShadow : const [],
  );
}
