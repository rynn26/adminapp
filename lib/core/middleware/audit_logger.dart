import 'package:supabase_flutter/supabase_flutter.dart';

import '../logging/app_logger.dart';

/// Audit logger that records all significant operations to the activity_logs table.
///
/// Part of the security middleware pipeline. Automatically captures user context,
/// timestamps, action type, and affected entity details.
class AuditLogger {
  AuditLogger._();

  /// Log a CRUD operation to the activity_logs table.
  static Future<void> log({
    required String action,
    required String details,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;

      final logEntry = {
        'user_id': user?.id,
        'action': action,
        'details': _truncateDetails(details),
        'created_at': DateTime.now().toUtc().toIso8601String(),
      };

      await client.from('activity_logs').insert(logEntry);

      AppLogger.debug(
        'Audit log recorded: $action',
        tag: 'AuditLogger',
        data: {'action': action, 'details': details},
      );
    } catch (e) {
      // Audit log failure should never crash the app
      AppLogger.error(
        'Failed to write audit log',
        tag: 'AuditLogger',
        error: e,
      );
    }
  }

  /// Log a document operation.
  static Future<void> logDocumentAction({
    required String action,
    required String documentName,
    String? documentId,
    String? additionalDetails,
  }) async {
    final details = StringBuffer('Dokumen: $documentName');
    if (documentId != null) details.write(' (ID: $documentId)');
    if (additionalDetails != null) details.write(' — $additionalDetails');

    await log(action: action, details: details.toString());
  }

  /// Log a user management operation.
  static Future<void> logUserAction({
    required String action,
    required String targetUserId,
    String? targetUserEmail,
    String? details,
  }) async {
    final logDetails = StringBuffer('User: $targetUserId');
    if (targetUserEmail != null) logDetails.write(' ($targetUserEmail)');
    if (details != null) logDetails.write(' — $details');

    await log(action: action, details: logDetails.toString());
  }

  /// Log an authentication event.
  static Future<void> logAuthEvent({
    required String action,
    String? email,
  }) async {
    final details = email != null ? 'Email: $email' : 'N/A';
    await log(action: action, details: details);
  }

  /// Truncate details string to prevent excessively long log entries.
  static String _truncateDetails(String details, {int maxLength = 500}) {
    if (details.length <= maxLength) return details;
    return '${details.substring(0, maxLength)}... (truncated)';
  }
}
