import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Lets a sideways list fade out where more of it follows, so a card at the
/// edge looks like "there is more" and not like a mistake (BK-149, C100).
/// An end with nothing behind it stays sharp. Still: nothing moves.
class FadingEdges extends StatefulWidget {
  const FadingEdges({super.key, required this.child, this.width = 40});

  /// A horizontal scroll view.
  final Widget child;

  /// Width of the fade.
  final double width;

  @override
  State<FadingEdges> createState() => _FadingEdgesState();
}

class _FadingEdgesState extends State<FadingEdges> {
  bool _before = false;
  bool _after = false;

  bool _update(ScrollMetrics metrics) {
    if (metrics.axis != Axis.horizontal) return false;
    final before = metrics.extentBefore > 1;
    final after = metrics.extentAfter > 1;
    if (before != _before || after != _after) {
      setState(() {
        _before = before;
        _after = after;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final list = NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _update(n.metrics),
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (n) => _update(n.metrics),
        child: widget.child,
      ),
    );
    final direction = Directionality.of(context);
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) {
        final share = (widget.width / bounds.width).clamp(0.0, 0.5);
        // Only the opacity counts here, not the colour.
        final shown = BinaaTokens.of(context).ink.withValues(alpha: 1);
        final gone = shown.withValues(alpha: 0);
        return LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [_before ? gone : shown, shown, shown, _after ? gone : shown],
          stops: [0, share, 1 - share, 1],
        ).createShader(bounds, textDirection: direction);
      },
      child: list,
    );
  }
}
