/// Input sanitizer for preventing XSS, injection, and data integrity issues.
///
/// Applied to all string inputs before they reach the database layer.
/// This is the first step in the security middleware pipeline.
class InputSanitizer {
  InputSanitizer._();

  /// Sanitize a single string value.
  static String sanitizeString(String input, {int? maxLength}) {
    String sanitized = input;

    // 1. Trim leading/trailing whitespace
    sanitized = sanitized.trim();

    // 2. Remove null bytes
    sanitized = sanitized.replaceAll('\x00', '');

    // 3. Strip HTML tags to prevent XSS
    sanitized = _stripHtmlTags(sanitized);

    // 4. Escape special characters that could be used in injection
    sanitized = _escapeSpecialChars(sanitized);

    // 5. Normalize whitespace (collapse multiple spaces/newlines)
    sanitized = _normalizeWhitespace(sanitized);

    // 6. Truncate to max length if specified
    if (maxLength != null && sanitized.length > maxLength) {
      sanitized = sanitized.substring(0, maxLength);
    }

    return sanitized;
  }

  /// Sanitize all string values in a map (for database insertion).
  static Map<String, dynamic> sanitizeMap(
    Map<String, dynamic> data, {
    Map<String, int>? fieldMaxLengths,
  }) {
    return data.map((key, value) {
      if (value is String) {
        final maxLength = fieldMaxLengths?[key];
        return MapEntry(key, sanitizeString(value, maxLength: maxLength));
      }
      if (value is Map<String, dynamic>) {
        return MapEntry(key, sanitizeMap(value, fieldMaxLengths: fieldMaxLengths));
      }
      return MapEntry(key, value);
    });
  }

  /// Sanitize an email address specifically.
  static String sanitizeEmail(String email) {
    return email.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '');
  }

  /// Strip HTML tags from input.
  static String _stripHtmlTags(String input) {
    return input.replaceAll(RegExp(r'<[^>]*>'), '');
  }

  /// Escape characters commonly used in SQL injection and XSS.
  static String _escapeSpecialChars(String input) {
    // Replace dangerous sequences but keep normal punctuation
    return input
        .replaceAll(RegExp(r'<script', caseSensitive: false), '')
        .replaceAll(RegExp(r'javascript:', caseSensitive: false), '')
        .replaceAll(RegExp(r'on\w+\s*=', caseSensitive: false), '') // onclick=, onerror=, etc.
        .replaceAll(RegExp(r'data:\s*text/html', caseSensitive: false), '');
  }

  /// Normalize whitespace: collapse multiple spaces and remove control characters.
  static String _normalizeWhitespace(String input) {
    return input
        .replaceAll(RegExp(r'[\x01-\x08\x0B\x0C\x0E-\x1F\x7F]'), '') // control chars
        .replaceAll(RegExp(r' {2,}'), ' '); // collapse multiple spaces
  }

  /// Check if a filename is safe (no path traversal).
  static bool isSafeFilename(String filename) {
    if (filename.contains('..') ||
        filename.contains('/') ||
        filename.contains('\\') ||
        filename.contains('\x00')) {
      return false;
    }
    // Ensure it has a valid extension
    final parts = filename.split('.');
    if (parts.length < 2 || parts.last.isEmpty) {
      return false;
    }
    return true;
  }

  /// Sanitize a filename for safe storage.
  static String sanitizeFilename(String filename) {
    // Remove path separators and dangerous characters
    String safe = filename
        .replaceAll(RegExp(r'[/\\]'), '_')
        .replaceAll('..', '_')
        .replaceAll('\x00', '');

    // Remove any characters that aren't alphanumeric, dash, underscore, dot, or space
    safe = safe.replaceAll(RegExp(r'[^\w\-. ]'), '_');

    return safe.trim();
  }
}
