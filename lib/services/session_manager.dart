
import 'package:shared_preferences/shared_preferences.dart';

import '../repositories/auth_repository.dart';

class SessionManager {
  static const String _userIdKey = 'logged_in_user_id';

  final AuthRepository _authRepository = AuthRepository();

  /// Menyimpan sesi pengguna setelah login berhasil.
  Future<void> saveSession(int userId) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setInt(_userIdKey, userId);
  }

  /// Mengambil ID pengguna yang sedang login.
  Future<int?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getInt(_userIdKey);
  }

  /// Memeriksa sesi dan memastikan pengguna masih ada di database.
  Future<bool> isLoggedIn() async {
    final userId = await getUserId();

    if (userId == null || userId <= 0) {
      return false;
    }

    try {
      final user = await _authRepository.getUserById(userId);

      if (user == null) {
        await clearSession();
        return false;
      }

      return true;
    } catch (e) {
      return false;
    }
  }

  /// Menghapus sesi saat pengguna logout.
  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_userIdKey);
  }
}
