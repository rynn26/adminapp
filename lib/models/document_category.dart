/// Model untuk kategori dokumen hierarki
/// Struktur: MainCategory -> SubCategory -> DocumentItem

library;

class DocumentItem {
  final String? id;
  final String name;
  final String? description;
  final String? date;
  final String status; // Pending, Aktif, Arsip, Ditolak
  final String type; // pdf, word, excel, image
  final String? fileUrl;
  final String? rejectionNotes;
  final String? reviewNotes;
  final String? department;
  final String? expiryDate;
  final String? uploadedBy;
  final bool isAiVerified;
  final String? aiGroundTruth;

  const DocumentItem({
    this.id,
    required this.name,
    this.description,
    this.date,
    this.status = 'Pending',
    this.type = 'pdf',
    this.fileUrl,
    this.rejectionNotes,
    this.reviewNotes,
    this.department,
    this.expiryDate,
    this.uploadedBy,
    this.isAiVerified = false,
    this.aiGroundTruth,
  });

  factory DocumentItem.fromJson(Map<String, dynamic> json) {
    return DocumentItem(
      id: json['id'],
      name: json['name'] ?? '',
      description: json['description'],
      date: json['uploaded_at'] != null
          ? DateTime.parse(json['uploaded_at'])
              .toLocal()
              .toString()
              .substring(0, 10)
          : null,
      status: json['status'] ?? 'Pending',
      type: json['type'] ?? 'pdf',
      fileUrl: json['file_url'],
      rejectionNotes: json['rejection_notes'],
      reviewNotes: json['review_notes'],
      department: json['department'],
      expiryDate: json['expiry_date'] != null
          ? DateTime.parse(json['expiry_date'])
              .toLocal()
              .toString()
              .substring(0, 10)
          : null,
      uploadedBy: json['uploaded_by'],
      isAiVerified: json['is_ai_verified'] ?? false,
      aiGroundTruth: json['ai_ground_truth'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description ?? '',
      'date': date ?? '',
      'status': status,
      'type': type,
      'rejection_notes': rejectionNotes,
      'review_notes': reviewNotes,
      'department': department,
      'expiry_date': expiryDate,
      'is_ai_verified': isAiVerified,
      'ai_ground_truth': aiGroundTruth,
    };
  }
}

class DocumentType {
  final String? id;
  final String name;
  final String description;
  final int sortOrder;
  final List<DocumentItem> documents;

  const DocumentType({
    this.id,
    required this.name,
    this.description = '',
    this.sortOrder = 0,
    this.documents = const [],
  });

  factory DocumentType.fromJson(Map<String, dynamic> json,
      {List<DocumentItem> documents = const []}) {
    return DocumentType(
      id: json['id'],
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      sortOrder: json['sort_order'] ?? 0,
      documents: documents,
    );
  }
}

class SubCategory {
  final String? id;
  final String name;
  final String icon; // icon name identifier
  final List<DocumentType> documentTypes;

  const SubCategory({
    this.id,
    required this.name,
    this.icon = 'folder',
    this.documentTypes = const [],
  });

  /// Backward-compatible: semua dokumen dari semua document types
  List<DocumentItem> get documents {
    final allDocs = <DocumentItem>[];
    for (final dt in documentTypes) {
      allDocs.addAll(dt.documents);
    }
    return allDocs;
  }

  factory SubCategory.fromJson(Map<String, dynamic> json,
      {List<DocumentType> documentTypes = const []}) {
    return SubCategory(
      id: json['id'],
      name: json['name'] ?? '',
      icon: json['icon'] ?? 'folder',
      documentTypes: documentTypes,
    );
  }
}

class MainCategory {
  final String? id;
  final String name;
  final String description;
  final String iconName;
  final String color; // hex color
  final List<SubCategory> subCategories;

  const MainCategory({
    this.id,
    required this.name,
    required this.description,
    required this.iconName,
    required this.color,
    this.subCategories = const [],
  });

  factory MainCategory.fromJson(Map<String, dynamic> json,
      {List<SubCategory> subCategories = const []}) {
    return MainCategory(
      id: json['id'],
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      iconName: json['icon_name'] ?? 'folder',
      color: json['color'] ?? '2F5FD0',
      subCategories: subCategories,
    );
  }

  int get totalDocuments {
    int count = 0;
    for (final sub in subCategories) {
      count += sub.documents.length;
    }
    return count;
  }
}

class ActivityLog {
  final String id;
  final String? userId;
  final String action; // Upload, Approve, Reject, Edit, Delete
  final String details;
  final String timestamp;

  const ActivityLog({
    required this.id,
    this.userId,
    required this.action,
    required this.details,
    required this.timestamp,
  });

  factory ActivityLog.fromJson(Map<String, dynamic> json) {
    return ActivityLog(
      id: json['id'] ?? '',
      userId: json['user_id'],
      action: json['action'] ?? '',
      details: json['details'] ?? '',
      timestamp: json['created_at'] != null 
          ? DateTime.parse(json['created_at']).toLocal().toString().substring(0, 16)
          : '-',
    );
  }
}

class AppProfile {
  final String id;
  final String email;
  final String fullName;
  final String role; // admin
  final String? department; // HR, Finance, IT, Legal

  const AppProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.department,
  });

  factory AppProfile.fromJson(Map<String, dynamic> json) {
    return AppProfile(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      fullName: json['full_name'] ?? json['email']?.split('@')[0] ?? 'User',
      role: json['role'] ?? 'admin',
      department: json['department'],
    );
  }

  bool get isSuperAdmin => role == 'admin';
  bool get isAdmin => role == 'admin';
  bool get isStaff => false; // No longer using staff role
  
  /// Access is now simplified
  bool get canApprove => true;
  
  /// Access is now simplified
  bool get canManageUsers => true;
}


class DocumentVersion {
  final String id;
  final String documentId;
  final String? fileUrl;
  final int versionNumber;
  final String? uploadedBy;
  final String createdAt;

  const DocumentVersion({
    required this.id,
    required this.documentId,
    this.fileUrl,
    required this.versionNumber,
    this.uploadedBy,
    required this.createdAt,
  });

  factory DocumentVersion.fromJson(Map<String, dynamic> json) {
    return DocumentVersion(
      id: json['id'] ?? '',
      documentId: json['document_id'] ?? '',
      fileUrl: json['file_url'],
      versionNumber: json['version_number'] ?? 1,
      uploadedBy: json['uploaded_by'],
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']).toLocal().toString().substring(0, 16)
          : '-',
    );
  }
}
