/// Full screen everywhere in the app (BK-106, D59).
///
/// User 2026-12-08 (verbatim): "Il notification bar a volte si vede,
/// questo non dovrebbe essere fatto, quindi deve nascondersi così il
/// contenuto si vede per bene."
///
/// Until BK-106 only the splash and child mode hid the system bars
/// (BK-098) and gave them back (edge to edge) when they closed, so the
/// welcome, the picker and the parent screens showed the status bar.
/// [BenaaFullScreen] sits above every route: it hides the status and
/// navigation bars when the app starts, again whenever the app comes back
/// to the foreground, and again a moment after a swipe from the edge has
/// shown them (sticky immersive mode).
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Hides the system bars for the whole app; wraps the router's content.
class BenaaFullScreen extends StatefulWidget {
  const BenaaFullScreen({super.key, required this.child});

  final Widget child;

  /// System UI mode of the app: bars hidden; a swipe from the edge shows
  /// them for a moment over the content.
  static const SystemUiMode mode = SystemUiMode.immersiveSticky;

  /// After a swipe has shown the bars, they are hidden again after this
  /// delay (Android also does this itself in sticky mode; some devices
  /// keep them after a dialog or the keyboard).
  static const Duration rehideDelay = Duration(seconds: 3);

  /// Hides the system bars now.
  static Future<void> hideSystemBars() =>
      SystemChrome.setEnabledSystemUIMode(mode);

  @override
  State<BenaaFullScreen> createState() => _BenaaFullScreenState();
}

class _BenaaFullScreenState extends State<BenaaFullScreen>
    with WidgetsBindingObserver {
  Timer? _rehide;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    BenaaFullScreen.hideSystemBars();
    SystemChrome.setSystemUIChangeCallback(_onSystemUiChange);
  }

  Future<void> _onSystemUiChange(bool systemOverlaysAreVisible) async {
    _rehide?.cancel();
    if (!systemOverlaysAreVisible) return;
    _rehide = Timer(BenaaFullScreen.rehideDelay, () {
      if (mounted) BenaaFullScreen.hideSystemBars();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      BenaaFullScreen.hideSystemBars();
    }
  }

  @override
  void dispose() {
    _rehide?.cancel();
    SystemChrome.setSystemUIChangeCallback(null);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
