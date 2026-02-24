import '../constants/app_constants.dart';
import '../errors/app_exceptions.dart';

/// Centralized input validation for all forms and service operations.
///
/// Provides both individual field validators and composite validators
/// for common operations (login, registration, document upload, etc.).
class InputValidator {
  InputValidator._();

  // ── Individual Field Validators ──────────────────────────────────────

  /// Validate that a required field is not null or empty.
  static void requireNotEmpty(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      throw ValidationException.requiredField(fieldName);
    }
  }

  /// Validate email format.
  static void validateEmail(String? email) {
    requireNotEmpty(email, 'Email');
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9.!#$%&*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,253}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,253}[a-zA-Z0-9])?)*$',
    );
    if (!emailRegex.hasMatch(email!.trim())) {
      throw ValidationException.invalidFormat(
        'Email',
        'Gunakan format email yang valid (contoh: user@example.com).',
      );
    }
    if (email.length > AppConstants.maxEmailLength) {
      throw ValidationException(
        'Email terlalu panjang (maksimum ${AppConstants.maxEmailLength} karakter).',
        fieldErrors: {'email': 'Email terlalu panjang.'},
      );
    }
  }

  /// Validate password strength.
  static void validatePassword(String? password) {
    requireNotEmpty(password, 'Password');
    if (password!.length < AppConstants.minPasswordLength) {
      throw ValidationException(
        'Password minimal ${AppConstants.minPasswordLength} karakter.',
        fieldErrors: {'password': 'Password terlalu pendek.'},
      );
    }
    if (password.length > AppConstants.maxPasswordLength) {
      throw ValidationException(
        'Password maksimal ${AppConstants.maxPasswordLength} karakter.',
        fieldErrors: {'password': 'Password terlalu panjang.'},
      );
    }
    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      throw ValidationException(
        'Password harus mengandung minimal 1 huruf besar.',
        fieldErrors: {'password': 'Harus ada huruf besar.'},
      );
    }
    if (!RegExp(r'[a-z]').hasMatch(password)) {
      throw ValidationException(
        'Password harus mengandung minimal 1 huruf kecil.',
        fieldErrors: {'password': 'Harus ada huruf kecil.'},
      );
    }
    if (!RegExp(r'[0-9]').hasMatch(password)) {
      throw ValidationException(
        'Password harus mengandung minimal 1 angka.',
        fieldErrors: {'password': 'Harus ada angka.'},
      );
    }
  }

  /// Validate a name field (person name, document name, etc.).
  static void validateName(String? name, {String fieldName = 'Nama', int? maxLength}) {
    requireNotEmpty(name, fieldName);
    final max = maxLength ?? AppConstants.maxNameLength;
    if (name!.trim().length > max) {
      throw ValidationException(
        '$fieldName terlalu panjang (maksimum $max karakter).',
        fieldErrors: {fieldName.toLowerCase(): '$fieldName terlalu panjang.'},
      );
    }
  }

  /// Validate a string does not exceed a maximum length.
  static void validateMaxLength(String? value, String fieldName, int maxLength) {
    if (value != null && value.length > maxLength) {
      throw ValidationException(
        '$fieldName terlalu panjang (maksimum $maxLength karakter).',
        fieldErrors: {fieldName.toLowerCase(): '$fieldName terlalu panjang.'},
      );
    }
  }

  /// Validate that passwords match (for registration).
  static void validatePasswordMatch(String? password, String? confirmPassword) {
    if (password != confirmPassword) {
      throw const ValidationException(
        'Password dan konfirmasi password tidak sama.',
        fieldErrors: {'confirmPassword': 'Password tidak cocok.'},
      );
    }
  }

  /// Validate a role value.
  static void validateRole(String? role) {
    requireNotEmpty(role, 'Role');
    if (!AppConstants.allRoles.contains(role)) {
      throw ValidationException(
        'Role tidak valid: $role',
        fieldErrors: {'role': 'Pilih role yang valid.'},
      );
    }
  }

  /// Validate a document status value.
  static void validateDocumentStatus(String? status) {
    requireNotEmpty(status, 'Status');
    if (!AppConstants.allStatuses.contains(status)) {
      throw ValidationException(
        'Status dokumen tidak valid: $status',
        fieldErrors: {'status': 'Pilih status yang valid.'},
      );
    }
  }

  // ── File Validators ──────────────────────────────────────────────────

  /// Validate file extension.
  static void validateFileExtension(String filename) {
    final extension = filename.split('.').last.toLowerCase();
    if (!AppConstants.allowedFileExtensions.contains(extension)) {
      throw StorageException.unsupportedType(extension);
    }
  }

  /// Validate file size.
  static void validateFileSize(int sizeInBytes) {
    if (sizeInBytes > AppConstants.maxUploadSizeBytes) {
      throw StorageException.fileTooLarge(AppConstants.maxUploadSizeBytes);
    }
    if (sizeInBytes == 0) {
      throw const StorageException(
        'File kosong. Silakan pilih file yang valid.',
        code: 'EMPTY_FILE',
      );
    }
  }

  // ── Composite Validators (for forms) ────────────────────────────────

  /// Validate all login form inputs.
  static void validateLoginForm({
    required String? email,
    required String? password,
  }) {
    validateEmail(email);
    requireNotEmpty(password, 'Password');
  }

  /// Validate all registration form inputs.
  static void validateRegistrationForm({
    required String? fullName,
    required String? email,
    required String? password,
    required String? confirmPassword,
    required String? role,
  }) {
    validateName(fullName, fieldName: 'Nama Lengkap');
    validateEmail(email);
    validatePassword(password);
    validatePasswordMatch(password, confirmPassword);
    validateRole(role);
  }

  /// Validate document upload inputs.
  static void validateDocumentUpload({
    required String? documentName,
    required String? category,
    required String? subCategory,
    String? filename,
    int? fileSizeBytes,
  }) {
    validateName(documentName,
        fieldName: 'Nama Dokumen',
        maxLength: AppConstants.maxDocumentNameLength);
    requireNotEmpty(category, 'Kategori');
    requireNotEmpty(subCategory, 'Sub Kategori');
    if (filename != null) {
      validateFileExtension(filename);
    }
    if (fileSizeBytes != null) {
      validateFileSize(fileSizeBytes);
    }
  }
}
