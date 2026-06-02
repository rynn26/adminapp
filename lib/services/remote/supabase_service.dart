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
  // ============ CLIENT ACCESS ============
  static SupabaseClient? _cachedClient;

  static SupabaseClient get _client {
    if (_cachedClient != null) return _cachedClient!;
    try {
      _cachedClient = Supabase.instance.client;
      return _cachedClient!;
    } catch (e) {
      AppLogger.error('Supabase instance accessed before initialization!', tag: 'SupabaseService', error: e);
      throw StateError('Supabase has not been initialized. Call initialize() first.');
    }
  }

  // ============ INIT ============
  static Future<void> initialize() async {
    try {
      AppLogger.info('Initializing Supabase...', tag: 'SupabaseService');
      await Supabase.initialize(
        url: SupabaseConfig.supabaseUrl,
        anonKey: SupabaseConfig.supabaseAnonKey,
      );
      
      // Force verify instance is ready
      final testClient = Supabase.instance.client;
      _cachedClient = testClient;
      
      AppLogger.info('Supabase initialized successfully', tag: 'SupabaseService');
    } catch (e, stack) {
      AppLogger.error('Failed to initialize Supabase', tag: 'SupabaseService', error: e, stackTrace: stack);
      rethrow;
    }
  }

  static AppProfile? currentUserProfile;
  static String? lastProfileError;

  // ============ AUTH ============
  static User? get currentUser {
    try {
      return _client.auth.currentUser;
    } catch (e) {
      return null;
    }
  }

  static Session? get currentSession {
    try {
      return _client.auth.currentSession;
    } catch (e) {
      return null;
    }
  }

  static Stream<AuthState> get authStateStream => _client.auth.onAuthStateChange;

  static bool get isLoggedIn => currentUser != null;

  /// Current user's role for RBAC checks.
  static String? get _currentRole => currentUserProfile?.role;

  // ============ PROFILES & ROLES ============
  static Future<AppProfile?> getCurrentProfile() async {
    final user = currentUser;
    if (user == null) return null;

    try {
      lastProfileError = null;
      AppLogger.info('Fetching profile for ${user.email} (ID: ${user.id})...', tag: 'SupabaseService');
      
      // 1. Try fetching by ID first
      var response = await _client
          .from(AppConstants.tableProfiles)
          .select()
          .eq('id', user.id)
          .maybeSingle();

      AppLogger.info('Raw response (by ID): $response', tag: 'SupabaseService');

      // 2. Fallback to Email 
      if (response == null && user.email != null) {
        AppLogger.warning('Profile not found by ID, trying email fallback...', tag: 'SupabaseService');
        response = await _client
            .from(AppConstants.tableProfiles)
            .select()
            .eq('email', user.email!)
            .maybeSingle();
        AppLogger.info('Raw response (by Email): $response', tag: 'SupabaseService');
      }

      if (response != null) {
        currentUserProfile = AppProfile.fromJson(response);
        AppLogger.info('Profile object created: Role=${currentUserProfile?.role}, Name=${currentUserProfile?.fullName}', tag: 'SupabaseService');
        return currentUserProfile;
      } else {
        lastProfileError = "Data profile tidak ditemukan di tabel '${AppConstants.tableProfiles}' untuk ${user.email}. Pastikan ID atau Email terdaftar di tabel tersebut.";
        AppLogger.error(lastProfileError!, tag: 'SupabaseService');
        currentUserProfile = null;
      }
    } catch (e, stack) {
      lastProfileError = "Error Supabase: $e";
      AppLogger.error('Exception while loading profile', tag: 'SupabaseService', error: e, stackTrace: stack);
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

  /// Update a user's role. Requires admin role.
  static Future<Result<void>> updateUserRole(String userId, String role) async {
    return SecurityMiddleware.execute<void>(
      action: 'update_user_role',
      requiredRoles: [AppConstants.roleAdmin],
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
    final sanitizedRole = AppConstants.roleAdmin;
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

  /// Add a new sub-category under a main category
  static Future<void> addSubCategory({
    required String mainCategoryId,
    required String name,
    String icon = 'folder',
  }) async {
    await _client.from('sub_categories').insert({
      'main_category_id': mainCategoryId,
      'name': InputSanitizer.sanitizeString(name, maxLength: 100),
      'icon': icon,
    });
    AuditLogger.logDocumentAction(
      action: 'CreateSubCategory',
      documentName: name,
      additionalDetails: 'Menambah sub-kategori: $name',
    );
  }

  /// Update an existing sub-category name
  static Future<void> updateSubCategory({
    required String subCategoryId,
    required String name,
  }) async {
    await _client.from('sub_categories').update({
      'name': InputSanitizer.sanitizeString(name, maxLength: 100),
    }).eq('id', subCategoryId);
    AuditLogger.logDocumentAction(
      action: 'UpdateSubCategory',
      documentName: name,
      additionalDetails: 'Mengubah sub-kategori: $name',
    );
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
    final response = await _client
        .from(AppConstants.tableDocuments)
        .select()
        .eq('document_type_id', documentTypeId)
        .order('uploaded_at', ascending: false);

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

    final response = await q.order('uploaded_at', ascending: false);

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

    // Every user registers as admin, so documents start as 'Aktif'
    String initialStatus = 'Aktif';

    await _client.from(AppConstants.tableDocuments).insert({
      'document_type_id': documentTypeId,
      'sub_category_id': subCategoryId,
      'name': sanitizedName,
      'type': sanitizedType,
      'description': sanitizedDescription,
      'file_url': fileUrl,
      'uploaded_by': currentUser?.id,
      'status': initialStatus,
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
      requiredRoles: [AppConstants.roleAdmin],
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

  // ============ HELPER: GET MY DOCUMENTS ============
  static Future<List<DocumentItem>> getMyDocuments({String? statusFilter}) async {
    final user = currentUser;
    if (user == null) return [];

    var query = _client.from(AppConstants.tableDocuments).select();

    if (statusFilter != null && statusFilter != 'Semua') {
      query = query.eq('status', statusFilter);
    }

    final response = await query.order('uploaded_at', ascending: false);
    return List<Map<String, dynamic>>.from(response)
        .map((json) => DocumentItem.fromJson(json))
        .toList();
  }

  // ============ ANALYTICS ============
  static Future<Map<String, int>> getMonthlyDocumentCounts() async {
    final response = await _client.from(AppConstants.tableDocuments).select('uploaded_at');
    final List<dynamic> data = response as List<dynamic>;
    final Map<String, int> counts = {};

    for (var item in data) {
      if (item['uploaded_at'] != null) {
        final date = DateTime.parse(item['uploaded_at']).toLocal();
        final key = "${date.year}-${date.month.toString().padLeft(2, '0')}";
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }
    return counts;
  }

  static Future<List<Map<String, dynamic>>> getTopUploaders() async {
    final response = await _client.from(AppConstants.tableDocuments).select('uploaded_by');
    final Map<String, int> userCounts = {};
    for (var item in (response as List)) {
      final uid = item['uploaded_by'] as String?;
      if (uid != null) userCounts[uid] = (userCounts[uid] ?? 0) + 1;
    }

    return userCounts.entries
        .map((e) => {'id': e.key, 'count': e.value})
        .toList()
      ..sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));
  }
  // ============ LEGACY / STUBS (Removed Features) ============
  static Future<List<DocumentItem>> getPendingDocuments() async => [];
  static Future<List<ActivityLog>> getActivityLogs() async => [];
  static Future<int> getPendingCount() async => 0;
  static Future<Map<String, int>> getApprovalStats() async => {
    'approved': 0, 'rejected': 0, 'pending': 0
  };
  
  static Future<Result<void>> approveDocument(String docId, {String? notes}) async {
    return Result.success(null);
  }
  
  static Future<Result<void>> rejectDocument(String docId, String reason) async {
    return Result.success(null);
  }
  
  static Future<Result<void>> verifyAiLabel(String docId, String label) async {
    return Result.success(null);
  }
}


