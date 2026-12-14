import 'dart:math';

/// Exponential backoff with jitter for failed uploads (docs/12 9.2,
/// NFR-OFF-03).
///
/// Delay after the n-th failed attempt (n >= 1):
/// `d = min(maxDelay, baseDelay * 2^(n-1))`, then a random value in
/// `[d * (1 - jitter), d]` so many devices do not retry in lockstep.
class Backoff {
  const Backoff({
    this.baseDelay = const Duration(seconds: 5),
    this.maxDelay = const Duration(minutes: 15),
    this.jitter = 0.5,
  }) : assert(jitter >= 0 && jitter <= 1);

  final Duration baseDelay;
  final Duration maxDelay;

  /// Fraction of the delay that is randomised (0 = none, 1 = full jitter).
  final double jitter;

  /// Delay after [attempts] failed attempts.
  Duration delayFor(int attempts, Random random) {
    if (attempts <= 0) return Duration.zero;
    final capMs = maxDelay.inMilliseconds;
    // Shift capped at 30 so the int never overflows; the cap applies anyway.
    final raw = baseDelay.inMilliseconds * (1 << min(attempts - 1, 30));
    final d = min(raw, capMs);
    final ms = d - (d * jitter * random.nextDouble()).round();
    return Duration(milliseconds: ms);
  }
}
