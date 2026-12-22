/// Motor-access accommodations for every engine (BK-094, NFR-A11Y-10,
/// NFR-A11Y-14): whole-hand and repeated taps, and switch access.
///
/// The player wraps the play area of every engine in a
/// [MotorAccessScope]; engines draw their targets with [AnswerCard] or wrap
/// their own targets in a [ScanTarget], so all of them follow the child's
/// accommodations without engine code of their own.
///
/// The values come from the child's accommodations, set by the
/// specialist (D33). None is a clinical default: everything is off unless
/// the specialist switches it on [Assumption – pending D6].
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// How a switch user moves through the targets (NFR-A11Y-14).
enum SwitchScanMode {
  /// No switch access.
  off('off'),

  /// One switch: the highlight moves by itself from target to target
  /// every [MotorAccess.scanInterval]; any switch press selects.
  auto('auto'),

  /// Two switches: one moves the highlight (Space or Tab), the other
  /// selects (Enter).
  step('step');

  const SwitchScanMode(this.wire);

  /// Value in the child's accommodations.
  final String wire;

  /// [SwitchScanMode] of [wire]; [off] for an unknown value.
  static SwitchScanMode fromWire(Object? wire) {
    for (final m in values) {
      if (m.wire == wire) return m;
    }
    return off;
  }
}

/// The motor-access accommodations of one child.
@immutable
class MotorAccess {
  const MotorAccess({
    this.ignoreRepeat = Duration.zero,
    this.firstTouchOnly = false,
    this.scan = SwitchScanMode.off,
    this.scanInterval = defaultScanInterval,
  });

  /// Nothing switched on.
  static const MotorAccess none = MotorAccess();

  /// Pace of the moving highlight when the specialist sets none
  /// [Assumption – pending D6].
  static const Duration defaultScanInterval = Duration(milliseconds: 2000);

  /// Slowest and fastest pace accepted (a slower highlight never ends in
  /// failure: it only waits longer, NFR-A11Y-11).
  static const Duration minScanInterval = Duration(milliseconds: 750);
  static const Duration maxScanInterval = Duration(milliseconds: 10000);

  /// After a tap is accepted, further taps within this interval are
  /// ignored (repeated taps, NFR-A11Y-10); zero = off.
  final Duration ignoreRepeat;

  /// Whole-hand taps (NFR-A11Y-10): while one finger touches the play
  /// area, the other fingers and the palm are ignored, so only the first
  /// touch counts.
  final bool firstTouchOnly;

  /// Switch access (NFR-A11Y-14).
  final SwitchScanMode scan;

  /// Pace of the moving highlight in [SwitchScanMode.auto], clamped to
  /// [minScanInterval]…[maxScanInterval].
  final Duration scanInterval;

  bool get scanning => scan != SwitchScanMode.off;

  bool get filtersTouches => firstTouchOnly || ignoreRepeat > Duration.zero;

  Duration get effectiveScanInterval => Duration(
    milliseconds: scanInterval.inMilliseconds.clamp(
      minScanInterval.inMilliseconds,
      maxScanInterval.inMilliseconds,
    ),
  );

  @override
  bool operator ==(Object other) =>
      other is MotorAccess &&
      other.ignoreRepeat == ignoreRepeat &&
      other.firstTouchOnly == firstTouchOnly &&
      other.scan == scan &&
      other.scanInterval == scanInterval;

  @override
  int get hashCode =>
      Object.hash(ignoreRepeat, firstTouchOnly, scan, scanInterval);
}

/// Applies [access] to the play area below it: filters whole-hand and
/// repeated touches and runs switch scanning over the [ScanTarget]s.
class MotorAccessScope extends StatefulWidget {
  const MotorAccessScope({
    super.key,
    required this.access,
    required this.child,
  });

  final MotorAccess access;
  final Widget child;

  /// The accommodations in force for [context] ([MotorAccess.none] when
  /// there is no scope, e.g. in an engine's own tests).
  static MotorAccess of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_MotorAccessData>()?.access ??
      MotorAccess.none;

  @override
  State<MotorAccessScope> createState() => _MotorAccessScopeState();
}

class _MotorAccessScopeState extends State<MotorAccessScope> {
  final FocusScopeNode _scope = FocusScopeNode(debugLabel: 'switchScan');
  Timer? _ticker;

  MotorAccess get _access => widget.access;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(MotorAccessScope old) {
    super.didUpdateWidget(old);
    if (old.access != widget.access) _sync();
  }

