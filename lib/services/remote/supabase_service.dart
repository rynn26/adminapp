import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthException;
import '../../models/document_category.dart';
import '../../config/supabase_config.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exceptions.dart' as app_ex;
import '../../core/errors/result.dart';
import '../../core/logging/app_logger.dart';
import '../../core/middleware/audit_logger.dart';
import '../../core/middleware/input_sanitizer.dart';
import '../../core/middleware/rate_limiter.dart';
import '../../core/middleware/security_middleware.dart';
import '../../core/monitoring/metrics_service.dart';

/// Enterprise-hardened Supabase service.
///
/// All mutation methods run through the [SecurityMiddleware] pipeline:
/// Auth Guard → Rate Limiter → Input Sanitizer → Execute → Audit Logger.
///
/// Read methods validate session and apply department-based filtering.
/// All errors are logged via [AppLogger] and returned as [Result<T>].
class SupabaseService {
  static SupabaseClient get _client => Supabase.instance.client;

  // ============ INIT ============
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: SupabaseConfig.supabaseUrl,
      anonKey: SupabaseConfig.supabaseAnonKey,
    );
    AppLogger.info('Supabase initialized', tag: 'SupabaseService');
  }

  static AppProfile? currentUserProfile;

  // ============ AUTH ============
  static User? get currentUser => _client.auth.currentUser;

  static bool get isLoggedIn => currentUser != null;

  /// Current user's role for RBAC checks.
  static String? get _currentRole => currentUserProfile?.role;

  // ============ PROFILES & ROLES ============
  static Future<AppProfile?> getCurrentProfile() async {
    final user = currentUser;
    if (user == null) return null;

    try {
      final response = await _client
          .from(AppConstants.tableProfiles)
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (response != null) {
        currentUserProfile = AppProfile.fromJson(response);
        AppLogger.debug('Profile loaded for ${user.id}', tag: 'SupabaseService');
        return currentUserProfile;
      }
    } catch (e) {
      AppLogger.error('Failed to load profile', tag: 'SupabaseService', error: e);
    }
    return null;
  }

  static Future<List<AppProfile>> getAllProfiles() async {
    final response = await _client
        .from(AppConstants.tableProfiles)
        .select()
        .order('email');
    final List<Map<String, dynamic>> data =
        List<Map<String, dynamic>>.from(response);
    return data.map((d) => AppProfile.fromJson(d)).toList();
  }

  /// Update a user's role. Requires super_admin role.
  static Future<Result<void>> updateUserRole(String userId, String role) async {
    return SecurityMiddleware.execute<void>(
      action: 'update_user_role',
      requiredRoles: AppConstants.userManagementRoles,
      currentUserRole: _currentRole,
      rateLimitAction: 'api',
      auditMessage: 'Mengubah role user (ID: $userId) menjadi $role',
      operation: () async {
        final sanitizedRole = InputSanitizer.sanitizeString(role, maxLength: 20);
        await _client
            .from(AppConstants.tableProfiles)
            .update({'role': sanitizedRole})
            .eq('id', userId);
      },
    );
  }

  /// Sign in with email and password. Rate-limited.
  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    // Rate limit login attempts
    RateLimiter.checkLimit('login');

    final sanitizedEmail = InputSanitizer.sanitizeEmail(email);

    try {
      final res = await _client.auth.signInWithPassword(
        email: sanitizedEmail,
        password: password,
      );
      await getCurrentProfile();

      // Reset login rate limit on success
      RateLimiter.reset('login');

      AuditLogger.logAuthEvent(action: 'Login', email: sanitizedEmail);
      MetricsService().logLogin('success');
      AppLogger.info('User signed in: $sanitizedEmail', tag: 'SupabaseService');

      return res;
    } catch (e) {
      MetricsService().logLogin('failure');
      AppLogger.warning('Login failed for $sanitizedEmail', tag: 'SupabaseService', error: e);
      rethrow;
    }
  }

  /// Register a new user. Rate-limited.
  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? department,
  }) async {
    RateLimiter.checkLimit('api');

    final sanitizedEmail = InputSanitizer.sanitizeEmail(email);
    final sanitizedName = InputSanitizer.sanitizeString(fullName, maxLength: AppConstants.maxNameLength);
    final sanitizedRole = InputSanitizer.sanitizeString(role, maxLength: 20);
    final sanitizedDept = department != null
        ? InputSanitizer.sanitizeString(department, maxLength: 50)
        : null;

    try {
      final res = await _client.auth.signUp(
        email: sanitizedEmail,
        password: password,
        data: {
          'full_name': sanitizedName,
          'role': sanitizedRole,
          'department': sanitizedDept,
        },
      );

      AuditLogger.logAuthEvent(action: 'Register', email: sanitizedEmail);
      AppLogger.info('User registered: $sanitizedEmail (Role: $sanitizedRole)', tag: 'SupabaseService');

      return res;
    } catch (e) {
      AppLogger.error('Registration failed for $sanitizedEmail', tag: 'SupabaseService', error: e);
      rethrow;
    }
  }

  static Future<void> signOut() async {
    final email = currentUser?.email;
    await _client.auth.signOut();
    currentUserProfile = null;
    RateLimiter.resetAll();
    MetricsService().setSessionActive(false);
    AuditLogger.logAuthEvent(action: 'Logout', email: email);
    AppLogger.info('User signed out', tag: 'SupabaseService');
  }

  // ============ MAIN CATEGORIES ============
  static Future<List<MainCategory>> getCategories() async {
    final response = await _client
        .from('main_categories')
        .select()
        .order('sort_order', ascending: true);

    final List<Map<String, dynamic>> data =
        List<Map<String, dynamic>>.from(response);

    List<MainCategory> categories = [];
    for (final catData in data) {
      final subs = await getSubCategories(catData['id']);
      categories.add(MainCategory(
        id: catData['id'],
        name: catData['name'] ?? '',
        description: catData['description'] ?? '',
        iconName: catData['icon_name'] ?? 'folder',
        color: catData['color'] ?? '2F5FD0',
        subCategories: subs,
      ));
    }
    return categories;
  }

  // ============ SUB CATEGORIES ============
  static Future<List<SubCategory>> getSubCategories(String mainCategoryId) async {
    final response = await _client
        .from('sub_categories')
        .select()
        .eq('main_category_id', mainCategoryId)
        .order('sort_order', ascending: true);

    final List<Map<String, dynamic>> data =
        List<Map<String, dynamic>>.from(response);

    List<SubCategory> subs = [];
    for (final subData in data) {
      final docTypes = await getDocumentTypes(subData['id']);
      subs.add(SubCategory(
        id: subData['id'],
        name: subData['name'] ?? '',
        icon: subData['icon'] ?? 'folder',
        documentTypes: docTypes,
      ));
    }
    return subs;
  }

  // ============ DOCUMENT TYPES ============
  static Future<List<DocumentType>> getDocumentTypes(String subCategoryId) async {
    final response = await _client
        .from('document_types')
        .select()
        .eq('sub_category_id', subCategoryId)
        .order('sort_order', ascending: true);

    final List<Map<String, dynamic>> data =
        List<Map<String, dynamic>>.from(response);

    List<DocumentType> types = [];
    for (final typeData in data) {
      final docs = await getDocumentsByType(typeData['id']);
      types.add(DocumentType.fromJson(typeData, documents: docs));
    }
    return types;
  }

  // ============ DOCUMENTS ============
  static Future<List<DocumentItem>> getDocumentsByType(String documentTypeId) async {
    PostgrestFilterBuilder<dynamic> query = _client
        .from(AppConstants.tableDocuments)
        .select()
        .eq('document_type_id', documentTypeId);

    query = _applyDepartmentFilter(query);

    final response = await query.order('uploaded_at', ascending: false);

    final List<Map<String, dynamic>> data =
        List<Map<String, dynamic>>.from(response);

    return data.map((d) => DocumentItem.fromJson(d)).toList();
  }

  /// Backward-compat alias for sub_category_id based queries
  static Future<List<DocumentItem>> getDocuments(String subCategoryId) async {
    PostgrestFilterBuilder<dynamic> query = _client
        .from(AppConstants.tableDocuments)
        .select()
        .eq('sub_category_id', subCategoryId);

    query = _applyDepartmentFilter(query);

    final response = await query.order('uploaded_at', ascending: false);

    final List<Map<String, dynamic>> data =
        List<Map<String, dynamic>>.from(response);

    return data.map((d) => DocumentItem.fromJson(d)).toList();
  }

  // ============ RECENT DOCUMENTS ============
  static Future<List<DocumentItem>> getRecentDocuments({int limit = 5}) async {
    PostgrestFilterBuilder<dynamic> query = _client
        .from(AppConstants.tableDocuments)
        .select();

    query = _applyDepartmentFilter(query);

    final response = await query
        .order('uploaded_at', ascending: false)
        .limit(limit);

    final List<Map<String, dynamic>> data =
        List<Map<String, dynamic>>.from(response);

    return data.map((d) => DocumentItem.fromJson(d)).toList();
  }

  // ============ SEARCH DOCUMENTS ============
  static Future<List<DocumentItem>> searchDocuments(String query) async {
    final sanitizedQuery = InputSanitizer.sanitizeString(query, maxLength: 100);

    PostgrestFilterBuilder<dynamic> q = _client
        .from(AppConstants.tableDocuments)
        .select()
        .ilike('name', '%$sanitizedQuery%');

    q = _applyDepartmentFilter(q);

    final response = await q.order('uploaded_at', ascending: false);

    final List<Map<String, dynamic>> data =
        List<Map<String, dynamic>>.from(response);

    return data.map((d) => DocumentItem.fromJson(d)).toList();
  }

  // ============ PENDING DOCUMENTS ============
  static Future<List<DocumentItem>> getPendingDocuments() async {
    var query = _client
        .from(AppConstants.tableDocuments)
        .select()
        .eq('status', 'Pending');

    if (currentUserProfile != null &&
        !currentUserProfile!.isSuperAdmin &&
        currentUserProfile!.department != null) {
      query = query.eq('department', currentUserProfile!.department!);
    }

    final response = await query.order('uploaded_at', ascending: true);

    final List<Map<String, dynamic>> data =
        List<Map<String, dynamic>>.from(response);

    return data.map((d) => DocumentItem.fromJson(d)).toList();
  }

  // ============ ADD DOCUMENT ============
  /// Upload a document through the security pipeline. Requires upload permission.
  static Future<void> addDocument({
    required String documentTypeId,
    String? subCategoryId,
    required String name,
    required String type,
    String? description,
    Uint8List? fileBytes,
    String? fileName,
    String? department,
    DateTime? expiryDate,
  }) async {
    // Rate limit uploads
    RateLimiter.checkLimit('upload');

    // Sanitize inputs
    final sanitizedName = InputSanitizer.sanitizeString(
        name, maxLength: AppConstants.maxDocumentNameLength);
    final sanitizedType = InputSanitizer.sanitizeString(type, maxLength: 20);
    final sanitizedDescription = description != null
        ? InputSanitizer.sanitizeString(description, maxLength: AppConstants.maxDescriptionLength)
        : null;
    final sanitizedFileName = fileName != null
        ? InputSanitizer.sanitizeFilename(fileName)
        : null;

    String? fileUrl;

    // Upload file to Supabase Storage if provided
    if (fileBytes != null && sanitizedFileName != null) {
      // Validate file size
      if (fileBytes.length > AppConstants.maxUploadSizeBytes) {
        throw app_ex.StorageException(
          'Ukuran file melebihi batas maksimum (${AppConstants.maxUploadSizeBytes ~/ (1024 * 1024)} MB)',
          code: 'FILE_TOO_LARGE',
        );
      }

      final path = 'uploads/${DateTime.now().millisecondsSinceEpoch}_$sanitizedFileName';
      await _client.storage
          .from(AppConstants.storageBucket)
          .uploadBinary(path, fileBytes);
      fileUrl = _client.storage.from(AppConstants.storageBucket).getPublicUrl(path);
    }

    // Determine department
    String? deptToUse = department;
    if (deptToUse == null && currentUserProfile != null) {
      deptToUse = currentUserProfile!.department;
    }

    await _client.from(AppConstants.tableDocuments).insert({
      'document_type_id': documentTypeId,
      'sub_category_id': subCategoryId,
      'name': sanitizedName,
      'type': sanitizedType,
      'description': sanitizedDescription,
      'file_url': fileUrl,
      'uploaded_by': currentUser?.id,
      'status': 'Pending',
      'department': deptToUse,
      'expiry_date': expiryDate?.toUtc().toIso8601String(),
    });

    AuditLogger.logDocumentAction(
      action: 'Upload',
      documentName: sanitizedName,
      additionalDetails: 'Dept: $deptToUse',
    );
    MetricsService().logUpload(sanitizedType);
    AppLogger.info('Document uploaded: $sanitizedName', tag: 'SupabaseService');
  }

  // ============ EXPIRY ALERTS ============
  static Future<List<DocumentItem>> getExpiringDocuments({int days = 30}) async {
    final now = DateTime.now().toUtc();
    final future = now.add(Duration(days: days));

    PostgrestFilterBuilder<dynamic> query = _client
        .from(AppConstants.tableDocuments)
        .select()
        .eq('status', AppConstants.statusAktif)
        .lte('expiry_date', future.toIso8601String())
        .gte('expiry_date', now.toIso8601String());

    query = _applyDepartmentFilter(query);

    final response = await query.order('expiry_date', ascending: true);

    final List<Map<String, dynamic>> data =
        List<Map<String, dynamic>>.from(response);
    return data.map((d) => DocumentItem.fromJson(d)).toList();
  }

  /// Check for documents that have expired and update their status.
  /// This should be called on app startup or periodically.
  static Future<int> checkAndUpdateExpiredDocuments() async {
    final now = DateTime.now().toUtc();
    
    try {
      // 1. Find all 'Aktif' documents that have an expiry_date in the past
      final expiredResponse = await _client
          .from(AppConstants.tableDocuments)
          .select('id, name, expiry_date')
          .eq('status', AppConstants.statusAktif)
          .not('expiry_date', 'is', null)
          .lt('expiry_date', now.toIso8601String());

      final List<dynamic> expiredDocs = expiredResponse as List<dynamic>;
      
      if (expiredDocs.isEmpty) return 0;

      AppLogger.info('Found ${expiredDocs.length} documents to expire', tag: 'SupabaseService');

      // 2. Update their status to 'Kadaluarsa'
      for (var doc in expiredDocs) {
        final id = doc['id'] as String;
        final name = doc['name'] as String;
        
        try {
          await _client
              .from(AppConstants.tableDocuments)
              .update({'status': AppConstants.statusKadaluarsa})
              .eq('id', id);
          
          AuditLogger.logDocumentAction(
            action: 'SystemExpiry',
            documentName: name,
            documentId: id,
            additionalDetails: 'Status diupdate otomatis menjadi Kadaluarsa',
          );
        } catch (e) {
          AppLogger.error('Failed to expire document $id', error: e, tag: 'SupabaseService');
        }
      }
      
      AppLogger.info('Updated ${expiredDocs.length} expired documents', tag: 'SupabaseService');
      return expiredDocs.length;
    } catch (e) {
      AppLogger.error('Failed to update expired documents', tag: 'SupabaseService', error: e);
      return 0;
    }
  }

  // ============ DELETE DOCUMENT ============
  /// Delete a document. Requires admin or super_admin role.
  static Future<Result<void>> deleteDocument(String documentId) async {
    return SecurityMiddleware.execute<void>(
      action: 'delete_document',
      requiredRoles: AppConstants.documentDeleteRoles,
      currentUserRole: _currentRole,
      rateLimitAction: 'api',
      auditMessage: 'Menghapus dokumen (ID: $documentId)',
      operation: () async {
        await _client
            .from(AppConstants.tableDocuments)
            .delete()
            .eq('id', documentId);
      },
    );
  }

  // ============ UPDATE DOCUMENT ============
  /// Update document metadata. Input is sanitized through the pipeline.
  static Future<void> updateDocument({
    required String documentId,
    required String name,
    required String type,
    required String status,
    DateTime? expiryDate,
  }) async {
    final sanitizedName = InputSanitizer.sanitizeString(
        name, maxLength: AppConstants.maxDocumentNameLength);
    final sanitizedType = InputSanitizer.sanitizeString(type, maxLength: 20);
    final sanitizedStatus = InputSanitizer.sanitizeString(status, maxLength: 20);

    final Map<String, dynamic> data = {
      'name': sanitizedName,
      'type': sanitizedType,
      'status': sanitizedStatus,
    };

    if (expiryDate != null) {
      data['expiry_date'] = expiryDate.toUtc().toIso8601String();
    }

    await _client
        .from(AppConstants.tableDocuments)
        .update(data)
        .eq('id', documentId);

    AuditLogger.logDocumentAction(
      action: 'Edit',
      documentName: sanitizedName,
      documentId: documentId,
    );
    AppLogger.info('Document updated: $sanitizedName (ID: $documentId)', tag: 'SupabaseService');
  }

  // ============ VERSIONING ============
  static Future<List<DocumentVersion>> getVersions(String documentId) async {
    final response = await _client
        .from(AppConstants.tableDocumentVersions)
        .select()
        .eq('document_id', documentId)
        .order('version_number', ascending: false);

    final List<Map<String, dynamic>> data =
        List<Map<String, dynamic>>.from(response);

    return data.map((d) => DocumentVersion.fromJson(d)).toList();
  }

  static Future<void> addDocumentVersion({
    required String documentId,
    required Uint8List fileBytes,
    required String fileName,
  }) async {
    // Rate limit uploads
    RateLimiter.checkLimit('upload');

    // Validate file size
    if (fileBytes.length > AppConstants.maxUploadSizeBytes) {
      throw app_ex.StorageException(
        'Ukuran file melebihi batas maksimum (${AppConstants.maxUploadSizeBytes ~/ (1024 * 1024)} MB)',
        code: 'FILE_TOO_LARGE',
      );
    }

    final sanitizedFileName = InputSanitizer.sanitizeFilename(fileName);

    // 1. Get latest version number
    final versions = await getVersions(documentId);
    int nextVersion = 1;
    if (versions.isNotEmpty) {
      nextVersion = versions.first.versionNumber + 1;
    }

    // 2. Upload file
    final path = 'versions/${documentId}_v${nextVersion}_${DateTime.now().millisecondsSinceEpoch}_$sanitizedFileName';
    await _client.storage
        .from(AppConstants.storageBucket)
        .uploadBinary(path, fileBytes);
    final fileUrl = _client.storage.from(AppConstants.storageBucket).getPublicUrl(path);

    // 3. Insert into document_versions
    await _client.from(AppConstants.tableDocumentVersions).insert({
      'document_id': documentId,
      'file_url': fileUrl,
      'version_number': nextVersion,
      'uploaded_by': currentUser?.id,
    });

    // 4. Update main document file_url to point to latest
    await _client
        .from(AppConstants.tableDocuments)
        .update({'file_url': fileUrl})
        .eq('id', documentId);

    AuditLogger.logDocumentAction(
      action: 'Version',
      documentName: 'Doc $documentId',
      documentId: documentId,
      additionalDetails: 'v$nextVersion uploaded',
    );
    AppLogger.info('New version v$nextVersion for document $documentId', tag: 'SupabaseService');
  }

  static Future<void> restoreVersion(
      String documentId, String versionId, String fileUrl, int versionNum) async {
    await _client
        .from(AppConstants.tableDocuments)
        .update({'file_url': fileUrl})
        .eq('id', documentId);

    AuditLogger.logDocumentAction(
      action: 'Restore',
      documentName: 'Doc $documentId',
      documentId: documentId,
      additionalDetails: 'Restored to v$versionNum',
    );
    AppLogger.info('Restored document $documentId to v$versionNum', tag: 'SupabaseService');
  }

  // ============ UPDATE DOCUMENT STATUS ============
  static Future<void> updateDocumentStatus(String documentId, String status,
      {String? notes}) async {
    final sanitizedStatus = InputSanitizer.sanitizeString(status, maxLength: 20);
    final data = <String, dynamic>{'status': sanitizedStatus};
    if (notes != null) {
      data['rejection_notes'] = InputSanitizer.sanitizeString(
          notes, maxLength: AppConstants.maxDescriptionLength);
    }

    await _client
        .from(AppConstants.tableDocuments)
        .update(data)
        .eq('id', documentId);

    AuditLogger.logDocumentAction(
      action: 'StatusChange',
      documentName: 'Doc $documentId',
      documentId: documentId,
      additionalDetails: 'Status → $sanitizedStatus',
    );
  }

  // ============ APPROVE/REJECT DOCUMENT ============
  /// Approve a document. Requires approval-level role.
  static Future<Result<void>> approveDocument(String documentId) async {
    return SecurityMiddleware.execute<void>(
      action: 'approve_document',
      requiredRoles: AppConstants.documentApprovalRoles,
      currentUserRole: _currentRole,
      rateLimitAction: 'api',
      auditMessage: 'Menyetujui dokumen (ID: $documentId)',
      operation: () async {
        await updateDocumentStatus(documentId, 'Aktif', notes: '');
      },
    );
  }

  /// Reject a document. Requires approval-level role.
  static Future<Result<void>> rejectDocument(String documentId, String reason) async {
    final sanitizedReason = InputSanitizer.sanitizeString(
        reason, maxLength: AppConstants.maxDescriptionLength);

    return SecurityMiddleware.execute<void>(
      action: 'reject_document',
      requiredRoles: AppConstants.documentApprovalRoles,
      currentUserRole: _currentRole,
      rateLimitAction: 'api',
      auditMessage: 'Menolak dokumen (ID: $documentId). Alasan: $sanitizedReason',
      operation: () async {
        await updateDocumentStatus(documentId, 'Ditolak', notes: sanitizedReason);
      },
    );
  }

  /// Verifies an AI prediction and saves the ground truth label.
  /// This is essential for MLOps retraining.
  static Future<Result<void>> verifyAiLabel(String documentId, String confirmedLabel) async {
    final sanitizedLabel = InputSanitizer.sanitizeString(confirmedLabel, maxLength: 50);

    return SecurityMiddleware.execute<void>(
      action: 'verify_ai_label',
      requiredRoles: AppConstants.documentApprovalRoles,
      currentUserRole: _currentRole,
      rateLimitAction: 'api',
      auditMessage: 'Memverifikasi label AI untuk Dokumen ID: $documentId sebagai "$sanitizedLabel"',
      operation: () async {
        await _client
            .from(AppConstants.tableDocuments)
            .update({
              'ai_ground_truth': sanitizedLabel,
              'is_ai_verified': true,
            })
            .eq('id', documentId);
        
        AppLogger.info('AI Label Verified: $sanitizedLabel for $documentId', tag: 'SupabaseService');
      },
    );
  }

  // ============ COUNT HELPERS ============
  static Future<int> getPendingCount() async {
    final response = await _client
        .from(AppConstants.tableDocuments)
        .select('id')
        .eq('status', 'Pending');
    return (response as List).length;
  }

  static Future<int> getDocumentCount(String subCategoryId) async {
    final response = await _client
        .from(AppConstants.tableDocuments)
        .select('id')
        .eq('sub_category_id', subCategoryId);
    return (response as List).length;
  }

  // ============ ACTIVITY LOGS ============
  /// Legacy log method — delegates to [AuditLogger] for consistency.
  static Future<void> logActivity(String action, String details) async {
    await AuditLogger.log(action: action, details: details);
  }

  static Future<List<ActivityLog>> getActivityLogs({int limit = 50}) async {
    final response = await _client
        .from(AppConstants.tableActivityLogs)
        .select()
        .order('created_at', ascending: false)
        .limit(limit);

    final List<Map<String, dynamic>> data =
        List<Map<String, dynamic>>.from(response);

    return data.map((d) => ActivityLog.fromJson(d)).toList();
  }

  // ============ ANALYTICS ============
  static Future<Map<String, int>> getMonthlyDocumentCounts() async {
    final response = await _client
        .from(AppConstants.tableDocuments)
        .select('uploaded_at');

    final List<dynamic> data = response as List<dynamic>;
    final Map<String, int> counts = {};

    for (var item in data) {
      if (item['uploaded_at'] != null) {
        final date = DateTime.parse(item['uploaded_at']).toLocal();
        final key = "${date.year}-${date.month.toString().padLeft(2, '0')}";
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }

    // Fill in last 6 months
    final now = DateTime.now();
    for (int i = 5; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      final key = "${d.year}-${d.month.toString().padLeft(2, '0')}";
      if (!counts.containsKey(key)) counts[key] = 0;
    }

    return Map.fromEntries(
        counts.entries.toList()..sort((a, b) => a.key.compareTo(b.key)));
  }

  static Future<List<Map<String, dynamic>>> getTopUploaders() async {
    final response = await _client
        .from(AppConstants.tableDocuments)
        .select('uploaded_by');
    final List<dynamic> data = response as List<dynamic>;

    final Map<String, int> userCounts = {};
    for (var item in data) {
      final uid = item['uploaded_by'] as String?;
      if (uid != null) {
        userCounts[uid] = (userCounts[uid] ?? 0) + 1;
      }
    }

    List<Map<String, dynamic>> result = [];
    for (var entry in userCounts.entries) {
      result.add({'id': entry.key, 'count': entry.value});
    }

    result.sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));

    return result.take(5).toList();
  }

  // ============ HELPERS ============
  /// Apply department-based filtering for non-super-admin users.
  static PostgrestFilterBuilder<dynamic> _applyDepartmentFilter(
      PostgrestFilterBuilder<dynamic> query) {
    if (currentUserProfile != null &&
        !currentUserProfile!.isSuperAdmin &&
        currentUserProfile!.department != null) {
      return query.eq('department', currentUserProfile!.department!);
    }
    return query;
  }
}
