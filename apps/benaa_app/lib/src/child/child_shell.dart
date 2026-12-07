import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../common/feedback.dart';
import '../common/illustrations.dart';
import '../common/orientation_lock.dart';
import '../common/scene_waves.dart';
import 'adult_gate_dialog.dart';
import 'child_nav_rail.dart';

/// Frame of the child screens: navigation rail, background waves and
/// decorations, and the selected page. Child screens are landscape only
/// (D8).
///
/// D46 (supersedes D34): the whole frame follows the text direction. In
/// Arabic the rail is on the RIGHT (start side) and the waves and plants
/// are the mirror of the references; English is the opposite.
///
/// Home and Skills navigate to their go_router routes (C01, C02, BK-037).
/// BK-101: progress, achievements and rewards open the one generic
/// coming-soon page (route C-COMING) with the tapped item highlighted;
/// the screens open it for their own placeholders through
/// [ChildShell.openComingSoon]. Settings and the system back button open
/// the adult-gate placeholder (D11): child mode is never left without an
/// adult.
class ChildShell extends StatefulWidget {
  const ChildShell({
    super.key,
    required this.destination,
    required this.onNavigate,
    required this.child,
    this.onComingSoon,
    this.scene = ChildScene.home,
  });

  /// Selected rail item; follows the current route (on the coming-soon
  /// page: the destination that opened it).
  final ChildDestination destination;

  /// Opens the route of a navigating destination (home, skills).
  final ValueChanged<ChildDestination> onNavigate;

  /// Opens the coming-soon page with the given rail item highlighted. When
  /// null, placeholders show the "coming soon" message instead.
  final ValueChanged<ChildDestination>? onComingSoon;

  /// Background decorations of the current page.
  final ChildScene scene;

  /// The page of the current route.
  final Widget child;

  /// Opens the coming-soon page from a screen inside the shell, with
  /// [highlight] selected in the rail (BK-101). Outside a shell (or without
  /// a coming-soon route) it shows the "coming soon" message.
  static void openComingSoon(
    BuildContext context, {
    required ChildDestination highlight,
  }) {
    final open = context
        .dependOnInheritedWidgetOfExactType<_ChildShellScope>()
        ?.onComingSoon;
    if (open == null) {
      showComingSoon(context);
    } else {
      open(highlight);
    }
  }

  @override
  State<ChildShell> createState() => _ChildShellState();
}

/// Background decorations of a child page.
enum ChildScene {
  /// Child home (BK-032_03 waves and plants).
  home,

  /// Skills world (BK-032_05 waves and bush).
  skills,

  /// Generic coming-soon page (BK-101): home waves, plants at the end
  /// corner only.
  comingSoon,
}

class _ChildShellScope extends InheritedWidget {
  const _ChildShellScope({required this.onComingSoon, required super.child});

  final ValueChanged<ChildDestination>? onComingSoon;

  @override
  bool updateShouldNotify(_ChildShellScope oldWidget) =>
      oldWidget.onComingSoon != onComingSoon;
}

class _ChildShellState extends State<ChildShell> {
  late final Object _landscapeLock;

