import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/order_item_model.dart';
import '../models/order_model.dart';

class OrderInvoicePdfService {
  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  String _formatCurrency(int amount) {
    return _currencyFormat.format(amount);
  }

  String _formatDate(DateTime? date) {
    if (date == null) {
      return 'Tidak tersedia';
    }

    return DateFormat(
      'dd MMMM yyyy, HH:mm',
      'id_ID',
    ).format(date);
  }

  String _paymentMethodLabel(String method) {
    switch (method) {
      case 'cod':
        return 'Bayar di Tempat (COD)';
      case 'bank_transfer':
        return 'Transfer Bank';
      default:
        return method;
    }
  }

  String _paymentStatusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Belum Dibayar';
      case 'paid':
        return 'Sudah Dibayar';
      default:
        return status;
    }
  }

  String _orderStatusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Menunggu Konfirmasi';
      case 'processing':
        return 'Diproses';
      case 'shipped':
        return 'Dikirim';
      case 'completed':
        return 'Selesai';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  Future<Uint8List> generateInvoice({
    required OrderModel order,
    required List<OrderItemModel> items,
  }) async {
    final pdf = pw.Document();

    final green = PdfColor.fromHex('#2E7D32');
    final lightGreen = PdfColor.fromHex('#E8F5E9');
    final grey = PdfColor.fromHex('#666666');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        footer: (context) {
          return pw.Container(
            margin: const pw.EdgeInsets.only(top: 20),
            padding: const pw.EdgeInsets.only(top: 10),
            decoration: pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(
                  color: PdfColors.grey300,
                ),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'SEMBAKO MART - Invoice Pesanan',
                  style: pw.TextStyle(
                    fontSize: 9,
                    color: grey,
                  ),
                ),
                pw.Text(
                  'Halaman ${context.pageNumber} dari ${context.pagesCount}',
                  style: pw.TextStyle(
                    fontSize: 9,
                    color: grey,
                  ),
                ),
              ],
            ),
          );
        },
        build: (context) {
          return [
            // HEADER
            pw.Container(
              padding: const pw.EdgeInsets.all(18),
              decoration: pw.BoxDecoration(
                color: lightGreen,
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Container(
                    width: 48,
                    height: 48,
                    decoration: pw.BoxDecoration(
                      color: green,
                      borderRadius: pw.BorderRadius.circular(12),
                    ),
                    child: pw.Center(
                      child: pw.Text(
                        'SM',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 19,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 14),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'SEMBAKO MART',
                          style: pw.TextStyle(
                            fontSize: 22,
                            fontWeight: pw.FontWeight.bold,
                            color: green,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Belanja kebutuhan sembako lebih mudah.',
                          style: pw.TextStyle(
                            fontSize: 10,
                            color: grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.Text(
                    'INVOICE',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: green,
                    ),
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 24),

            // ORDER INFORMATION
            pw.Text(
              'INFORMASI PESANAN',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: green,
              ),
            ),

            pw.SizedBox(height: 10),

            _buildInfoTable([
              ['Nomor Pesanan', order.orderNumber],
              ['Tanggal Pesanan', _formatDate(order.createdAt)],
              ['Status Pesanan', _orderStatusLabel(order.status)],
              [
                'Metode Pembayaran',
                _paymentMethodLabel(order.paymentMethod),
              ],
              [
                'Status Pembayaran',
                _paymentStatusLabel(order.paymentStatus),
              ],
            ]),

            pw.SizedBox(height: 22),

            // CUSTOMER INFORMATION
            pw.Text(
              'INFORMASI PENERIMA',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: green,
              ),
            ),

            pw.SizedBox(height: 10),

            _buildInfoTable([
              ['Nama Penerima', order.recipientName],
              ['Nomor Telepon', order.recipientPhone],
              ['Alamat Pengiriman', order.shippingAddress],
              if (order.notes != null && order.notes!.trim().isNotEmpty)
                ['Catatan', order.notes!],
            ]),

            pw.SizedBox(height: 22),

            // PRODUCT TABLE
            pw.Text(
              'DAFTAR PRODUK',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: green,
              ),
            ),

            pw.SizedBox(height: 10),

            if (items.isEmpty)
              pw.Text(
                'Tidak ada produk dalam pesanan ini.',
                style: const pw.TextStyle(fontSize: 10),
              )
            else
              pw.TableHelper.fromTextArray(
                headers: [
                  'No.',
                  'Nama Produk',
                  'Jumlah',
                  'Harga Satuan',
                  'Subtotal',
                ],
                data: List.generate(items.length, (index) {
                  final item = items[index];

                  return [
                    '${index + 1}',
                    item.productName,
                    '${item.quantity}',
                    _formatCurrency(item.unitPrice),
                    _formatCurrency(item.subtotal),
                  ];
                }),
                headerDecoration: pw.BoxDecoration(
                  color: green,
                ),
                headerStyle: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
                cellStyle: const pw.TextStyle(
                  fontSize: 9,
                ),
                cellAlignment: pw.Alignment.centerLeft,
                headerAlignment: pw.Alignment.centerLeft,
                cellPadding: const pw.EdgeInsets.all(8),
                border: pw.TableBorder.all(
                  color: PdfColors.grey300,
                  width: 0.5,
                ),
                columnWidths: {
                  0: const pw.FixedColumnWidth(28),
                  1: const pw.FlexColumnWidth(3),
                  2: const pw.FixedColumnWidth(45),
                  3: const pw.FlexColumnWidth(1.5),
                  4: const pw.FlexColumnWidth(1.5),
                },
              ),

            pw.SizedBox(height: 22),

            // PAYMENT SUMMARY
            pw.Text(
              'RINCIAN PEMBAYARAN',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: green,
              ),
            ),

            pw.SizedBox(height: 10),

            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(
                  color: PdfColors.grey300,
                ),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                children: [
                  _buildPriceRow(
                    'Subtotal Produk',
                    _formatCurrency(order.subtotal),
                  ),
                  pw.SizedBox(height: 8),
                  _buildPriceRow(
                    'Ongkos Kirim',
                    _formatCurrency(order.shippingCost),
                  ),
                  pw.Divider(
                    color: PdfColors.grey400,
                  ),
                  _buildPriceRow(
                    'TOTAL PEMBAYARAN',
                    _formatCurrency(order.total),
                    isTotal: true,
                    totalColor: green,
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 30),

            pw.Center(
              child: pw.Column(
                children: [
                  pw.Text(
                    'Terima kasih telah berbelanja di SEMBAKO MART!',
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: green,
                    ),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Text(
                    'Simpan invoice ini sebagai bukti transaksi.',
                    style: pw.TextStyle(
                      fontSize: 9,
                      color: grey,
                    ),
                  ),
                ],
              ),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildInfoTable(List<List<String>> rows) {
    return pw.Table(
      columnWidths: {
        0: const pw.FixedColumnWidth(125),
        1: const pw.FlexColumnWidth(3),
      },
      children: rows.map((row) {
        return pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 5),
              child: pw.Text(
                row[0],
                style: const pw.TextStyle(fontSize: 9),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 5),
              child: pw.Text(
                row[1],
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  pw.Widget _buildPriceRow(
    String label,
    String value, {
    bool isTotal = false,
    PdfColor? totalColor,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: isTotal ? 11 : 10,
            fontWeight: isTotal
                ? pw.FontWeight.bold
                : pw.FontWeight.normal,
          ),
        ),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: isTotal ? 13 : 10,
            fontWeight: pw.FontWeight.bold,
            color: isTotal ? totalColor : PdfColors.black,
          ),
        ),
      ],
    );
  }
}