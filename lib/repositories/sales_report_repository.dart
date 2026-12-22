import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';

class SalesReportRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // ==========================================
  // DATE FILTER
  // ==========================================

  Map<String, Object?> _buildDateFilter({
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final conditions = <String>[];
    final arguments = <Object?>[];

    if (startDate != null) {
      final start = DateTime(
        startDate.year,
        startDate.month,
        startDate.day,
      );

      conditions.add('orders.created_at >= ?');
      arguments.add(start.toIso8601String());
    }

    if (endDate != null) {
      // Memasukkan seluruh transaksi pada tanggal akhir.
      final endExclusive = DateTime(
        endDate.year,
        endDate.month,
        endDate.day + 1,
      );

      conditions.add('orders.created_at < ?');
      arguments.add(endExclusive.toIso8601String());
    }

    return {
      'where': conditions.join(' AND '),
      'whereArgs': arguments,
    };
  }

  // ==========================================
  // VALIDATE DATE
  // ==========================================

  void _validateDateRange({
    DateTime? startDate,
    DateTime? endDate,
  }) {
    if (startDate != null &&
        endDate != null &&
        startDate.isAfter(endDate)) {
      throw Exception(
        'Tanggal awal tidak boleh melebihi tanggal akhir',
      );
    }
  }

  // ==========================================
  // GET SALES SUMMARY
  // ==========================================

  Future<Map<String, int>> getSalesSummary({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    _validateDateRange(
      startDate: startDate,
      endDate: endDate,
    );

    final Database db = await _databaseHelper.database;

    final filter = _buildDateFilter(
      startDate: startDate,
      endDate: endDate,
    );

    final where = filter['where'] as String;
    final whereArgs = filter['whereArgs'] as List<Object?>;

    final result = await db.rawQuery(
      '''
      SELECT
        COUNT(*) AS total_orders,

        COUNT(
          CASE
            WHEN orders.status = 'completed' THEN 1
          END
        ) AS completed_orders,

        COUNT(
          CASE
            WHEN orders.status = 'cancelled' THEN 1
          END
        ) AS cancelled_orders,

        COUNT(
          CASE
            WHEN orders.status = 'pending' THEN 1
          END
        ) AS pending_orders,

        COUNT(
          CASE
            WHEN orders.status = 'processing' THEN 1
          END
        ) AS processing_orders,

        COUNT(
          CASE
            WHEN orders.status = 'shipped' THEN 1
          END
        ) AS shipped_orders,

        COUNT(
          CASE
            WHEN orders.payment_status = 'paid'
            AND orders.status != 'cancelled'
            THEN 1
          END
        ) AS paid_orders,

        COUNT(
          CASE
            WHEN orders.payment_status != 'paid'
            AND orders.status != 'cancelled'
            THEN 1
          END
        ) AS unpaid_orders,

        COALESCE(
          SUM(
            CASE
              WHEN orders.status = 'completed'
              AND orders.payment_status = 'paid'
              THEN orders.total
              ELSE 0
            END
          ),
          0
        ) AS total_revenue

      FROM orders

      ${where.isNotEmpty ? 'WHERE $where' : ''}
      ''',
      whereArgs,
    );

    final row = result.first;

    return {
      'totalOrders': (row['total_orders'] as int?) ?? 0,
      'completedOrders': (row['completed_orders'] as int?) ?? 0,
      'cancelledOrders': (row['cancelled_orders'] as int?) ?? 0,
      'pendingOrders': (row['pending_orders'] as int?) ?? 0,
      'processingOrders': (row['processing_orders'] as int?) ?? 0,
      'shippedOrders': (row['shipped_orders'] as int?) ?? 0,
      'paidOrders': (row['paid_orders'] as int?) ?? 0,
      'unpaidOrders': (row['unpaid_orders'] as int?) ?? 0,
      'totalRevenue': (row['total_revenue'] as int?) ?? 0,
    };
  }

  // ==========================================
  // GET SALES ORDER LIST
  // ==========================================

  Future<List<Map<String, Object?>>> getSalesOrders({
    DateTime? startDate,
    DateTime? endDate,
    String? status,
  }) async {
    _validateDateRange(
      startDate: startDate,
      endDate: endDate,
    );

    const allowedStatuses = [
      'pending',
      'processing',
      'shipped',
      'completed',
      'cancelled',
    ];

    if (status != null && !allowedStatuses.contains(status)) {
      throw Exception('Status pesanan tidak valid');
    }

    final Database db = await _databaseHelper.database;

    final filter = _buildDateFilter(
      startDate: startDate,
      endDate: endDate,
    );

    final conditions = <String>[];
    final arguments = <Object?>[];

    final dateWhere = filter['where'] as String;
    final dateArguments = filter['whereArgs'] as List<Object?>;

    if (dateWhere.isNotEmpty) {
      conditions.add(dateWhere);
      arguments.addAll(dateArguments);
    }

    if (status != null) {
      conditions.add('orders.status = ?');
      arguments.add(status);
    }

    final whereClause = conditions.isEmpty
        ? ''
        : 'WHERE ${conditions.join(' AND ')}';

    return db.rawQuery(
      '''
      SELECT
        orders.id,
        orders.order_number,
        orders.user_id,
        users.full_name AS customer_name,
        orders.recipient_name,
        orders.recipient_phone,
        orders.subtotal,
        orders.shipping_cost,
        orders.total,
        orders.payment_method,
        orders.payment_status,
        orders.status,
        orders.created_at

      FROM orders

      INNER JOIN users
        ON orders.user_id = users.id

      $whereClause

      ORDER BY orders.created_at DESC
      ''',
      arguments,
    );
  }
}