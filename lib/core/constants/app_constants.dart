/// Centralized application constants.
///
/// All magic strings, role names, document statuses, file constraints, and
/// other app-wide values are defined here to ensure consistency and
/// prevent duplication across the codebase.
class AppConstants {
  AppConstants._();

  // ── User Roles ──────────────────────────────────────────────────────
  static const String roleSuperAdmin = 'super_admin';
  static const String roleAdmin = 'admin';
  static const String roleEditor = 'editor';
  static const String roleViewer = 'viewer';

  static const List<String> allRoles = [
    roleSuperAdmin,
    roleAdmin,
    roleEditor,
    roleViewer,
  ];

  /// Roles that can manage other users.
  static const List<String> userManagementRoles = [roleSuperAdmin];

  /// Roles that can approve/reject documents.
  static const List<String> documentApprovalRoles = [
    roleSuperAdmin,
    roleAdmin,
  ];

  /// Roles that can upload documents.
  static const List<String> documentUploadRoles = [
    roleSuperAdmin,
    roleAdmin,
    roleEditor,
  ];

  /// Roles that can delete documents.
  static const List<String> documentDeleteRoles = [
    roleSuperAdmin,
    roleAdmin,
  ];

  // ── Document Statuses ───────────────────────────────────────────────
  static const String statusPending = 'Pending';
  static const String statusAktif = 'Aktif';
  static const String statusArsip = 'Arsip';
  static const String statusDitolak = 'Ditolak';
  static const String statusKadaluarsa = 'Kadaluarsa';

  static const List<String> allStatuses = [
    statusPending,
    statusAktif,
    statusArsip,
    statusDitolak,
    statusKadaluarsa,
  ];

  // ── File Constraints ────────────────────────────────────────────────
  /// Maximum file upload size in bytes (50 MB).
  static const int maxUploadSizeBytes = 50 * 1024 * 1024;

  /// Allowed file extensions for upload.
  static const List<String> allowedFileExtensions = [
    'pdf',
    'doc',
    'docx',
    'xls',
    'xlsx',
    'png',
    'jpg',
    'jpeg',
  ];

  /// Allowed MIME types for upload.
  static const List<String> allowedMimeTypes = [
    'application/pdf',
    'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'application/vnd.ms-excel',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'image/png',
    'image/jpeg',
  ];

  // ── Input Validation Limits ─────────────────────────────────────────
  static const int maxNameLength = 100;
  static const int maxEmailLength = 254;
  static const int maxDescriptionLength = 500;
  static const int maxDocumentNameLength = 200;
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 128;

  // ── Rate Limiting ───────────────────────────────────────────────────
  /// Max login attempts per minute.
  static const int maxLoginAttemptsPerMinute = 5;

  /// Max API calls per minute.
  static const int maxApiCallsPerMinute = 60;

  /// Max uploads per hour.
  static const int maxUploadsPerHour = 10;

  // ── Supabase Table Names ────────────────────────────────────────────
  static const String tableProfiles = 'profiles';
  static const String tableDocuments = 'documents';
  static const String tableDocumentVersions = 'document_versions';
  static const String tableActivityLogs = 'activity_logs';

  // ── Supabase Storage Buckets ────────────────────────────────────────
  static const String storageBucket = 'documents';
}
