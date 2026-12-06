import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../common/feedback.dart';
import '../common/illustrations.dart';
import '../common/scene_waves.dart';
import 'adult_gate_dialog.dart';
import 'child_home_screen.dart';
import 'child_nav_rail.dart';
import 'skills_world_screen.dart';

/// Frame of the child screens: navigation rail, background waves and
/// decorations, and the selected page. Child screens are landscape only
/// (D8).
///
/// D34: the screen geometry follows the Arabic references in both
/// languages – rail on the LEFT, waves and plants in the reference corners.
/// Only the page content uses the app's text direction.
///
/// Only Home and Skills navigate; the other destinations are placeholders.
/// Settings open the adult-gate placeholder (D11).
class ChildShell extends StatefulWidget {
  const ChildShell({super.key, this.initial = ChildDestination.home});

  /// Page shown first ([ChildDestination.home] or [ChildDestination.skills]).
  final ChildDestination initial;

  @override
  State<ChildShell> createState() => _ChildShellState();
}

class _ChildShellState extends State<ChildShell> {
  late ChildDestination _page = widget.initial;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  @override
  void dispose() {
    // Other screens are free (D8).
    SystemChrome.setPreferredOrientations(const []);
    super.dispose();
  }

  void _onSelected(ChildDestination destination) {
    switch (destination) {
      case ChildDestination.home:
      case ChildDestination.skills:
        setState(() => _page = destination);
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
    final skills = _page == ChildDestination.skills;
    final decorations = tokens.decorativeWaves;
    final unit = size.shortestSide;

    final page = skills
        ? SkillsWorldScreen(
            compact: compact,
            onSettings: () => _onSelected(ChildDestination.settings),
          )
        : ChildHomeScreen(compact: compact);

    return Scaffold(
      backgroundColor: tokens.surface,
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: tokens.backgroundGradient),
        // Reference geometry (D34): laid out left to right in both
        // languages; the page restores the app's text direction.
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            fit: StackFit.expand,
            children: [
              SceneWaves(
                layout: skills
                    ? SceneWaveLayout.skillsWorld
                    : SceneWaveLayout.childHome,
              ),
              if (decorations && !skills) ...[
                // Plants behind the world tiles, as in BK-032_03.
                Positioned(
                  right: -unit * 0.02,
                  bottom: -unit * 0.02,
                  child: IgnorePointer(
                    child: BenaaIllustration(
                      BenaaIllustrations.decoPlantsCorner,
                      width: unit * 0.24,
                      showPlaceholder: false,
                    ),
                  ),
                ),
                Positioned(
                  left: railWidth + media.padding.left - unit * 0.05,
                  bottom: unit * 0.06,
                  child: IgnorePointer(
                    child: BenaaIllustration(
                      BenaaIllustrations.decoPlantsCorner,
                      width: unit * 0.22,
                      flipX: true,
                      showPlaceholder: false,
                    ),
                  ),
                ),
              ],
              if (decorations && skills)
                // Bush behind the mascot, as in BK-032_05.
                Positioned(
                  left: railWidth + media.padding.left - unit * 0.06,
                  bottom: unit * 0.04,
                  child: IgnorePointer(
                    child: BenaaIllustration(
                      BenaaIllustrations.decoPlantsCorner,
                      width: unit * 0.2,
                      flipX: true,
                      showPlaceholder: false,
                    ),
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Directionality(
                    textDirection: textDirection,
                    child: ChildNavRail(
                      selected: _page,
                      onSelected: _onSelected,
                      width: railWidth,
                      compact: compact,
                      padding: EdgeInsets.only(
                        left: media.padding.left,
                        top: media.padding.top,
                        // Keeps the last item above the front wave.
                        bottom:
                            media.padding.bottom +
                            (decorations && !compact ? size.height * 0.07 : 0),
                      ),
                    ),
                  ),
                  Expanded(
                    child: MediaQuery.removePadding(
                      context: context,
                      removeLeft: true,
                      child: SafeArea(
                        left: false,
                        child: Directionality(
                          textDirection: textDirection,
                          child: page,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              // Front wave over the rail corner and the mascot's feet
              // (tablets; on phones it would cover scrolling content).
              if (!compact)
                SceneWaves(
                  layout: skills
                      ? SceneWaveLayout.skillsWorld
                      : SceneWaveLayout.childHome,
                  front: true,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
