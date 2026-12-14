/// Time source of the runner and engines (fake in tests).
abstract interface class EngineClock {
  /// Current device time.
  DateTime now();
}

/// Wall clock.
class SystemEngineClock implements EngineClock {
  /// Creates the clock.
  const SystemEngineClock();

  @override
  DateTime now() => DateTime.now();
}
