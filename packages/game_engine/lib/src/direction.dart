import 'package:flutter/widgets.dart';

/// Reading-direction rules of docs/04 2.8.
///
/// UI chrome mirrors with the locale; anything with a reading order starts
/// at the start edge; content images are not mirrored unless the asset
/// says `mirrorInRtl: true`.
@immutable
class DirectionHelper {
  /// Creates a helper for [textDirection].
  const DirectionHelper(this.textDirection);

  /// Direction of the current locale.
  final TextDirection textDirection;

  /// True in Arabic.
  bool get isRtl => textDirection == TextDirection.rtl;

  /// Alignment of the start edge (right in Arabic, left in English).
  AlignmentGeometry get startAlignment => AlignmentDirectional.centerStart;

  /// Items in visual left-to-right order for a reading sequence: the first
  /// item sits at the start edge. Use with layouts that do not mirror
  /// themselves (e.g. a `Stack` or a canvas).
  List<T> visualOrder<T>(List<T> readingOrder) =>
      isRtl ? readingOrder.reversed.toList() : List<T>.of(readingOrder);

  /// Whether a content image is mirrored: only if the asset asks for it
  /// and the locale is right-to-left.
  bool mirrorImage({required bool mirrorInRtl}) => mirrorInRtl && isRtl;
}
