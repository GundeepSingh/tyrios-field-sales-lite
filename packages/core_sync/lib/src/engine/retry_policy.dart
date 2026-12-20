/// Exponential backoff for failed uploads. Caps delay so retries stay bounded.
class RetryPolicy {
  const RetryPolicy({
    this.initialDelay = const Duration(milliseconds: 400),
    this.maxDelay = const Duration(seconds: 30),
  });

  final Duration initialDelay;
  final Duration maxDelay;

  Duration delayForAttempt(int attempt) {
    final exponent = attempt <= 1 ? 0 : (attempt - 1).clamp(0, 16);
    final milliseconds = initialDelay.inMilliseconds * (1 << exponent);
    if (milliseconds <= 0 || milliseconds >= maxDelay.inMilliseconds) {
      return maxDelay;
    }
    return Duration(milliseconds: milliseconds);
  }
}
