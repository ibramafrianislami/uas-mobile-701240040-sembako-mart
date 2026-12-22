
import '../core/database/database_helper.dart';
import '../models/address_model.dart';

class AddressRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  Future<List<AddressModel>> getAddresses(int userId) async {
    try {
      final db = await _databaseHelper.database;

      final result = await db.query(
        'addresses',
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'is_default DESC, created_at DESC',
      );

      return result.map((item) => AddressModel.fromMap(item)).toList();
    } catch (e) {
      throw Exception('Gagal mengambil daftar alamat: $e');
    }
  }

  Future<AddressModel?> getAddressById({
    required int addressId,
    required int userId,
  }) async {
    try {
      final db = await _databaseHelper.database;

      final result = await db.query(
        'addresses',
        where: 'id = ? AND user_id = ?',
        whereArgs: [addressId, userId],
        limit: 1,
      );

      if (result.isEmpty) return null;

      return AddressModel.fromMap(result.first);
    } catch (e) {
      throw Exception('Gagal mengambil detail alamat: $e');
    }
  }

  Future<int> addAddress(AddressModel address) async {
    try {
      final db = await _databaseHelper.database;

      return await db.transaction((txn) async {
        final existingAddresses = await txn.query(
          'addresses',
          columns: ['id'],
          where: 'user_id = ?',
          whereArgs: [address.userId],
          limit: 1,
        );

        final addressMap = Map<String, Object?>.from(
          address.toMap(),
        );

        final shouldBeDefault =
            address.isDefault || existingAddresses.isEmpty;

        if (shouldBeDefault) {
          await txn.update(
            'addresses',
            {'is_default': 0},
            where: 'user_id = ?',
            whereArgs: [address.userId],
          );
        }

        addressMap['is_default'] = shouldBeDefault ? 1 : 0;

        return await txn.insert('addresses', addressMap);
      });
    } catch (e) {
      throw Exception('Gagal menambahkan alamat: $e');
    }
  }

  Future<bool> updateAddress(AddressModel address) async {
    try {
      if (address.id == null) {
        throw Exception('ID alamat tidak boleh kosong.');
      }

      final db = await _databaseHelper.database;

      return await db.transaction((txn) async {
        final existing = await txn.query(
          'addresses',
          columns: ['id'],
          where: 'id = ? AND user_id = ?',
          whereArgs: [address.id, address.userId],
          limit: 1,
        );

        if (existing.isEmpty) return false;

        if (address.isDefault) {
          await txn.update(
            'addresses',
            {'is_default': 0},
            where: 'user_id = ?',
            whereArgs: [address.userId],
          );
        }

        final addressMap = Map<String, Object?>.from(
          address.toMap(),
        );

        addressMap.remove('created_at');
        addressMap.remove('user_id');
        addressMap['is_default'] = address.isDefault ? 1 : 0;

        final affectedRows = await txn.update(
          'addresses',
          addressMap,
          where: 'id = ? AND user_id = ?',
          whereArgs: [address.id, address.userId],
        );

        return affectedRows > 0;
      });
    } catch (e) {
      throw Exception('Gagal memperbarui alamat: $e');
    }
  }

  Future<bool> deleteAddress({
    required int addressId,
    required int userId,
  }) async {
    try {
      final db = await _databaseHelper.database;

      final affectedRows = await db.delete(
        'addresses',
        where: 'id = ? AND user_id = ?',
        whereArgs: [addressId, userId],
      );

      return affectedRows > 0;
    } catch (e) {
      throw Exception('Gagal menghapus alamat: $e');
    }
  }

  Future<bool> setDefaultAddress({
    required int addressId,
    required int userId,
  }) async {
    try {
      final db = await _databaseHelper.database;

      return await db.transaction((txn) async {
        final existing = await txn.query(
          'addresses',
          columns: ['id'],
          where: 'id = ? AND user_id = ?',
          whereArgs: [addressId, userId],
          limit: 1,
        );

        if (existing.isEmpty) return false;

        await txn.update(
          'addresses',
          {'is_default': 0},
          where: 'user_id = ?',
          whereArgs: [userId],
        );

        final affectedRows = await txn.update(
          'addresses',
          {'is_default': 1},
          where: 'id = ? AND user_id = ?',
          whereArgs: [addressId, userId],
        );

        return affectedRows > 0;
      });
    } catch (e) {
      throw Exception('Gagal mengatur alamat utama: $e');
    }
  }
}
