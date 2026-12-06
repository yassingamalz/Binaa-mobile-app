import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../common/feedback.dart';
import '../common/illustrations.dart';
import 'adult_gate_dialog.dart';
import 'child_home_screen.dart';
import 'child_nav_rail.dart';
import 'skills_world_screen.dart';

/// Frame of the child screens: navigation rail on the start side and the
/// selected page. Child screens are landscape only (D8).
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
    final compact =
        MediaQuery.sizeOf(context).shortestSide < BenaaBreakpoints.medium;
    return Scaffold(
      body: BenaaWaveBackground(
        strong: false,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // AR-006 decorations: invisible until the PNGs are delivered
            // (decorative, so no placeholder; less visual noise).
            const PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 0,
              child: IgnorePointer(
                child: BenaaIllustration(
                  BenaaIllustrations.decoHills,
                  showPlaceholder: false,
                ),
              ),
            ),
            const PositionedDirectional(
              end: 0,
              bottom: 0,
              child: IgnorePointer(
                child: BenaaIllustration(
                  BenaaIllustrations.decoPlantsCorner,
                  width: 160,
                  showPlaceholder: false,
                ),
              ),
            ),
            SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ChildNavRail(
                    selected: _page,
                    onSelected: _onSelected,
                    compact: compact,
                  ),
                  Expanded(
                    child: _page == ChildDestination.skills
                        ? SkillsWorldScreen(compact: compact)
                        : ChildHomeScreen(compact: compact),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
