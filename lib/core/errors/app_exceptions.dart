/// Custom exception hierarchy for structured error handling.
///
/// All application-level errors extend [AppException] so they can be
/// caught and handled uniformly by the middleware and UI layers.
library;

/// Base exception class for all application errors.
class AppException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;
  final StackTrace? stackTrace;

  const AppException(
    this.message, {
    this.code,
    this.originalError,
    this.stackTrace,
  });

  @override
  String toString() => 'AppException($code): $message';
}

/// Thrown when authentication fails (invalid credentials, expired session, etc.).
class AuthException extends AppException {
  const AuthException(
    super.message, {
    super.code = 'AUTH_ERROR',
    super.originalError,
    super.stackTrace,
  });

  factory AuthException.sessionExpired() => const AuthException(
        'Sesi telah berakhir. Silakan login kembali.',
        code: 'SESSION_EXPIRED',
      );

  factory AuthException.invalidCredentials() => const AuthException(
        'Email atau password tidak valid.',
        code: 'INVALID_CREDENTIALS',
      );

  factory AuthException.unauthorized() => const AuthException(
        'Anda tidak memiliki akses untuk melakukan operasi ini.',
        code: 'UNAUTHORIZED',
      );
}

/// Thrown when input validation fails.
class ValidationException extends AppException {
  final Map<String, String> fieldErrors;

  const ValidationException(
    super.message, {
    this.fieldErrors = const {},
    super.code = 'VALIDATION_ERROR',
    super.originalError,
    super.stackTrace,
  });

  factory ValidationException.requiredField(String fieldName) =>
      ValidationException(
        '$fieldName wajib diisi.',
        fieldErrors: {fieldName: '$fieldName wajib diisi.'},
      );

  factory ValidationException.invalidFormat(
          String fieldName, String expected) =>
      ValidationException(
        'Format $fieldName tidak valid. $expected',
        fieldErrors: {fieldName: 'Format tidak valid. $expected'},
      );
}

/// Thrown when a network or connectivity error occurs.
class NetworkException extends AppException {
  const NetworkException(
    super.message, {
    super.code = 'NETWORK_ERROR',
    super.originalError,
    super.stackTrace,
  });

  factory NetworkException.noConnection() => const NetworkException(
        'Tidak ada koneksi internet. Periksa jaringan Anda.',
        code: 'NO_CONNECTION',
      );

  factory NetworkException.timeout() => const NetworkException(
        'Koneksi timeout. Silakan coba lagi.',
        code: 'TIMEOUT',
      );
}

/// Thrown when a storage (file upload/download) operation fails.
class StorageException extends AppException {
  const StorageException(
    super.message, {
    super.code = 'STORAGE_ERROR',
    super.originalError,
    super.stackTrace,
  });

  factory StorageException.fileTooLarge(int maxSizeBytes) => StorageException(
        'Ukuran file melebihi batas maksimum (${maxSizeBytes ~/ (1024 * 1024)} MB).',
        code: 'FILE_TOO_LARGE',
      );

  factory StorageException.unsupportedType(String extension) =>
      StorageException(
        'Tipe file .$extension tidak didukung.',
        code: 'UNSUPPORTED_TYPE',
      );
}

/// Thrown when rate limiting is triggered.
class RateLimitException extends AppException {
  final Duration retryAfter;

  const RateLimitException(
    super.message, {
    this.retryAfter = const Duration(minutes: 1),
    super.code = 'RATE_LIMIT',
    super.originalError,
    super.stackTrace,
  });

  factory RateLimitException.loginAttempts() => const RateLimitException(
        'Terlalu banyak percobaan login. Silakan tunggu beberapa saat.',
        retryAfter: Duration(minutes: 1),
        code: 'LOGIN_RATE_LIMIT',
      );

  factory RateLimitException.apiCalls() => const RateLimitException(
        'Terlalu banyak permintaan. Silakan tunggu beberapa saat.',
        retryAfter: Duration(minutes: 1),
        code: 'API_RATE_LIMIT',
      );
}

/// Thrown when a database/CRUD operation fails.
class DatabaseException extends AppException {
  const DatabaseException(
    super.message, {
    super.code = 'DATABASE_ERROR',
    super.originalError,
    super.stackTrace,
  });
}
