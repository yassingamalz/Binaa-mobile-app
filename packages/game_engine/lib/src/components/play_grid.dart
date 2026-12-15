import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../metrics.dart';
import 'play_scope.dart';

/// Builds item [index] of a [PlayGrid] as a square of side [size].
typedef PlayGridItemBuilder = Widget Function(
  BuildContext context,
  int index,
  double size,
);

/// Responsive play grid (docs/04 5.2, 2.9): fits [itemCount] square
/// targets into the space it gets, never below [minTarget] (64 dp,
/// NFR-A11Y-01, NFR-DEV-05), with at least [gap] between them
/// (NFR-A11Y-02). Items that do not fit are paged, and [onFit] reports
/// the fit so the host can log paging (it changes difficulty).
///
/// Items are laid out in reading order: the first item sits at the start
/// edge (right in Arabic, left in English; NFR-L10N-04).
class PlayGrid extends StatefulWidget {
  /// Creates a grid.
  const PlayGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.minTarget = BenaaSizes.childTouchTarget,
    this.maxTarget = 200,
    this.gap = BenaaSizes.childTargetGap,
    this.onFit,
  }) : assert(itemCount > 0, 'itemCount must be >= 1');

  /// Number of items.
  final int itemCount;

  /// Builds one item.
  final PlayGridItemBuilder itemBuilder;

  /// Minimum target side.
  final double minTarget;

  /// Largest target side.
  final double maxTarget;

  /// Gap between targets.
  final double gap;

  /// Called after layout with the fit in use.
  final ValueChanged<GridFit>? onFit;

  @override
  State<PlayGrid> createState() => _PlayGridState();
}

class _PlayGridState extends State<PlayGrid> {
  int _page = 0;
  GridFit? _reported;

  // The largest uncapped fit gives the best arrangement (wide rows in
  // landscape); the target side is capped afterwards. Capping inside
  // `fitGrid` would make every arrangement tie at the cap.
  GridFit _fitIn(Size size) {
    final fit = PlayAreaMetrics(
      size,
      minTarget: widget.minTarget,
      gap: widget.gap,
    ).fitGrid(widget.itemCount, maxTarget: double.infinity);
    return GridFit(
      columns: fit.columns,
      rows: fit.rows,
      targetSize: math.max(
        widget.minTarget,
        math.min(fit.targetSize, widget.maxTarget),
      ),
      itemsPerPage: fit.itemsPerPage,
      pages: fit.pages,
    );
  }

  GridFit _fit(Size size) {
    final fit = _fitIn(size);
    if (!fit.paged) return fit;
    // Keep a row for the page buttons.
    final reserve = BenaaSizes.childTouchTarget + widget.gap;
    return _fitIn(
      Size(size.width, math.max(widget.minTarget, size.height - reserve)),
    );
  }

  void _report(GridFit fit) {
    final r = _reported;
    if (widget.onFit == null ||
        (r != null &&
            r.columns == fit.columns &&
            r.rows == fit.rows &&
            r.pages == fit.pages)) {
      return;
    }
    _reported = fit;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onFit?.call(fit);
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final fit = _fit(constraints.biggest);
      _report(fit);
      final page = math.min(_page, fit.pages - 1);
      final first = page * fit.itemsPerPage;
      final last = math.min(first + fit.itemsPerPage, widget.itemCount);
      final indexes = [for (var i = first; i < last; i++) i];
      final rows = <Widget>[];
      for (var r = 0; r * fit.columns < indexes.length; r++) {
        final rowItems = indexes.skip(r * fit.columns).take(fit.columns);
        rows.add(
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: widget.gap,
            children: [
              for (final i in rowItems)
                SizedBox.square(
                  key: ValueKey('play_grid_cell_$i'),
                  dimension: fit.targetSize,
                  child: widget.itemBuilder(context, i, fit.targetSize),
                ),
            ],
          ),
        );
      }
      final grid = Column(
        mainAxisSize: MainAxisSize.min,
        spacing: widget.gap,
        children: rows,
      );
      if (!fit.paged) return Center(child: grid);
      return Column(
        spacing: widget.gap,
        children: [
          Expanded(child: Center(child: grid)),
          _PageButtons(
            page: page,
            pages: fit.pages,
            onPage: (p) => setState(() => _page = p),
          ),
        ],
      );
    },
  );
}

class _PageButtons extends StatelessWidget {
  const _PageButtons({
    required this.page,
    required this.pages,
    required this.onPage,
  });

