import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/user_model.dart';
import '../services/password_service.dart';

class AuthRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;
  final PasswordService _passwordService = PasswordService();

  /// Mencari pengguna berdasarkan email.
  Future<UserModel?> getUserByEmail(String email) async {
    final Database db = await _databaseHelper.database;

    final List<Map<String, dynamic>> result = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return UserModel.fromMap(result.first);
  }

  /// Mendaftarkan pengguna baru.
  Future<int> registerUser(UserModel user) async {
    final Database db = await _databaseHelper.database;

    return await db.insert(
      'users',
      {
        'full_name': user.fullName,
        'email': user.email.trim().toLowerCase(),
        'password_hash': user.passwordHash,
        'password_salt': user.passwordSalt,
        'phone': user.phone,
        'role': user.role,
        'created_at': user.createdAt?.toIso8601String() ??
            DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  /// Mengambil pengguna berdasarkan ID.
  Future<UserModel?> getUserById(int id) async {
    final Database db = await _databaseHelper.database;

    final List<Map<String, dynamic>> result = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return UserModel.fromMap(result.first);
  }

  /// Memperbarui informasi profil pengguna.
  Future<int> updateUser({
    required int userId,
    required String fullName,
    required String email,
    String? phone,
  }) async {
    final Database db = await _databaseHelper.database;

    return await db.update(
      'users',
      {
        'full_name': fullName.trim(),
        'email': email.trim().toLowerCase(),
        'phone': phone?.trim(),
      },
      where: 'id = ?',
      whereArgs: [userId],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  /// Mengubah password pengguna.
  ///
  /// Password lama harus benar sebelum password baru disimpan.
  /// Salt baru dibuat setiap kali password diubah.
  Future<bool> changePassword({
    required int userId,
    required String oldPassword,
    required String newPassword,
  }) async {
    final Database db = await _databaseHelper.database;

    final List<Map<String, dynamic>> result = await db.query(
      'users',
      columns: [
        'password_hash',
        'password_salt',
      ],
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );

    if (result.isEmpty) {
      throw Exception('Data pengguna tidak ditemukan.');
    }

    final storedHash = result.first['password_hash'] as String;
    final storedSalt = result.first['password_salt'] as String;

    final isPasswordValid = await _passwordService.verifyPassword(
      password: oldPassword,
      storedHash: storedHash,
      storedSalt: storedSalt,
    );

    if (!isPasswordValid) {
      throw Exception('Password lama yang kamu masukkan salah.');
    }

    if (oldPassword == newPassword) {
      throw Exception('Password baru tidak boleh sama dengan password lama.');
    }

    final newSalt = _passwordService.generateSalt();

    final newHash = await _passwordService.hashPassword(
      newPassword,
      newSalt,
    );

    final updatedRows = await db.update(
      'users',
      {
        'password_hash': newHash,
        'password_salt': newSalt,
      },
      where: 'id = ?',
      whereArgs: [userId],
    );

    return updatedRows > 0;
  }

  /// Mengambil seluruh pengguna untuk halaman admin.
  Future<List<UserModel>> getAllUsersForAdmin({
    String? keyword,
    String? role,
  }) async {
    final Database db = await _databaseHelper.database;

    final List<String> conditions = [];
    final List<Object?> arguments = [];

    final String searchKeyword = keyword?.trim().toLowerCase() ?? '';

    if (searchKeyword.isNotEmpty) {
      conditions.add(
        '(LOWER(full_name) LIKE ? OR LOWER(email) LIKE ?)',
      );

      arguments.add('%$searchKeyword%');
      arguments.add('%$searchKeyword%');
    }

    final String selectedRole = role?.trim().toLowerCase() ?? '';

    if (selectedRole.isNotEmpty && selectedRole != 'all') {
      conditions.add('LOWER(role) = ?');
      arguments.add(selectedRole);
    }

    final List<Map<String, dynamic>> result = await db.query(
      'users',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: arguments.isEmpty ? null : arguments,
      orderBy: 'created_at DESC',
    );

    return result.map((map) => UserModel.fromMap(map)).toList();
  }
}