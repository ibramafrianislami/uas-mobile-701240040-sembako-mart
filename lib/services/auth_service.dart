import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import 'password_service.dart';

class AuthService {
  final AuthRepository _authRepository = AuthRepository();
  final PasswordService _passwordService = PasswordService();

  /// Proses pendaftaran akun baru.
  Future<UserModel> register({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async {
    final name = fullName.trim();
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedPhone = phone?.trim();

    if (name.isEmpty) {
      throw Exception('Nama lengkap wajib diisi.');
    }

    if (normalizedEmail.isEmpty ||
        !normalizedEmail.contains('@') ||
        !normalizedEmail.contains('.')) {
      throw Exception('Format email tidak valid.');
    }

    if (password.length < 8) {
      throw Exception('Password minimal 8 karakter.');
    }

    // Memeriksa apakah email sudah terdaftar.
    final existingUser = await _authRepository.getUserByEmail(normalizedEmail);

    if (existingUser != null) {
      throw Exception('Email sudah terdaftar.');
    }

    // Membuat salt dan hash password.
    final salt = _passwordService.generateSalt();

    final passwordHash = await _passwordService.hashPassword(password, salt);

    // Membuat model pengguna baru.
    final user = UserModel(
      fullName: name,
      email: normalizedEmail,
      passwordHash: passwordHash,
      passwordSalt: salt,
      phone: normalizedPhone,
      role: 'customer',
      createdAt: DateTime.now(),
    );

    // Menyimpan pengguna ke SQLite.
    await _authRepository.registerUser(user);

    return user;
  }

  /// Proses login pengguna.
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    if (normalizedEmail.isEmpty || password.isEmpty) {
      throw Exception('Email dan password wajib diisi.');
    }

    // Mencari pengguna berdasarkan email.
    final user = await _authRepository.getUserByEmail(normalizedEmail);

    if (user == null) {
      throw Exception('Email atau password salah.');
    }

    // Memverifikasi password.
    final isPasswordValid = await _passwordService.verifyPassword(
      password: password,
      storedHash: user.passwordHash,
      storedSalt: user.passwordSalt,
    );

    if (!isPasswordValid) {
      throw Exception('Email atau password salah.');
    }

    return user;
  }

  /// Mengambil data pengguna berdasarkan ID.
  Future<UserModel?> getUserById(int id) async {
    return await _authRepository.getUserById(id);
  }
}
