import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../common/feedback.dart';
import '../common/orientation_lock.dart';
import '../welcome/welcome_background.dart';
import '../welcome/welcome_waves.dart';
import 'adult_gate_dialog.dart';
import 'child_nav_rail.dart';

/// Frame of the child screens: navigation rail, background with moving
/// waves, and the selected page. Child screens are landscape only (D8).
///
/// D46 (supersedes D34): the whole frame follows the text direction. In
/// Arabic the rail is on the RIGHT (start side); English is the opposite.
/// BK-099 / D68 B: the rail is a narrow panel against the start edge; the
/// background is the welcome background (references BK-099_01, _02).
///
/// Home and Skills navigate to their go_router routes (C01, C02, BK-037).
/// BK-101: progress, achievements and rewards open the one generic
/// coming-soon page (route C-COMING) with the tapped item highlighted;
/// the screens open it for their own placeholders through
/// [ChildShell.openComingSoon]. Settings and the system back button open
/// the adult gate A07 (BK-042, D11): child mode is never left without an
/// adult; a failed or cancelled gate returns to C01 ([onGate]).
class ChildShell extends StatefulWidget {
  const ChildShell({
    super.key,
    required this.destination,
    required this.onNavigate,
    required this.child,
    this.onComingSoon,
    this.onGate,
    this.scene = ChildScene.home,
  });

  /// Opens the adult gate A07 for [ChildGateTarget] (the router passes it:
  /// passed → settings A06 or out of child mode; failed or cancelled →
  /// C01). When null, the gate is shown and nothing else happens.
  final ValueChanged<ChildGateTarget>? onGate;

  /// Selected rail item; follows the current route (on the coming-soon
  /// page: the destination that opened it).
  final ChildDestination destination;

  /// Opens the route of a navigating destination (home, skills).
  final ValueChanged<ChildDestination> onNavigate;

  /// Opens the coming-soon page with the given rail item highlighted. When
  /// null, placeholders show the "coming soon" message instead.
  final ValueChanged<ChildDestination>? onComingSoon;

  /// Kind of the current page (home, skills, coming soon).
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

  /// Width of the rail items column (D68 B), without the safe-area inset.
  static const double railWidthPhone = 84;
  static const double railWidthTablet = 126;

  @override
  State<ChildShell> createState() => _ChildShellState();
}

/// What an adult wants behind the gate A07.
enum ChildGateTarget {
  /// The rail "Settings" item: settings A06.
  settings,

  /// System back or gesture: leave child mode.
  exit,
}

/// Kind of child page shown in the shell.
enum ChildScene {
  /// Child home (C01).
  home,

  /// Skills world (C02).
  skills,

  /// One skill world with its activities (BK-064); Skills is highlighted
  /// and goes back to C02.
  skillWorld,

  /// Generic coming-soon page (BK-101).
  comingSoon,

  /// Today's activities C03 (BK-063); Home is highlighted and goes back
  /// to C01.
  today,

  /// A page of its own rail item: achievements C07, rewards C08 or my
  /// progress C09 (BK-067).
  page,
}

class _ChildShellScope extends InheritedWidget {
  const _ChildShellScope({required this.onComingSoon, required super.child});

  final ValueChanged<ChildDestination>? onComingSoon;

  @override
  bool updateShouldNotify(_ChildShellScope oldWidget) =>
      oldWidget.onComingSoon != onComingSoon;
}

class _ChildShellState extends State<ChildShell>
    with SingleTickerProviderStateMixin {
  late final Object _landscapeLock;

  /// Moving waves of the background (BK-099: the welcome waves, as in the
  /// new references); still in low-stimulation mode and when the system
  /// asks for less motion.
  late final AnimationController _waves = AnimationController(
    vsync: this,
    duration: WelcomeWaves.period,
  );

  @override
  void initState() {
    super.initState();
    _landscapeLock = OrientationLock.request(OrientationLock.landscape);
    // Full screen (BK-098): the system bars are hidden for the whole app
    // by BenaaFullScreen (BK-106).
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final moving =
        BenaaTokens.of(context).idleAnimations &&
        !MediaQuery.disableAnimationsOf(context);
    if (moving && !_waves.isAnimating) {
      WelcomeWaves.repeatShared(_waves);
    } else if (!moving && _waves.isAnimating) {
      _waves
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _waves.dispose();
    // Back to the orientation of the next screen, or free (D8, D53).
    OrientationLock.release(_landscapeLock);
    super.dispose();
  }

  void _onSelected(ChildDestination destination) {
    switch (destination) {
      case ChildDestination.home:
      case ChildDestination.skills:
        // From the coming-soon page the highlighted item (home or skills,
        // when a tile opened it) navigates back to its own page; so does
        // Skills from an opened world (BK-064).
        final onPage =
            destination == widget.destination &&
            (widget.scene == ChildScene.home ||
                widget.scene == ChildScene.skills);
        if (!onPage) widget.onNavigate(destination);
      case ChildDestination.settings:
        _gate(ChildGateTarget.settings);
      case ChildDestination.progress:
      case ChildDestination.achievements:
      case ChildDestination.rewards:
        // BK-067: their own pages C07–C09.
        if (destination != widget.destination ||
            widget.scene != ChildScene.page) {
          widget.onNavigate(destination);
        }
    }
  }

  bool _gateOpen = false;

  Future<void> _gate(ChildGateTarget target) async {
    if (_gateOpen) return;
    final onGate = widget.onGate;
    if (onGate != null) return onGate(target);
    _gateOpen = true;
    await showAdultGate(context);
    _gateOpen = false;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final media = MediaQuery.of(context);
    final compact = media.size.shortestSide < BenaaBreakpoints.medium;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final startInset = rtl ? media.padding.right : media.padding.left;

    return PopScope(
      // System back in child mode opens the adult gate (D11).
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _gate(ChildGateTarget.exit);
      },
      child: Scaffold(
        backgroundColor: tokens.surface,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // BK-099: the welcome background (gradient and moving waves),
            // mirrored with the text direction (D46).
            WelcomeBackground(
              waves: _waves,
              wavesKey: const Key('childShellWaves'),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // D68 B: the rail is flush with the start edge.
                ChildNavRail(
                  selected: widget.destination,
                  onSelected: _onSelected,
                  width: compact
                      ? ChildShell.railWidthPhone
                      : ChildShell.railWidthTablet,
                  compact: compact,
                  startInset: startInset,
                  verticalInsets: EdgeInsets.only(
                    top: media.padding.top,
                    bottom: media.padding.bottom,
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
          ],
        ),
      ),
    );
  }
}