  void _sync() {
    _ticker?.cancel();
    _ticker = null;
    if (_access.scan == SwitchScanMode.auto) {
      _ticker = Timer.periodic(_access.effectiveScanInterval, (_) => _next());
    }
    if (_access.scanning) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ensureFocus());
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _scope.dispose();
    super.dispose();
  }

  /// Focuses the first target when none has the highlight (start of the
  /// activity, or the focused target went away with the last trial).
  void _ensureFocus() {
    if (!mounted || !_access.scanning) return;
    final focused = _scope.focusedChild;
    if (focused != null && focused.canRequestFocus && focused.context != null) {
      return;
    }
    if (!_scope.hasFocus) _scope.requestFocus();
    _scope.nextFocus();
  }

  void _next() {
    if (!mounted) return;
    final focused = _scope.focusedChild;
    if (focused == null || focused.context == null) {
      _ensureFocus();
      return;
    }
    // Wraps around at the last target (reading order: right to left in
    // Arabic, catalog §2.8).
    if (!_scope.nextFocus()) _ensureFocus();
  }

  void _select() {
    final focused = _scope.focusedChild;
    final context = focused?.context;
    if (context == null) {
      _ensureFocus();
      return;
    }
    Actions.maybeInvoke(context, const ActivateIntent());
    // Restart the pace so the child sees the result before the
    // highlight moves on.
    if (_access.scan == SwitchScanMode.auto) _sync();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!_access.scanning || event is KeyUpEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final selectKey =
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.gameButtonA;
    final moveKey =
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.tab ||
        key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowLeft;
    if (event is KeyRepeatEvent) {
      // A switch held down does not run through the targets.
      return selectKey || moveKey
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    }
    if (_access.scan == SwitchScanMode.auto && (selectKey || moveKey)) {
      _select();
      return KeyEventResult.handled;
    }
    if (selectKey) {
      _select();
      return KeyEventResult.handled;
    }
    if (moveKey) {
      _next();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    Widget child = widget.child;
    if (_access.scanning) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ensureFocus());
      child = FocusScope(
        node: _scope,
        autofocus: true,
        onKeyEvent: _onKey,
        child: FocusTraversalGroup(
          policy: ReadingOrderTraversalPolicy(),
          child: child,
        ),
      );
    }
    if (_access.filtersTouches) {
      child = _TouchGate(
        ignoreRepeat: _access.ignoreRepeat,
        firstTouchOnly: _access.firstTouchOnly,
        child: child,
      );
    }
    return _MotorAccessData(access: _access, child: child);
  }
}

class _MotorAccessData extends InheritedWidget {
  const _MotorAccessData({required this.access, required super.child});

  final MotorAccess access;

  @override
  bool updateShouldNotify(_MotorAccessData old) => old.access != access;
}

/// Lets only the first finger through (whole hand) and drops touches
/// that come too soon after an accepted one (repeated taps).
class _TouchGate extends SingleChildRenderObjectWidget {
  const _TouchGate({
    required this.ignoreRepeat,
    required this.firstTouchOnly,
    required super.child,
  });

  final Duration ignoreRepeat;
  final bool firstTouchOnly;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderTouchGate(
    ignoreRepeat: ignoreRepeat,
    firstTouchOnly: firstTouchOnly,
  );

  @override
  void updateRenderObject(BuildContext context, RenderTouchGate renderObject) {
    renderObject
      ..ignoreRepeat = ignoreRepeat
      ..firstTouchOnly = firstTouchOnly;
  }
}

/// Render object of the touch filter (public for tests).
class RenderTouchGate extends RenderProxyBox {
  RenderTouchGate({required this.ignoreRepeat, required this.firstTouchOnly});

  Duration ignoreRepeat;
  bool firstTouchOnly;
  final Set<int> _down = {};
  Timer? _cooling;

  /// True while touches are dropped.
  bool get blocking => (firstTouchOnly && _down.isNotEmpty) || _cooling != null;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (blocking) {
      // Absorb: the touch reaches nothing below.
      return size.contains(position);
    }
    return super.hitTest(result, position: position);
  }

  @override
  void handleEvent(PointerEvent event, BoxHitTestEntry entry) {
    if (event is PointerDownEvent) {
      _down.add(event.pointer);
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _down.remove(event.pointer);
      if (event is PointerUpEvent && ignoreRepeat > Duration.zero) {
        _cooling?.cancel();
        _cooling = Timer(ignoreRepeat, () => _cooling = null);
      }
    }
  }

  @override
  void detach() {
    _cooling?.cancel();
    _cooling = null;
    _down.clear();
    super.detach();
  }
}

/// A target the switch highlight can reach (NFR-A11Y-14). Without switch
/// access it is just [child]. With it, the target is focusable in reading
/// order, shows the focus ring while highlighted and runs [onActivate]
/// when the child presses the select switch.
class ScanTarget extends StatefulWidget {
  const ScanTarget({
    super.key,
    required this.onActivate,
    required this.child,
    this.borderRadius,
  });

  /// Null = not selectable now (skipped by the highlight).
  final VoidCallback? onActivate;
  final Widget child;

  /// Shape of the focus ring; a rounded rectangle when null.
  final BorderRadius? borderRadius;

  @override
  State<ScanTarget> createState() => _ScanTargetState();
}

class _ScanTargetState extends State<ScanTarget> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final access = MotorAccessScope.of(context);
    if (!access.scanning) return widget.child;
    final tokens = BinaaTokens.of(context);
    final enabled = widget.onActivate != null;
    return FocusableActionDetector(
      enabled: enabled,
      onFocusChange: (f) => setState(() => _focused = f),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onActivate?.call();
            return null;
          },
        ),
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.biggest.shortestSide;
          final ring = math.max(
            tokens.focusWidth * 1.5,
            side.isFinite ? side * 0.04 : tokens.focusWidth * 1.5,
          );
          return Stack(
            clipBehavior: Clip.none,
            children: [
              widget.child,
              if (_focused && enabled)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      key: const Key('scanFocusRing'),
                      decoration: BoxDecoration(
                        borderRadius:
                            widget.borderRadius ??
                            BorderRadius.circular(
                              side.isFinite ? side * 0.17 : 16,
                            ),
                        border: Border.all(color: tokens.focus, width: ring),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
