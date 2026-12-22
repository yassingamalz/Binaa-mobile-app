import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Tells [onTouch] when a finger lands on something inside that answers to
/// touch (BK-132): a card, a piece, a drawing board. Empty places stay
/// silent, so the sound means "this one can be touched". Works for every
/// engine without its help, and never takes the touch away from it.
class TouchSoundArea extends StatefulWidget {
  const TouchSoundArea({
    super.key,
    required this.onTouch,
    required this.builder,
  });

  /// Null while nothing can be chosen.
  final VoidCallback? onTouch;
  final WidgetBuilder builder;

  @override
  State<TouchSoundArea> createState() => _TouchSoundAreaState();
}

class _TouchSoundAreaState extends State<TouchSoundArea> {
  /// Fingers on the area now: the rest of a hand adds no more sounds.
  final Set<int> _fingers = {};

  void _onDown(PointerDownEvent event) {
    final first = _fingers.isEmpty;
    _fingers.add(event.pointer);
    final onTouch = widget.onTouch;
    if (onTouch == null || !first) return;
    final hits = HitTestResult();
    WidgetsBinding.instance.hitTestInView(hits, event.position, event.viewId);
    final own = context.findRenderObject();
    for (final entry in hits.path) {
      final target = entry.target;
      if (identical(target, own)) return;
      if (target is RenderPointerListener && target.onPointerDown != null) {
        onTouch();
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _onDown,
    onPointerUp: (event) => _fingers.remove(event.pointer),
    onPointerCancel: (event) => _fingers.remove(event.pointer),
    child: Builder(builder: widget.builder),
  );
}
