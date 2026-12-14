import 'dart:math';

/// Exponential backoff with jitter for failed syncs (NFR-OFF-03,
/// docs/12 9.2).
///
/// Delay after the n-th consecutive failure: `min(max, base · 2^(n−1))`,
/// of which the last [jitter] fraction is random ("equal jitter"), so many
/// devices coming back online at once do not retry in lockstep.
/// Values [Suggestion]: 5 s base, 15 min cap.
final class BackoffPolicy {
  /// Creates the policy.
  const BackoffPolicy({
    this.base = const Duration(seconds: 5),
    this.max = const Duration(minutes: 15),
    this.jitter = 0.5,
  }) : assert(jitter >= 0 && jitter <= 1, 'jitter is a fraction');

  /// Delay after the first failure (before jitter).
  final Duration base;

  /// Upper limit.
  final Duration max;

  /// Random fraction of the delay (0 = none, 1 = full jitter).
  final double jitter;

  /// The delay before the next try after [failures] consecutive failures
  /// (≥ 1).
  Duration delay(int failures, Random random) {
    final n = failures < 1 ? 1 : failures;
    final exp = n > 30 ? max : base * pow(2, n - 1).toInt();
    final capped = exp > max ? max : exp;
    final fixedMs = capped.inMilliseconds * (1 - jitter);
    final randomMs = capped.inMilliseconds * jitter * random.nextDouble();
    return Duration(milliseconds: (fixedMs + randomMs).round());
  }
}
