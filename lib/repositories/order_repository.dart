import '../core/database/database_helper.dart';
import '../models/order_item_model.dart';
import '../models/order_model.dart';

class OrderRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // CREATE ORDER / CHECKOUT

  Future<int> createOrder({
    required int userId,
    required String recipientName,
    required String recipientPhone,
    required String shippingAddress,
    required String paymentMethod,
    String? notes,
    int? addressId,
    int shippingCost = 0,
  }) async {
    try {
      return await _databaseHelper.checkout(
        userId: userId,
        recipientName: recipientName,
        recipientPhone: recipientPhone,
        shippingAddress: shippingAddress,
        paymentMethod: paymentMethod,
        notes: notes,
        addressId: addressId,
        shippingCost: shippingCost,
      );
    } catch (e) {
      throw Exception(
        'Gagal membuat pesanan: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  // GET ORDERS FOR CUSTOMER

  Future<List<OrderModel>> getOrders(int userId) async {
    try {
      final result = await _databaseHelper.getOrders(userId);

      return result.map((item) => OrderModel.fromMap(item)).toList();
    } catch (e) {
      throw Exception('Gagal mengambil daftar pesanan: $e');
    }
  }

  // GET ALL ORDERS FOR ADMIN

  Future<List<OrderModel>> getAllOrdersForAdmin({
    String? status,
  }) async {
    try {
      final db = await _databaseHelper.database;

      final result = await db.query(
        'orders',
        where: status == null ? null : 'status = ?',
        whereArgs: status == null ? null : [status],
        orderBy: 'created_at DESC',
      );

      return result.map((item) => OrderModel.fromMap(item)).toList();
    } catch (e) {
      throw Exception('Gagal mengambil seluruh pesanan: $e');
    }
  }

  // GET ORDER BY ID FOR CUSTOMER

  Future<OrderModel?> getOrderById({
    required int orderId,
    required int userId,
  }) async {
    try {
      final result = await _databaseHelper.getOrderById(
        orderId,
        userId,
      );

      if (result == null) {
        return null;
      }

      return OrderModel.fromMap(result);
    } catch (e) {
      throw Exception('Gagal mengambil detail pesanan: $e');
    }
  }

  // GET ORDER BY ID FOR ADMIN

  Future<OrderModel?> getAdminOrderById(int orderId) async {
    try {
      final db = await _databaseHelper.database;

      final result = await db.query(
        'orders',
        where: 'id = ?',
        whereArgs: [orderId],
        limit: 1,
      );

      if (result.isEmpty) {
        return null;
      }

      return OrderModel.fromMap(result.first);
    } catch (e) {
      throw Exception('Gagal mengambil detail pesanan admin: $e');
    }
  }

  // GET ORDER ITEMS

  Future<List<OrderItemModel>> getOrderItems(int orderId) async {
    try {
      final result = await _databaseHelper.getOrderItems(orderId);

      return result.map((item) => OrderItemModel.fromMap(item)).toList();
    } catch (e) {
      throw Exception('Gagal mengambil rincian pesanan: $e');
    }
  }

  // UPDATE ORDER STATUS FOR ADMIN

  Future<bool> updateOrderStatus({
    required int orderId,
    required String newStatus,
  }) async {
    const allowedStatuses = [
      'pending',
      'processing',
      'shipped',
      'completed',
      'cancelled',
    ];

    if (!allowedStatuses.contains(newStatus)) {
      throw Exception('Status pesanan tidak valid.');
    }

    try {
      final db = await _databaseHelper.database;

      return await db.transaction<bool>((txn) async {
        final orders = await txn.query(
          'orders',
          columns: ['id', 'status'],
          where: 'id = ?',
          whereArgs: [orderId],
          limit: 1,
        );

        if (orders.isEmpty) {
          throw Exception('Pesanan tidak ditemukan.');
        }

        final currentStatus = orders.first['status'] as String;

        if (currentStatus == newStatus) {
          return true;
        }

        final allowedTransitions = <String, List<String>>{
          'pending': ['processing', 'cancelled'],
          'processing': ['shipped'],
          'shipped': ['completed'],
          'completed': [],
          'cancelled': [],
        };

        if (!(allowedTransitions[currentStatus] ?? []).contains(newStatus)) {
          throw Exception(
            'Status tidak dapat diubah dari $currentStatus menjadi $newStatus.',
          );
        }

        // Kembalikan stok jika pesanan dibatalkan.
        if (newStatus == 'cancelled') {
          final orderItems = await txn.query(
            'order_items',
            columns: ['product_id', 'quantity'],
            where: 'order_id = ?',
            whereArgs: [orderId],
          );

          final timestamp = DateTime.now().toIso8601String();

          for (final item in orderItems) {
            final productId = item['product_id'] as int?;
            final quantity = item['quantity'] as int;

            if (productId == null) continue;

            await txn.rawUpdate(
              '''
              UPDATE products
              SET stock = stock + ?,
                  updated_at = ?
              WHERE id = ?
              ''',
              [quantity, timestamp, productId],
            );
          }
        }

        final updatedRows = await txn.update(
          'orders',
          {
            'status': newStatus,
            'updated_at': DateTime.now().toIso8601String(),
          },
          where: 'id = ? AND status = ?',
          whereArgs: [orderId, currentStatus],
        );

        if (updatedRows != 1) {
          throw Exception('Gagal memperbarui status pesanan.');
        }

        return true;
      });
    } catch (e) {
      throw Exception(
        'Gagal mengubah status pesanan: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  // UPDATE PAYMENT STATUS FOR ADMIN

  Future<bool> updatePaymentStatus({
    required int orderId,
    required String newPaymentStatus,
  }) async {
    const allowedStatuses = ['pending', 'paid'];

    if (!allowedStatuses.contains(newPaymentStatus)) {
      throw Exception('Status pembayaran tidak valid.');
    }

    try {
      final db = await _databaseHelper.database;

      return await db.transaction<bool>((txn) async {
        final result = await txn.query(
          'orders',
          columns: [
            'id',
            'status',
            'payment_status',
            'payment_method',
          ],
          where: 'id = ?',
          whereArgs: [orderId],
          limit: 1,
        );

        if (result.isEmpty) {
          throw Exception('Pesanan tidak ditemukan.');
        }

        final order = result.first;
        final orderStatus = (order['status'] as String).toLowerCase();
        final paymentMethod =
            (order['payment_method'] as String).toLowerCase();
        final currentPaymentStatus =
            (order['payment_status'] as String).toLowerCase();

        if (orderStatus == 'cancelled') {
          throw Exception(
            'Pesanan yang dibatalkan tidak dapat ditandai lunas.',
          );
        }

        if (newPaymentStatus == 'paid') {
          if (currentPaymentStatus == 'paid') {
            return true;
          }

          // COD dan tunai hanya boleh lunas setelah barang diterima.
          if (paymentMethod == 'cod' || paymentMethod == 'cash') {
            if (orderStatus != 'completed') {
              throw Exception(
                'Pembayaran COD atau tunai hanya dapat ditandai lunas setelah pesanan selesai.',
              );
            }
          }

          // Transfer harus diverifikasi admin sebelum ditandai lunas.
        }

        final updatedRows = await txn.update(
          'orders',
          {
            'payment_status': newPaymentStatus,
            'updated_at': DateTime.now().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [orderId],
        );

        if (updatedRows != 1) {
          throw Exception('Gagal memperbarui status pembayaran.');
        }

        return true;
      });
    } catch (e) {
      throw Exception(
        'Gagal memperbarui pembayaran: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  // CANCEL ORDER FOR CUSTOMER AND RESTORE STOCK

  Future<bool> cancelOrder({
    required int orderId,
    required int userId,
  }) async {
    try {
      final db = await _databaseHelper.database;

      return await db.transaction<bool>((txn) async {
        final orders = await txn.query(
          'orders',
          columns: ['id', 'status'],
          where: 'id = ? AND user_id = ?',
          whereArgs: [orderId, userId],
          limit: 1,
        );

        if (orders.isEmpty) {
          throw Exception('Pesanan tidak ditemukan');
        }

        final status = orders.first['status'] as String;

        if (status != 'pending') {
          throw Exception(
            'Pesanan hanya bisa dibatalkan ketika masih menunggu',
          );
        }

        final orderItems = await txn.query(
          'order_items',
          columns: ['product_id', 'quantity'],
          where: 'order_id = ?',
          whereArgs: [orderId],
        );

        final updatedRows = await txn.update(
          'orders',
          {
            'status': 'cancelled',
            'updated_at': DateTime.now().toIso8601String(),
          },
          where: 'id = ? AND user_id = ? AND status = ?',
          whereArgs: [orderId, userId, 'pending'],
        );

        if (updatedRows != 1) {
          throw Exception(
            'Pesanan gagal dibatalkan. Silakan coba kembali.',
          );
        }

        final timestamp = DateTime.now().toIso8601String();

        for (final item in orderItems) {
          final productId = item['product_id'] as int?;
          final quantity = item['quantity'] as int;

          if (productId == null) continue;

          await txn.rawUpdate(
            '''
            UPDATE products
            SET stock = stock + ?,
                updated_at = ?
            WHERE id = ?
            ''',
            [quantity, timestamp, productId],
          );
        }

        return true;
      });
    } catch (e) {
      throw Exception(
        'Gagal membatalkan pesanan: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }
}