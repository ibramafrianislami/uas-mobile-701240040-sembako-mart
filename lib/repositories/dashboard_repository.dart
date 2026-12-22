
import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';

class DashboardRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  /// Mengambil seluruh statistik untuk Dashboard Admin.
  Future<Map<String, int>> getDashboardStatistics() async {
    final Database db = await _databaseHelper.database;

    final productCount = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM products',
          ),
        ) ??
        0;

    final categoryCount = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM categories',
          ),
        ) ??
        0;

    final orderCount = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM orders',
          ),
        ) ??
        0;

    final userCount = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM users WHERE role = ?',
            ['customer'],
          ),
        ) ??
        0;

    final adminCount = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM users WHERE role = ?',
            ['admin'],
          ),
        ) ??
        0;

    final orderStatusRows = await db.rawQuery(
      '''
      SELECT status, COUNT(*) AS total
      FROM orders
      GROUP BY status
      ''',
    );

    final Map<String, int> orderStatuses = {
      'pending': 0,
      'processing': 0,
      'shipped': 0,
      'completed': 0,
      'cancelled': 0,
    };

    for (final row in orderStatusRows) {
      final status = row['status'] as String?;
      final total = row['total'] as int?;

      if (status != null && orderStatuses.containsKey(status)) {
        orderStatuses[status] = total ?? 0;
      }
    }

    return {
      'productCount': productCount,
      'categoryCount': categoryCount,
      'orderCount': orderCount,
      'userCount': userCount,
      'adminCount': adminCount,
      'pendingOrders': orderStatuses['pending']!,
      'processingOrders': orderStatuses['processing']!,
      'shippedOrders': orderStatuses['shipped']!,
      'completedOrders': orderStatuses['completed']!,
      'cancelledOrders': orderStatuses['cancelled']!,
    };
  }
}
