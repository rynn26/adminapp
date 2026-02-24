import 'dart:developer' as developer;

/// Structured logging service with automatic sensitive data redaction.
///
/// Replaces all `print()` calls throughout the codebase. Uses `dart:developer`
/// log in debug and suppresses in production.
class AppLogger {
  AppLogger._();

  /// Fields whose values should be redacted in log output.
  static const _sensitiveFields = [
    'password',
    'token',
    'key',
    'secret',
    'authorization',
    'anon_key',
    'anonKey',
    'supabaseAnonKey',
    'access_token',
    'refresh_token',
  ];

  /// Log levels.
  static const int _levelDebug = 0;
  static const int _levelInfo = 1;
  static const int _levelWarning = 2;
  static const int _levelError = 3;

  /// Whether logging is enabled (disable in production).
  static bool _enabled = true;

  /// Minimum log level to output.
  static int _minLevel = _levelDebug;

  /// Initialize the logger.
  static void init({bool enabled = true, int minLevel = 0}) {
    _enabled = enabled;
    _minLevel = minLevel;
  }

  /// Log a debug message.
  static void debug(String message, {String? tag, Map<String, dynamic>? data}) {
    _log(_levelDebug, 'DEBUG', message, tag: tag, data: data);
  }

  /// Log an informational message.
  static void info(String message, {String? tag, Map<String, dynamic>? data}) {
    _log(_levelInfo, 'INFO', message, tag: tag, data: data);
  }

  /// Log a warning message.
  static void warning(
    String message, {
    String? tag,
    dynamic error,
    StackTrace? stackTrace,
    Map<String, dynamic>? data,
  }) {
    _log(
      _levelWarning,
      'WARNING',
      message,
      tag: tag,
      data: data,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// Log an error with optional exception and stack trace.
  static void error(
    String message, {
    String? tag,
    dynamic error,
    StackTrace? stackTrace,
    Map<String, dynamic>? data,
  }) {
    _log(
      _levelError,
      'ERROR',
      message,
      tag: tag,
      data: data,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// Internal log method.
  static void _log(
    int level,
    String levelName,
    String message, {
    String? tag,
    Map<String, dynamic>? data,
    dynamic error,
    StackTrace? stackTrace,
  }) {
    if (!_enabled || level < _minLevel) return;

    final buffer = StringBuffer()
      ..write('[${DateTime.now().toIso8601String()}] ')
      ..write('[$levelName] ');

    if (tag != null) {
      buffer.write('[$tag] ');
    }

    buffer.write(message);

    if (data != null) {
      buffer.write(' | data: ${_redactMap(data)}');
    }

    if (error != null) {
      buffer.write(' | error: $error');
    }

    final logMessage = buffer.toString();

    developer.log(
      logMessage,
      name: tag ?? 'AdminApp',
      level: level * 300, // Maps to dart:developer levels
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// Redact sensitive values from a map for safe logging.
  static Map<String, dynamic> _redactMap(Map<String, dynamic> data) {
    return data.map((key, value) {
      if (_sensitiveFields.any(
          (field) => key.toLowerCase().contains(field.toLowerCase()))) {
        return MapEntry(key, '***REDACTED***');
      }
      if (value is Map<String, dynamic>) {
        return MapEntry(key, _redactMap(value));
      }
      return MapEntry(key, value);
    });
  }
}
