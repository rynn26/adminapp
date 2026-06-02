class AppProfile {
  final String id;
  final String email;
  final String fullName;
  final String role;
  final String? department;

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
}