  final int page;
  final int pages;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: BenaaSpacing.lg,
      children: [
        _RoundButton(
          key: const ValueKey('play_grid_previous'),
          icon: Icons.arrow_back_rounded,
          label: l10n.playPreviousPage,
          onPressed: page > 0 ? () => onPage(page - 1) : null,
        ),
        _RoundButton(
          key: const ValueKey('play_grid_next'),
          icon: Icons.arrow_forward_rounded,
          label: l10n.playNextPage,
          onPressed: page < pages - 1 ? () => onPage(page + 1) : null,
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    final on = onPressed != null;
    return Semantics(
      button: true,
      enabled: on,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: on ? 1 : 0.4,
        child: Material(
          color: t.surfaceCard,
          shape: CircleBorder(
            side: BorderSide(color: t.outlineStrong, width: t.outlineWidth),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox.square(
              dimension: BenaaSizes.childTouchTarget,
              // Arrow icons follow the reading direction (matchTextDirection).
              child: Icon(icon, size: BenaaSizes.iconChild, color: t.primary),
            ),
          ),
        ),
      ),
    );
  }
}

/// Visual state of a [ChildTarget]. States are shown by shape, outline and
/// badges, never by colour alone (NFR-A11Y-05), and never in the error
/// colour (NFR-SAFE-02).
enum ChildTargetState {
  /// Waiting for a tap.
  idle,

  /// Picked up or selected (tap-to-place).
  selected,

  /// Hint level 2: highlighted as the right one.
  focused,

  /// Hint level 4 or modelled answer: shown with a pointing hand.
  modelled,

  /// The correct answer, during positive feedback (check badge).
  correct,

  /// Removed by hint level 3; keeps its place so nothing jumps.
  removed,
}

/// Child game target (docs/10 section 7): ≥ 64 dp, radius 24, white with
/// an outline. Movement only in standard mode without reduced motion.
class ChildTarget extends StatelessWidget {
  /// Creates a target.
  const ChildTarget({
    super.key,
    required this.child,
    this.state = ChildTargetState.idle,
    this.onTap,
    this.semanticLabel,
  });

  /// Content (picture of the item).
  final Widget child;

  /// Visual state.
  final ChildTargetState state;

  /// Tap action (null: not tappable).
  final VoidCallback? onTap;

  /// Screen-reader label of the item (from content).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    final move = PlayMotion.movement(context);
    final duration = PlayMotion.change(context);
    final removed = state == ChildTargetState.removed;
    final (Color border, double width) = switch (state) {
      ChildTargetState.selected ||
      ChildTargetState.focused => (t.focus, t.focusWidth + 1),
      ChildTargetState.modelled => (t.tertiary, t.focusWidth + 1),
      ChildTargetState.correct => (t.success, t.focusWidth + 1),
      ChildTargetState.idle ||
      ChildTargetState.removed => (t.outlineStrong, t.outlineWidth),
    };
    final emphasised =
        state == ChildTargetState.correct || state == ChildTargetState.focused;
    final badge = switch (state) {
      ChildTargetState.correct => (Icons.check_rounded, t.success, t.onPrimary),
      ChildTargetState.modelled => (
        Icons.pan_tool_alt_rounded,
        t.tertiary,
        t.onTertiary,
      ),
      _ => null,
    };
    final card = AnimatedContainer(
      duration: duration,
      constraints: const BoxConstraints(
        minWidth: BenaaSizes.childTouchTarget,
        minHeight: BenaaSizes.childTouchTarget,
      ),
      decoration: BoxDecoration(
        color: state == ChildTargetState.selected
            ? t.surfaceTint
            : t.surfaceCard,
        borderRadius: BorderRadius.circular(BenaaRadius.lg),
        border: Border.all(color: border, width: width),
        boxShadow: emphasised ? t.buttonShadow : t.cardShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(BenaaRadius.lg),
          onTap: removed ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.all(BenaaSpacing.sm),
            child: Center(child: child),
          ),
        ),
      ),
    );
    final withBadge = badge == null
        ? card
        : Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: card),
              PositionedDirectional(
                top: -BenaaSpacing.xs,
                end: -BenaaSpacing.xs,
                child: Container(
                  key: ValueKey('child_target_badge_${state.name}'),
                  width: BenaaSizes.iconChild,
                  height: BenaaSizes.iconChild,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: badge.$2,
                    border: Border.all(color: t.surfaceCard, width: 2),
                  ),
                  child: Icon(badge.$1, size: BenaaSizes.icon, color: badge.$3),
                ),
              ),
            ],
          );
    return Semantics(
      button: !removed && onTap != null,
      selected: state == ChildTargetState.selected,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: IgnorePointer(
        ignoring: removed,
        child: AnimatedOpacity(
          duration: duration,
          opacity: removed ? 0 : 1,
          child: AnimatedScale(
            duration: move ? BenaaMotion.medium : Duration.zero,
            curve: BenaaMotion.standard,
            scale: move && emphasised ? 1.06 : 1,
            child: withBadge,
          ),
        ),
      ),
    );
  }
}
