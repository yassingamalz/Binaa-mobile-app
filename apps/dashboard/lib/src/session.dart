/// Staff session state and expiry (BK-045, NFR-SEC-11 MVP part).
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'backend/backend.dart';
import 'backend/models.dart';

/// Why the last session ended.
enum SessionEndReason { signedOut, expired }

/// Holds the signed-in [StaffUser] and ends the session after
/// [idleTimeout] without input or after [maxSession] in any case.
class SessionController extends ChangeNotifier {
  SessionController(
    this._backend, {
    DateTime Function()? now,
    this.idleTimeout = const Duration(minutes: 30),
    this.maxSession = const Duration(hours: 12),
    Duration? checkInterval = const Duration(seconds: 30),
  }) : _now = now ?? DateTime.now {
    if (checkInterval != null) {
      _timer = Timer.periodic(checkInterval, (_) => checkExpiry());
    }
  }

  final DashboardBackend _backend;
  final DateTime Function() _now;
  final Duration idleTimeout;
  final Duration maxSession;
  Timer? _timer;

  StaffUser? _user;
  DateTime? _startedAt;
  DateTime? _lastActivity;
  SessionEndReason? _lastEnd;
  bool _restored = false;

  StaffUser? get user => _user;
  bool get signedIn => _user != null;

  /// True once [restore] finished (the router waits for it).
  bool get restored => _restored;

  /// Reason of the last end of session, shown once on the sign-in page.
  SessionEndReason? get lastEnd => _lastEnd;

  /// Restores a session kept by the backend (page reload).
  Future<void> restore() async {
    try {
      final user = await _backend.restoreSession();
      if (user != null) _start(user);
    } on BackendException {
      // Signed out.
    }
    _restored = true;
    notifyListeners();
  }

  Future<StaffUser> signIn(String email, String password) async {
    final user = await _backend.signIn(email, password);
    _start(user);
    notifyListeners();
    return user;
  }

  /// Uses a user that signed in another way (accepted invitation).
  void adopt(StaffUser user) {
    _start(user);
    notifyListeners();
  }

  /// Replaces the user after a profile change (W11).
  void update(StaffUser user) {
    _user = user;
    notifyListeners();
  }

  void _start(StaffUser user) {
    _user = user;
    _startedAt = _now();
    _lastActivity = _startedAt;
    _lastEnd = null;
    _restored = true;
  }

  /// Called on every pointer or key input.
  void recordActivity() {
    if (_user != null) _lastActivity = _now();
  }

  /// Ends the session when it is idle or too old. Returns true if it ended.
  bool checkExpiry() {
    final started = _startedAt;
    final last = _lastActivity;
    if (_user == null || started == null || last == null) return false;
    final now = _now();
    if (now.difference(last) >= idleTimeout ||
        now.difference(started) >= maxSession) {
      unawaited(signOut(reason: SessionEndReason.expired));
      return true;
    }
    return false;
  }

  Future<void> signOut({
    SessionEndReason reason = SessionEndReason.signedOut,
  }) async {
    _user = null;
    _startedAt = null;
    _lastActivity = null;
    _lastEnd = reason;
    notifyListeners();
    try {
      await _backend.signOut();
    } on BackendException {
      // The local session is gone either way.
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
