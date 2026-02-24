import '../errors/app_exceptions.dart';
import '../errors/result.dart';
import '../logging/app_logger.dart';
import 'auth_guard.dart';
import 'audit_logger.dart';
import 'input_sanitizer.dart';
import 'rate_limiter.dart';
import '../monitoring/metrics_service.dart';

/// Security middleware pipeline orchestrator.
///
/// Chains: Auth Guard → Rate Limiter → Input Sanitizer → (execute) → Audit Logger.
///
/// Every service method that touches the database should go through this pipeline.
///
/// Usage:
/// ```dart
/// final result = await SecurityMiddleware.execute<List<Document>>(
///   action: 'read_documents',
///   requireAuth: true,
///   rateLimitAction: 'api',
///   auditMessage: 'Viewed document list',
///   operation: () async => fetchDocumentsFromDB(),
/// );
/// ```
class SecurityMiddleware {
  SecurityMiddleware._();

  /// Execute an operation through the full security pipeline.
  ///
  /// Parameters:
  /// - [action]: Descriptive name for logging (e.g., 'create_document').
  /// - [requireAuth]: Whether to validate the session before proceeding.
  /// - [requiredRoles]: If non-null, verifies the user has one of these roles.
  /// - [currentUserRole]: The current user's role (required if [requiredRoles] is set).
  /// - [rateLimitAction]: Rate limit bucket (e.g., 'api', 'login', 'upload').
  /// - [inputData]: Data map to sanitize before passing to the operation.
  /// - [fieldMaxLengths]: Per-field max lengths for sanitization.
  /// - [auditMessage]: Message to log after operation completes.
  /// - [operation]: The actual database/service operation to execute.
  static Future<Result<T>> execute<T>({
    required String action,
    bool requireAuth = true,
    List<String>? requiredRoles,
    String? currentUserRole,
    String? rateLimitAction,
    Map<String, dynamic>? inputData,
    Map<String, int>? fieldMaxLengths,
    String? auditMessage,
    required Future<T> Function() operation,
  }) async {
    try {
      // 1. Auth Guard
      if (requireAuth) {
        AuthGuard.requireAuth();
      }

      // 2. Role Check
      if (requiredRoles != null) {
        AuthGuard.requireRole(currentUserRole, requiredRoles);
      }

      // 3. Rate Limiting
      if (rateLimitAction != null) {
        RateLimiter.checkLimit(rateLimitAction);
      }

      // 4. Input Sanitization (sanitize in place if provided)
      if (inputData != null) {
        final sanitized = InputSanitizer.sanitizeMap(
          inputData,
          fieldMaxLengths: fieldMaxLengths,
        );
        inputData
          ..clear()
          ..addAll(sanitized);
      }

      // 5. Execute the operation
      final stopwatch = Stopwatch()..start();
      final result = await operation();
      stopwatch.stop();

      // Record metrics
      MetricsService().recordApiDuration(
        action,
        'POST', // Most Supabase actions are essentially POST/RPC
        stopwatch.elapsedMilliseconds / 1000.0,
      );

      // 6. Audit logging (post-operation, non-blocking)
      if (auditMessage != null) {
        // Fire and forget — audit log failure should not affect the operation
        AuditLogger.log(action: action, details: auditMessage);
      }

      AppLogger.debug('Operation "$action" completed successfully',
          tag: 'SecurityMiddleware');

      return Result.success(result);
    } on AuthException catch (e) {
      MetricsService().logError('auth', action);
      AppLogger.warning('Auth failed for "$action": ${e.message}',
          tag: 'SecurityMiddleware');
      return Result.failure(e);
    } on ValidationException catch (e) {
      MetricsService().logError('validation', action);
      AppLogger.info('Validation failed for "$action": ${e.message}',
          tag: 'SecurityMiddleware');
      return Result.failure(e);
    } on RateLimitException catch (e) {
      MetricsService().logError('rate_limit', action);
      AppLogger.warning('Rate limit hit for "$action": ${e.message}',
          tag: 'SecurityMiddleware');
      return Result.failure(e);
    } on AppException catch (e) {
      MetricsService().logError('app_error', action);
      AppLogger.error('App error in "$action": ${e.message}',
          tag: 'SecurityMiddleware', error: e.originalError);
      return Result.failure(e);
    } catch (e, stackTrace) {
      MetricsService().logError('unexpected', action);
      AppLogger.error('Unexpected error in "$action"',
          tag: 'SecurityMiddleware', error: e, stackTrace: stackTrace);
      return Result.failure(
        AppException('Terjadi kesalahan. Silakan coba lagi.',
            originalError: e, stackTrace: stackTrace),
      );
    }
  }

  /// Execute a simple operation without auth (public access).
  static Future<Result<T>> executePublic<T>({
    required String action,
    String? rateLimitAction,
    String? auditMessage,
    required Future<T> Function() operation,
  }) async {
    return execute<T>(
      action: action,
      requireAuth: false,
      rateLimitAction: rateLimitAction,
      auditMessage: auditMessage,
      operation: operation,
    );
  }
}
