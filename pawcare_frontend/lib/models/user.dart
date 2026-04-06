class AppUser {
  final int userId;
  final String name;
  final String email;
  final String role;

  AppUser({
    required this.userId,
    required this.name,
    required this.email,
    required this.role,
  });

  /// Create from login/API response map
  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      userId: json['user_id'] as int,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'user',
    );
  }

  /// Convert back to map (for passing to screens during migration)
  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'name': name,
      'email': email,
      'role': role,
    };
  }

  bool get isOwner => role == 'owner';
  bool get isStaff => role == 'staff';
  bool get isShopkeeper => role == 'shopkeeper';
  bool get isRegularUser => role == 'user';

  /// Staff and owner both have elevated access
  bool get hasElevatedAccess => isOwner || isStaff;
}
