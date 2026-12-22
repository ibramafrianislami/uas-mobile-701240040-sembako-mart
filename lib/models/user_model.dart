class UserModel {
  final int? id;
  final String fullName;
  final String email;
  final String passwordHash;
  final String passwordSalt;
  final String? phone;
  final String role;
  final DateTime? createdAt;

  const UserModel({
    this.id,
    required this.fullName,
    required this.email,
    required this.passwordHash,
    required this.passwordSalt,
    this.phone,
    this.role = 'customer',
    this.createdAt,
  });

  factory UserModel.fromMap(Map<String, Object?> map) {
    return UserModel(
      id: map['id'] as int?,
      fullName: map['full_name'] as String,
      email: map['email'] as String,
      passwordHash: map['password_hash'] as String,
      passwordSalt: map['password_salt'] as String,
      phone: map['phone'] as String?,
      role: map['role'] as String,
      createdAt: map['created_at'] == null
          ? null
          : DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'full_name': fullName,
      'email': email.trim().toLowerCase(),
      'password_hash': passwordHash,
      'password_salt': passwordSalt,
      'phone': phone,
      'role': role,
      'created_at':
          createdAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
    };
  }
}
