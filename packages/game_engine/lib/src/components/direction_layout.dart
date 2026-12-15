import 'package:material_ui/material_ui.dart';

import '../direction.dart';

/// Direction helper of the ambient [Directionality] (docs/04 2.8,
/// NFR-L10N-04), for widgets outside an `EngineContext`.
DirectionHelper directionOf(BuildContext context) =>
    DirectionHelper(Directionality.of(context));

/// Layout helpers on top of [DirectionHelper] (BK-054). They only add
/// to the BK-052 rules: chrome mirrors, reading order starts at the start
/// edge, content pictures are not mirrored, drags are direction-neutral.
extension DirectionLayout on DirectionHelper {
  /// Concrete alignment of the start edge (right in Arabic).
  Alignment get startEdge =>
      isRtl ? Alignment.centerRight : Alignment.centerLeft;

  /// Concrete alignment of the end edge (left in Arabic).
  Alignment get endEdge => isRtl ? Alignment.centerLeft : Alignment.centerRight;

  /// Horizontal step in reading direction: positive [dx] moves towards the
  /// end edge (for canvases and `Stack`s, which do not mirror).
  double forward(double dx) => isRtl ? -dx : dx;

  /// x position of item [index] of [count] items of width [itemWidth]
  /// with [gap], laid out in reading order inside [width] (centred).
  double readingX({
    required int index,
    required int count,
    required double itemWidth,
    required double gap,
    required double width,
  }) {
    final total = count * itemWidth + (count - 1) * gap;
    final start = (width - total) / 2;
    final visual = isRtl ? count - 1 - index : index;
    return start + visual * (itemWidth + gap);
  }

  /// Wraps a content picture so it is mirrored only when the asset asks
  /// for it in a right-to-left locale (`mirrorInRtl`, default false).
  Widget contentPicture(Widget picture, {bool mirrorInRtl = false}) =>
      mirrorImage(mirrorInRtl: mirrorInRtl)
      ? Transform.flip(flipX: true, child: picture)
      : picture;
}