  @override
  void initState() {
    super.initState();
    _landscapeLock = OrientationLock.request(OrientationLock.landscape);
    // Full screen in child mode (user feedback after the phone test,
    // BK-098): status and navigation bars hidden; a swipe from the edge
    // shows them for a moment.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    // Back to the orientation of the next screen, or free (D8, D53).
    OrientationLock.release(_landscapeLock);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _onSelected(ChildDestination destination) {
    switch (destination) {
      case ChildDestination.home:
      case ChildDestination.skills:
        // From the coming-soon page the highlighted item (home or skills,
        // when a tile opened it) navigates back to its own page.
        final onPage =
            destination == widget.destination &&
            widget.scene != ChildScene.comingSoon;
        if (!onPage) widget.onNavigate(destination);
      case ChildDestination.settings:
        showAdultGatePlaceholder(context);
      case ChildDestination.progress:
      case ChildDestination.achievements:
      case ChildDestination.rewards:
        final open = widget.onComingSoon;
        if (open == null) {
          showComingSoon(context);
        } else if (destination != widget.destination ||
            widget.scene != ChildScene.comingSoon) {
          open(destination);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final media = MediaQuery.of(context);
    final size = media.size;
    final compact = size.shortestSide < BenaaBreakpoints.medium;
    final railWidth = compact ? 84.0 : 118.0;
    // BK-101: the rail is a floating panel with a margin to the screen
    // edges (reference BK-101_01).
    final railMargin = compact ? BenaaSpacing.sm : BenaaSpacing.md;
    final railVerticalMargin = compact ? BenaaSpacing.xs : BenaaSpacing.md;
    final textDirection = Directionality.of(context);
    final skills = widget.scene == ChildScene.skills;
    final comingSoon = widget.scene == ChildScene.comingSoon;
    final decorations = tokens.decorativeWaves;
    final unit = size.shortestSide;

    final rtl = textDirection == TextDirection.rtl;
    final startInset = rtl ? media.padding.right : media.padding.left;
    final railEdge = startInset + railMargin + railWidth;
    final layout = skills
        ? SceneWaveLayout.skillsWorld
        : SceneWaveLayout.childHome;

    return PopScope(
      // System back in child mode opens the adult gate (D11).
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) showAdultGatePlaceholder(context);
      },
      child: Scaffold(
        backgroundColor: tokens.surface,
        body: DecoratedBox(
          decoration: BoxDecoration(gradient: tokens.backgroundGradient),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // The waves are drawn for the reference geometry (rail on the
              // left); Arabic mirrors them (D46).
              SceneWaves(layout: layout, mirror: rtl),
              if (decorations && !skills) ...[
                // Plants behind the world tiles, as in BK-032_03 (mirrored).
                PositionedDirectional(
                  end: -unit * 0.02,
                  bottom: -unit * 0.02,
                  child: IgnorePointer(
                    child: BenaaIllustration(
                      key: const Key('deco_bg_plantsEnd'),
                      BenaaIllustrations.decoPlantsCorner,
                      width: unit * 0.24,
                      flipX: rtl,
                      showPlaceholder: false,
                    ),
                  ),
                ),
                if (!comingSoon)
                  PositionedDirectional(
                    start: railEdge - unit * 0.05,
                    bottom: unit * 0.06,
                    child: IgnorePointer(
                      child: BenaaIllustration(
                        key: const Key('deco_bg_plantsStart'),
                        BenaaIllustrations.decoPlantsCorner,
                        width: unit * 0.22,
                        flipX: !rtl,
                        showPlaceholder: false,
                      ),
                    ),
                  ),
              ],
              if (decorations && skills)
                // Bush behind the mascot, as in BK-032_05 (mirrored).
                PositionedDirectional(
                  start: railEdge - unit * 0.06,
                  bottom: unit * 0.04,
                  child: IgnorePointer(
                    child: BenaaIllustration(
                      key: const Key('deco_bg_bush'),
                      BenaaIllustrations.decoPlantsCorner,
                      width: unit * 0.2,
                      flipX: !rtl,
                      showPlaceholder: false,
                    ),
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: startInset + railMargin,
                      top: media.padding.top + railVerticalMargin,
                      // Keeps the panel above the front wave.
                      bottom:
                          media.padding.bottom +
                          railVerticalMargin +
                          (decorations && !compact
                              ? size.height * (skills ? 0.11 : 0.07)
                              : 0),
                    ),
                    child: ChildNavRail(
                      selected: widget.destination,
                      onSelected: _onSelected,
                      width: railWidth,
                      compact: compact,
                    ),
                  ),
                  Expanded(
                    child: MediaQuery.removePadding(
                      context: context,
                      removeLeft: !rtl,
                      removeRight: rtl,
                      child: SafeArea(
                        left: rtl,
                        right: !rtl,
                        child: _ChildShellScope(
                          onComingSoon: widget.onComingSoon,
                          child: widget.child,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              // Front wave over the rail corner and the mascot's feet
              // (tablets; on phones it would cover scrolling content).
              if (!compact)
                SceneWaves(layout: layout, mirror: rtl, front: true),
            ],
          ),
        ),
      ),
    );
  }
}
