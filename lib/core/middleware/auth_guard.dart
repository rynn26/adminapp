import 'package:supabase_flutter/supabase_flutter.dart' hide AuthException;

import '../constants/app_constants.dart';
import '../errors/app_exceptions.dart';
import '../logging/app_logger.dart';

/// Service-level authentication guard.
///
/// Validates the active session and checks user role permissions
/// before allowing protected operations to proceed.
class AuthGuard {
  AuthGuard._();

  /// Verify that a valid session exists, throwing [AuthException] if not.
  static void requireAuth() {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      throw AuthException.sessionExpired();
    }

    // Check if token has expired
    final expiresAt = session.expiresAt;
    if (expiresAt != null) {
      final expiryDate =
          DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000);
      if (DateTime.now().isAfter(expiryDate)) {
        AppLogger.warning('Session token has expired', tag: 'AuthGuard');
        throw AuthException.sessionExpired();
      }
    }
  }

  /// Verify that the current user has one of the [allowedRoles].
  ///
  /// Requires [currentUserRole] to be fetched from the profiles table.
  /// Throws [AuthException.unauthorized] if the role is not permitted.
  static void requireRole(
    String? currentUserRole,
    List<String> allowedRoles,
  ) {
    requireAuth();

    if (currentUserRole == null || !allowedRoles.contains(currentUserRole)) {
      AppLogger.warning(
        'Role check failed: user role "$currentUserRole" not in $allowedRoles',
        tag: 'AuthGuard',
      );
      throw AuthException.unauthorized();
    }
  }

  /// Check if the current user is a super admin.
  static void requireSuperAdmin(String? currentUserRole) {
    requireRole(currentUserRole, AppConstants.userManagementRoles);
  }

  /// Check if the current user can approve/reject documents.
  static void requireDocumentApproval(String? currentUserRole) {
    requireRole(currentUserRole, AppConstants.documentApprovalRoles);
  }

  /// Check if the current user can upload documents.
  static void requireDocumentUpload(String? currentUserRole) {
    requireRole(currentUserRole, AppConstants.documentUploadRoles);
  }

  /// Check if the current user can delete documents.
  static void requireDocumentDelete(String? currentUserRole) {
    requireRole(currentUserRole, AppConstants.documentDeleteRoles);
  }

  /// Whether a valid session currently exists (non-throwing check).
  static bool get isAuthenticated {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) return false;

    final expiresAt = session.expiresAt;
    if (expiresAt != null) {
      final expiryDate =
          DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000);
      if (DateTime.now().isAfter(expiryDate)) return false;
    }
    return true;
  }
}
