import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../common/feedback.dart';
import '../common/illustrations.dart';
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
/// Only Home and Skills navigate (go_router routes C01 and C02, BK-037);
/// the other destinations are placeholders. Settings and the system back
/// button open the adult-gate placeholder (D11): child mode is never left
/// without an adult.
class ChildShell extends StatefulWidget {
  const ChildShell({
    super.key,
    required this.destination,
    required this.onNavigate,
    required this.child,
  });

  /// Selected rail item ([ChildDestination.home] or
  /// [ChildDestination.skills]); follows the current route.
  final ChildDestination destination;

  /// Opens the route of a navigating destination (home, skills).
  final ValueChanged<ChildDestination> onNavigate;

  /// The page of the current route.
  final Widget child;

  @override
  State<ChildShell> createState() => _ChildShellState();
}

class _ChildShellState extends State<ChildShell> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    // Full screen in child mode (user feedback after the phone test,
    // BK-098): status and navigation bars hidden; a swipe from the edge
    // shows them for a moment.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    // Other screens are free (D8).
    SystemChrome.setPreferredOrientations(const []);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _onSelected(ChildDestination destination) {
    switch (destination) {
      case ChildDestination.home:
      case ChildDestination.skills:
        if (destination != widget.destination) widget.onNavigate(destination);
      case ChildDestination.settings:
        showAdultGatePlaceholder(context);
      case ChildDestination.progress:
      case ChildDestination.achievements:
      case ChildDestination.rewards:
        showComingSoon(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final media = MediaQuery.of(context);
    final size = media.size;
    final compact = size.shortestSide < BenaaBreakpoints.medium;
    final railWidth = compact ? 84.0 : 118.0;
    final textDirection = Directionality.of(context);
    final skills = widget.destination == ChildDestination.skills;
    final decorations = tokens.decorativeWaves;
    final unit = size.shortestSide;

    final rtl = textDirection == TextDirection.rtl;
    final startInset = rtl ? media.padding.right : media.padding.left;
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
                PositionedDirectional(
                  start: railWidth + startInset - unit * 0.05,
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
                  start: railWidth + startInset - unit * 0.06,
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
                  ChildNavRail(
                    selected: widget.destination,
                    onSelected: _onSelected,
                    width: railWidth,
                    compact: compact,
                    padding: EdgeInsetsDirectional.only(
                      start: startInset,
                      top: media.padding.top,
                      // Keeps the last item above the front wave.
                      bottom:
                          media.padding.bottom +
                          (decorations && !compact
                              ? size.height * (skills ? 0.11 : 0.07)
                              : 0),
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
                        child: widget.child,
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
