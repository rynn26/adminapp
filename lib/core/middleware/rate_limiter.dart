import '../constants/app_constants.dart';
import '../errors/app_exceptions.dart';
import '../logging/app_logger.dart';

/// Client-side sliding-window rate limiter.
///
/// Tracks operation timestamps per action type and rejects requests
/// that exceed the configured threshold within the time window.
class RateLimiter {
  RateLimiter._();

  /// Map of action type → list of timestamps.
  static final Map<String, List<DateTime>> _actionTimestamps = {};

  /// Rate limit configurations: action → (maxAttempts, window).
  static final Map<String, _RateConfig> _configs = {
    'login': _RateConfig(
      maxAttempts: AppConstants.maxLoginAttemptsPerMinute,
      window: const Duration(minutes: 1),
    ),
    'api': _RateConfig(
      maxAttempts: AppConstants.maxApiCallsPerMinute,
      window: const Duration(minutes: 1),
    ),
    'upload': _RateConfig(
      maxAttempts: AppConstants.maxUploadsPerHour,
      window: const Duration(hours: 1),
    ),
  };

  /// Check if an action is allowed under its rate limit.
  /// Throws [RateLimitException] if the limit is exceeded.
  static void checkLimit(String action) {
    final config = _configs[action];
    if (config == null) return; // No limit configured for this action

    final now = DateTime.now();
    final timestamps = _actionTimestamps.putIfAbsent(action, () => []);

    // Remove timestamps outside the sliding window
    timestamps.removeWhere(
      (timestamp) => now.difference(timestamp) > config.window,
    );

    if (timestamps.length >= config.maxAttempts) {
      AppLogger.warning(
        'Rate limit exceeded for action "$action": '
        '${timestamps.length}/${config.maxAttempts} in ${config.window.inSeconds}s',
        tag: 'RateLimiter',
      );

      final retryAfter = config.window -
          now.difference(timestamps.first);

      if (action == 'login') {
        throw RateLimitException(
          'Terlalu banyak percobaan login. Coba lagi dalam ${retryAfter.inSeconds} detik.',
          retryAfter: retryAfter,
          code: 'LOGIN_RATE_LIMIT',
        );
      }
      throw RateLimitException(
        'Terlalu banyak permintaan. Coba lagi dalam ${retryAfter.inSeconds} detik.',
        retryAfter: retryAfter,
      );
    }

    // Record this attempt
    timestamps.add(now);
  }

  /// Record a successful action (for actions tracked after success).
  static void recordAction(String action) {
    final now = DateTime.now();
    _actionTimestamps.putIfAbsent(action, () => []).add(now);
  }

  /// Reset rate limit tracking for a specific action (e.g., after successful login).
  static void reset(String action) {
    _actionTimestamps.remove(action);
  }

  /// Clear all rate limit tracking.
  static void resetAll() {
    _actionTimestamps.clear();
  }

  /// Get remaining attempts for an action.
  static int remainingAttempts(String action) {
    final config = _configs[action];
    if (config == null) return -1; // No limit

    final now = DateTime.now();
    final timestamps = _actionTimestamps[action] ?? [];
    final recent = timestamps
        .where((t) => now.difference(t) <= config.window)
        .length;
    return (config.maxAttempts - recent).clamp(0, config.maxAttempts);
  }
}

/// Internal rate limit configuration.
class _RateConfig {
  final int maxAttempts;
  final Duration window;

  const _RateConfig({required this.maxAttempts, required this.window});
}
