import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

class PasswordService {
  final Pbkdf2 _algorithm = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 100000,
    bits: 256,
  );

  String generateSalt() {
    final random = Random.secure();

    final saltBytes = List<int>.generate(16, (_) => random.nextInt(256));

    return base64Encode(saltBytes);
  }

  Future<String> hashPassword(String password, String salt) async {
    final saltBytes = base64Decode(salt);

    final secretKey = await _algorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: saltBytes,
    );

    final hashBytes = await secretKey.extractBytes();

    return base64Encode(hashBytes);
  }

  Future<bool> verifyPassword({
    required String password,
    required String storedHash,
    required String storedSalt,
  }) async {
    try {
      final calculatedHash = await hashPassword(password, storedSalt);

      final calculatedBytes = base64Decode(calculatedHash);
      final storedBytes = base64Decode(storedHash);

      if (calculatedBytes.length != storedBytes.length) {
        return false;
      }

      var difference = 0;

      for (var i = 0; i < calculatedBytes.length; i++) {
        difference |= calculatedBytes[i] ^ storedBytes[i];
      }

      return difference == 0;
    } catch (_) {
      return false;
    }
  }
}
