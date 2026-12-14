import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter/widgets.dart';

/// How a number of items fits the play area.
@immutable
class GridFit {
  /// Creates a fit.
  const GridFit({
    required this.columns,
    required this.rows,
    required this.targetSize,
    required this.itemsPerPage,
    required this.pages,
  });

  /// Columns per page.
  final int columns;

  /// Rows per page.
  final int rows;

  /// Side of one square target in logical pixels (never below the
  /// minimum).
  final double targetSize;

  /// Items shown at once.
  final int itemsPerPage;

  /// Pages needed for all items.
  final int pages;

  /// True if the items are paged; this changes difficulty, so the runner
  /// host logs it (NFR-A11Y-01, docs/04 2.9).
  bool get paged => pages > 1;
}

/// Play-area metrics (docs/12-architecture.md 8.3): fits items to the
/// screen and never goes below the minimum target size (NFR-A11Y-01,
/// NFR-DEV-05); pages items instead.
@immutable
class PlayAreaMetrics {
  /// Creates metrics for a play area of [size].
  const PlayAreaMetrics(
    this.size, {
    this.minTarget = BenaaSizes.childTouchTarget,
    this.gap = BenaaSizes.childTargetGap,
  });

  /// Available play-area size.
  final Size size;

  /// Minimum child target (64 dp [Suggestion]; never below 48 dp).
  final double minTarget;

  /// Gap between targets (NFR-A11Y-02).
  final double gap;

  /// Material 3 window size class of the play-area width.
  WindowSizeClass get sizeClass => WindowSizeClass.fromWidth(size.width);

  /// Largest grid of square targets for [itemCount] items. Targets grow up
  /// to [maxTarget]; when the items do not fit at [minTarget], they are
  /// paged.
  GridFit fitGrid(int itemCount, {double maxTarget = 200}) {
    if (itemCount < 1) {
      throw ArgumentError.value(itemCount, 'itemCount', '>= 1');
    }
    final capCols = _capacity(size.width, minTarget);
    final capRows = _capacity(size.height, minTarget);
    final perPage = math.min(itemCount, capCols * capRows);
    var best = GridFit(
      columns: 1,
      rows: 1,
      targetSize: minTarget,
      itemsPerPage: 1,
      pages: itemCount,
    );
    var bestSize = -1.0;
    for (var cols = 1; cols <= math.min(capCols, perPage); cols++) {
      final rows = (perPage / cols).ceil();
      if (rows > capRows) continue;
      final side = math.min(
        (size.width - gap * (cols - 1)) / cols,
        (size.height - gap * (rows - 1)) / rows,
      );
      final clamped = math.min(side, maxTarget);
      if (clamped > bestSize) {
        bestSize = clamped;
        best = GridFit(
          columns: cols,
          rows: rows,
          targetSize: math.max(clamped, minTarget),
          itemsPerPage: perPage,
          pages: (itemCount / perPage).ceil(),
        );
      }
    }
    return best;
  }

  int _capacity(double extent, double target) =>
      math.max(1, ((extent + gap) / (target + gap)).floor());
}
