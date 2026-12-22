import 'dart:math';
import 'dart:ui';

/// Where the bubbles of a sky are, at any moment (BK-130).
///
/// The bubbles float along rows, all at the same pace and evenly spaced,
/// so two of them never touch. A bubble that reaches the end of its row
/// fades out and comes back at the start: none is ever lost. Every bubble
/// stays completely inside the area.
class BubbleField {
  const BubbleField._({
    required this.area,
    required this.count,
    required this.rows,
    required this.perRow,
    required this.diameter,
  });

  /// The largest bubbles that fit [area] without touching, at most
  /// [preferred] wide.
  factory BubbleField.fit(Size area, int count, {required double preferred}) {
    BubbleField? best;
    for (var rows = 1; rows <= count; rows++) {
      final perRow = (count / rows).ceil();
      final byHeight = area.height / rows - gap;
      final byWidth = (area.width - perRow * gap) / (perRow + 1);
      final d = max(0.0, min(preferred, min(byHeight, byWidth)));
      if (best == null || d > best.diameter) {
        best = BubbleField._(
          area: area,
          count: count,
          rows: rows,
          perRow: perRow,
          diameter: d,
        );
      }
    }
    return best!;
  }

  /// Least room between two bubbles, in dp.
  static const double gap = 8;

  final Size area;
  final int count;
  final int rows;

  /// Places in each row; the last row may have empty ones.
  final int perRow;
  final double diameter;

  /// Length a bubble floats from one end of its row to the other.
  double get travel => max(0, area.width - diameter);

  double get _spacing => travel / perRow;

  double get _rowHeight => area.height / rows;

  /// Centre and opacity of bubble [index] after floating [distance] dp
  /// (0 = where still bubbles stay).
  ({Offset center, double opacity}) at(int index, double distance) {
    final row = index % rows;
    final place = index ~/ rows;
    // Rows start shifted, so the sky does not look like a grid.
    final shift = 0.5 + (row.isOdd ? 0.32 : 0) - (rows > 1 ? 0.16 : 0);
    final along = travel == 0
        ? 0.0
        : ((place + shift) * _spacing + distance) % travel;
    final room = max(0.0, (_rowHeight - diameter - gap) / 2);
    final sway = sin(index * 1.7 + distance / max(1, diameter) * 1.3) * room;
    final edge = min(along, travel - along);
    return (
      center: Offset(diameter / 2 + along, (row + 0.5) * _rowHeight + sway),
      opacity: distance == 0 || diameter == 0
          ? 1
          : (0.25 + edge / (diameter * 0.35)).clamp(0.25, 1.0),
    );
  }
}
