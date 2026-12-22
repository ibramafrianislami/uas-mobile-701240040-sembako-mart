import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class SalesReportPdfService {
  static final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final DateFormat _dateFormat = DateFormat(
    'dd MMMM yyyy',
    'id_ID',
  );

  static final DateFormat _dateTimeFormat = DateFormat(
    'dd MMM yyyy, HH:mm',
    'id_ID',
  );

  // ==========================================
  // GENERATE PDF
  // ==========================================

  Future<Uint8List> generateSalesReportPdf({
    required Map<String, int> summary,
    required List<Map<String, Object?>> orders,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        theme: pw.ThemeData.withFont(
          base: pw.Font.helvetica(),
          bold: pw.Font.helveticaBold(),
        ),
        header: (context) => _buildHeader(),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          _buildTitle(startDate, endDate),
          pw.SizedBox(height: 18),
          _buildSummary(summary),
          pw.SizedBox(height: 22),
          _buildOrderTable(orders),
        ],
      ),
    );

    return pdf.save();
  }

  // ==========================================
  // HEADER
  // ==========================================

  pw.Widget _buildHeader() {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(
            color: PdfColors.green700,
            width: 2,
          ),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'SEMBAKO MART',
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.green800,
            ),
          ),
          pw.Text(
            'LAPORAN PENJUALAN',
            style: pw.TextStyle(
              fontSize: 10,
              color: PdfColors.grey700,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TITLE
  // ==========================================

  pw.Widget _buildTitle(
    DateTime? startDate,
    DateTime? endDate,
  ) {
    String period;

    if (startDate != null && endDate != null) {
      period =
          '${_dateFormat.format(startDate)} - ${_dateFormat.format(endDate)}';
    } else if (startDate != null) {
      period = 'Mulai ${_dateFormat.format(startDate)}';
    } else if (endDate != null) {
      period = 'Sampai ${_dateFormat.format(endDate)}';
    } else {
      period = 'Seluruh Periode';
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Laporan Penjualan',
          style: pw.TextStyle(
            fontSize: 20,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 5),
        pw.Text(
          'Periode: $period',
          style: const pw.TextStyle(
            fontSize: 10,
            color: PdfColors.grey700,
          ),
        ),
        pw.SizedBox(height: 3),
        pw.Text(
          'Dicetak: ${_dateTimeFormat.format(DateTime.now())}',
          style: const pw.TextStyle(
            fontSize: 9,
            color: PdfColors.grey600,
          ),
        ),
      ],
    );
  }

  // ==========================================
  // SUMMARY
  // ==========================================

  pw.Widget _buildSummary(Map<String, int> summary) {
    final items = [
      _summaryItem(
        'Total Pendapatan',
        _currencyFormat.format(summary['totalRevenue'] ?? 0),
      ),
      _summaryItem(
        'Total Transaksi',
        '${summary['totalOrders'] ?? 0}',
      ),
      _summaryItem(
        'Pesanan Selesai',
        '${summary['completedOrders'] ?? 0}',
      ),
      _summaryItem(
        'Pesanan Dibatalkan',
        '${summary['cancelledOrders'] ?? 0}',
      ),
      _summaryItem(
        'Pembayaran Lunas',
        '${summary['paidOrders'] ?? 0}',
      ),
      _summaryItem(
        'Belum Dibayar',
        '${summary['unpaidOrders'] ?? 0}',
      ),
    ];

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'RINGKASAN PENJUALAN',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.green800,
          ),
        ),
        pw.SizedBox(height: 10),
        pw.TableHelper.fromTextArray(
          headers: const [
            'Total Pendapatan',
            'Total Transaksi',
            'Pesanan Selesai',
            'Dibatalkan',
            'Pembayaran Lunas',
            'Belum Dibayar',
          ],
          data: [
            items.map((item) => item).toList(),
          ],
          headerStyle: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
          headerDecoration: const pw.BoxDecoration(
            color: PdfColors.green700,
          ),
          cellStyle: const pw.TextStyle(
            fontSize: 9,
          ),
          cellAlignment: pw.Alignment.center,
          cellPadding: const pw.EdgeInsets.all(8),
          border: pw.TableBorder.all(
            color: PdfColors.grey300,
            width: 0.5,
          ),
        ),
      ],
    );
  }

  String _summaryItem(String label, String value) {
    return '$label\n$value';
  }

  // ==========================================
  // ORDER TABLE
  // ==========================================

  pw.Widget _buildOrderTable(
    List<Map<String, Object?>> orders,
  ) {
    final rows = orders.map((order) {
      final total = (order['total'] as num?)?.toInt() ?? 0;

      final createdAt = _formatDateTime(
        order['created_at'],
      );

      return [
        '#${order['id'] ?? '-'}',
        _safeString(order['order_number']),
        _safeString(order['customer_name']),
        _safeString(order['recipient_name']),
        _formatStatus(order['status']),
        _formatPaymentMethod(order['payment_method']),
        _formatPaymentStatus(order['payment_status']),
        _currencyFormat.format(total),
        createdAt,
      ];
    }).toList();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'DAFTAR TRANSAKSI',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.green800,
          ),
        ),
        pw.SizedBox(height: 10),
        if (orders.isEmpty)
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              border: pw.Border.all(
                color: PdfColors.grey300,
              ),
            ),
            child: pw.Center(
              child: pw.Text(
                'Tidak ada transaksi pada periode ini.',
                style: const pw.TextStyle(
                  fontSize: 10,
                ),
              ),
            ),
          )
        else
          pw.TableHelper.fromTextArray(
            headers: const [
              'ID',
              'Nomor Pesanan',
              'Pelanggan',
              'Penerima',
              'Status Pesanan',
              'Metode Bayar',
              'Status Bayar',
              'Total',
              'Tanggal',
            ],
            data: rows,
            headerStyle: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.green700,
            ),
            cellStyle: const pw.TextStyle(
              fontSize: 7,
            ),
            cellAlignment: pw.Alignment.centerLeft,
            cellPadding: const pw.EdgeInsets.all(5),
            border: pw.TableBorder.all(
              color: PdfColors.grey300,
              width: 0.5,
            ),
            oddRowDecoration: const pw.BoxDecoration(
              color: PdfColors.grey100,
            ),
          ),
      ],
    );
  }

  // ==========================================
  // FORMAT HELPERS
  // ==========================================

  String _safeString(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return '-';
    }

    return value.toString();
  }

  String _formatDateTime(Object? value) {
    if (value == null) return '-';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return '-';

    return _dateTimeFormat.format(date);
  }

  String _formatStatus(Object? value) {
    switch (value?.toString()) {
      case 'pending':
        return 'Menunggu';
      case 'processing':
        return 'Diproses';
      case 'shipped':
        return 'Dikirim';
      case 'completed':
        return 'Selesai';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return '-';
    }
  }

  String _formatPaymentMethod(Object? value) {
    switch (value?.toString()) {
      case 'cod':
      case 'cash':
        return 'COD';
      case 'transfer':
      case 'bank_transfer':
        return 'Transfer Bank';
      default:
        return _safeString(value);
    }
  }

  String _formatPaymentStatus(Object? value) {
    switch (value?.toString()) {
      case 'paid':
        return 'Lunas';
      case 'pending':
        return 'Belum Dibayar';
      default:
        return _safeString(value);
    }
  }

  // ==========================================
  // FOOTER
  // ==========================================

  pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      margin: const pw.EdgeInsets.only(top: 12),
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(
            color: PdfColors.grey400,
            width: 0.5,
          ),
        ),
      ),
      child: pw.Text(
        'Halaman ${context.pageNumber} dari ${context.pagesCount} | SEMBAKO MART',
        style: const pw.TextStyle(
          fontSize: 8,
          color: PdfColors.grey600,
        ),
      ),
    );
  }
}