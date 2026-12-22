import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../core/constants/app_colors.dart';
import '../../repositories/sales_report_repository.dart';
import '../../services/sales_report_pdf_service.dart';

class AdminSalesReportScreen extends StatefulWidget {
  const AdminSalesReportScreen({super.key});

  @override
  State<AdminSalesReportScreen> createState() =>
      _AdminSalesReportScreenState();
}

class _AdminSalesReportScreenState
    extends State<AdminSalesReportScreen> {
  final SalesReportRepository _repository =
      SalesReportRepository();

  final SalesReportPdfService _pdfService =
      SalesReportPdfService();

  DateTime? _startDate;
  DateTime? _endDate;
  String? _selectedStatus;

  Map<String, int> _summary = {};
  List<Map<String, Object?>> _orders = [];

  bool _isLoading = true;
  bool _isExporting = false;
  String? _errorMessage;

  static const Map<String, String> _statusLabels = {
    'pending': 'Menunggu Konfirmasi',
    'processing': 'Diproses',
    'shipped': 'Dikirim',
    'completed': 'Selesai',
    'cancelled': 'Dibatalkan',
  };

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  // ==========================================
  // LOAD REPORT
  // ==========================================

  Future<void> _loadReport() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final summary = await _repository.getSalesSummary(
        startDate: _startDate,
        endDate: _endDate,
      );

      final orders = await _repository.getSalesOrders(
        startDate: _startDate,
        endDate: _endDate,
        status: _selectedStatus,
      );

      if (!mounted) return;

      setState(() {
        _summary = summary;
        _orders = orders;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage =
            e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  // ==========================================
  // EXPORT PDF
  // ==========================================

  Future<void> _exportPdf() async {
    if (_isExporting || _isLoading) return;

    setState(() {
      _isExporting = true;
    });

    try {
      // Ambil ulang data agar PDF menggunakan data terbaru.
      final summary = await _repository.getSalesSummary(
        startDate: _startDate,
        endDate: _endDate,
      );

      final orders = await _repository.getSalesOrders(
        startDate: _startDate,
        endDate: _endDate,
        status: _selectedStatus,
      );

      final pdfBytes = await _pdfService.generateSalesReportPdf(
        summary: summary,
        orders: orders,
        startDate: _startDate,
        endDate: _endDate,
      );

      if (!mounted) return;

      await Printing.layoutPdf(
        onLayout: (_) async => pdfBytes,
        name: 'Laporan_Penjualan_SEMBAKO_MART.pdf',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Gagal membuat PDF: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
        });
      }
    }
  }

  // ==========================================
  // DATE PICKER
  // ==========================================

  Future<void> _selectStartDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _startDate ?? _endDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      helpText: 'Pilih Tanggal Awal',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );

    if (selected == null || !mounted) return;

    if (_endDate != null && selected.isAfter(_endDate!)) {
      _showMessage(
        'Tanggal awal tidak boleh melebihi tanggal akhir',
      );
      return;
    }

    setState(() {
      _startDate = selected;
    });

    await _loadReport();
  }

  Future<void> _selectEndDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _endDate ?? _startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      helpText: 'Pilih Tanggal Akhir',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );

    if (selected == null || !mounted) return;

    if (_startDate != null && selected.isBefore(_startDate!)) {
      _showMessage(
        'Tanggal akhir tidak boleh lebih awal dari tanggal awal',
      );
      return;
    }

    setState(() {
      _endDate = selected;
    });

    await _loadReport();
  }

  void _resetFilter() {
    setState(() {
      _startDate = null;
      _endDate = null;
      _selectedStatus = null;
    });

    _loadReport();
  }

  // ==========================================
  // FORMAT
  // ==========================================

  String _formatCurrency(int amount) {
    final digits = amount.toString();
    final buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);

      final remaining = digits.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
    }

    return 'Rp $buffer';
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String _formatDateTime(Object? value) {
    if (value == null) return '-';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return '-';

    final localDate = date.toLocal();

    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final hour = localDate.hour.toString().padLeft(2, '0');
    final minute = localDate.minute.toString().padLeft(2, '0');

    return '$day/$month/${localDate.year} $hour:$minute';
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'processing':
        return Colors.blue;
      case 'shipped':
        return Colors.purple;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _paymentMethodLabel(String? method) {
    switch ((method ?? '').toLowerCase()) {
      case 'cod':
        return 'Bayar di Tempat (COD)';
      case 'cash':
        return 'Tunai';
      case 'transfer':
      case 'bank_transfer':
        return 'Transfer Bank';
      default:
        return method?.isNotEmpty == true ? method! : '-';
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // ==========================================
  // SUMMARY CARD
  // ==========================================

  Widget _buildSummaryCard({
    required String title,
    required int value,
    required IconData icon,
    required Color color,
    bool isCurrency = false,
  }) {
    return Card(
      elevation: 1,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              isCurrency
                  ? _formatCurrency(value)
                  : value.toString(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // DATE FILTER
  // ==========================================

  Widget _buildDateFilter() {
    return Card(
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Filter Periode Laporan',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _selectStartDate,
                    icon: const Icon(
                      Icons.calendar_today,
                      size: 16,
                    ),
                    label: Text(
                      _startDate == null
                          ? 'Tanggal Awal'
                          : _formatDate(_startDate),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _selectEndDate,
                    icon: const Icon(
                      Icons.event,
                      size: 16,
                    ),
                    label: Text(
                      _endDate == null
                          ? 'Tanggal Akhir'
                          : _formatDate(_endDate),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _selectedStatus,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Status Pesanan',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Semua Status'),
                      ),
                      ..._statusLabels.entries.map(
                        (entry) => DropdownMenuItem<String?>(
                          value: entry.key,
                          child: Text(
                            entry.value,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedStatus = value;
                      });
                      _loadReport();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  onPressed: _resetFilter,
                  tooltip: 'Reset Filter',
                  icon: const Icon(Icons.restart_alt),
                  style: IconButton.styleFrom(
                    backgroundColor:
                        AppColors.primary.withValues(alpha: 0.12),
                    foregroundColor: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // PAYMENT BADGE
  // ==========================================

  Widget _buildPaymentBadge(Object? paymentStatus) {
    final isPaid =
        paymentStatus?.toString().toLowerCase() == 'paid';

    final color = isPaid ? Colors.green : Colors.orange;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isPaid ? 'Sudah Dibayar' : 'Belum Dibayar',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ==========================================
  // ORDER CARD
  // ==========================================

  Widget _buildOrderCard(Map<String, Object?> order) {
    final status = order['status']?.toString() ?? 'pending';
    final orderNumber = order['order_number']?.toString() ?? '-';
    final customerName = order['customer_name']?.toString() ?? '-';
    final recipientName = order['recipient_name']?.toString() ?? '-';

    final total = (order['total'] as num?)?.toInt() ?? 0;
    final createdAt = order['created_at'];

    final statusColor = _statusColor(status);

    return Card(
      color: Colors.white,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.receipt_long,
                  color: Colors.blueGrey,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    orderNumber,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabels[status] ?? status,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 22),
            Row(
              children: [
                const Icon(
                  Icons.person_outline,
                  size: 18,
                  color: Colors.grey,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    customerName,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.local_shipping_outlined,
                  size: 18,
                  color: Colors.grey,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Penerima: $recipientName',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.access_time,
                  size: 18,
                  color: Colors.grey,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _formatDateTime(createdAt),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            const Divider(height: 22),
            Row(
              children: [
                const Text(
                  'Total Pesanan',
                  style: TextStyle(fontSize: 12),
                ),
                const Spacer(),
                Text(
                  _formatCurrency(total),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  'Metode Pembayaran',
                  style: TextStyle(fontSize: 12),
                ),
                const Spacer(),
                Flexible(
                  child: Text(
                    _paymentMethodLabel(
                      order['payment_method']?.toString(),
                    ),
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  'Status Pembayaran',
                  style: TextStyle(fontSize: 12),
                ),
                const Spacer(),
                _buildPaymentBadge(order['payment_status']),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // REPORT CONTENT
  // ==========================================

  Widget _buildReportContent() {
    final totalOrders = _summary['totalOrders'] ?? 0;
    final completedOrders = _summary['completedOrders'] ?? 0;
    final cancelledOrders = _summary['cancelledOrders'] ?? 0;
    final pendingOrders = _summary['pendingOrders'] ?? 0;
    final processingOrders = _summary['processingOrders'] ?? 0;
    final shippedOrders = _summary['shippedOrders'] ?? 0;

    final paidOrders = _summary['paidOrders'] ?? 0;
    final unpaidOrders = _summary['unpaidOrders'] ?? 0;

    final totalRevenue = _summary['totalRevenue'] ?? 0;

    return RefreshIndicator(
      onRefresh: _loadReport,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _buildDateFilter(),
          const SizedBox(height: 20),

          const Text(
            'Ringkasan Penjualan',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.0,
            children: [
              _buildSummaryCard(
                title: 'Pendapatan Diterima',
                value: totalRevenue,
                icon: Icons.payments,
                color: Colors.green,
                isCurrency: true,
              ),
              _buildSummaryCard(
                title: 'Total Transaksi',
                value: totalOrders,
                icon: Icons.receipt_long,
                color: Colors.blue,
              ),
              _buildSummaryCard(
                title: 'Pesanan Selesai',
                value: completedOrders,
                icon: Icons.check_circle,
                color: Colors.teal,
              ),
              _buildSummaryCard(
                title: 'Pesanan Dibatalkan',
                value: cancelledOrders,
                icon: Icons.cancel,
                color: Colors.red,
              ),
              _buildSummaryCard(
                title: 'Pembayaran Lunas',
                value: paidOrders,
                icon: Icons.verified,
                color: Colors.green,
              ),
              _buildSummaryCard(
                title: 'Belum Dibayar',
                value: unpaidOrders,
                icon: Icons.pending_actions,
                color: Colors.orange,
              ),
            ],
          ),

          const SizedBox(height: 24),

          const Text(
            'Rincian Status Pesanan',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          Card(
            color: Colors.white,
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildStatusSummaryRow(
                    'Menunggu Konfirmasi',
                    pendingOrders,
                    Colors.orange,
                  ),
                  const Divider(height: 20),
                  _buildStatusSummaryRow(
                    'Diproses',
                    processingOrders,
                    Colors.blue,
                  ),
                  const Divider(height: 20),
                  _buildStatusSummaryRow(
                    'Dikirim',
                    shippedOrders,
                    Colors.purple,
                  ),
                  const Divider(height: 20),
                  _buildStatusSummaryRow(
                    'Selesai',
                    completedOrders,
                    Colors.green,
                  ),
                  const Divider(height: 20),
                  _buildStatusSummaryRow(
                    'Dibatalkan',
                    cancelledOrders,
                    Colors.red,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Daftar Transaksi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '${_orders.length} transaksi',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (_orders.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.receipt_long,
                    size: 48,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Belum ada transaksi',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Tidak ada pesanan pada filter yang dipilih.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            )
          else
            ..._orders.map(_buildOrderCard),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildStatusSummaryRow(
    String label,
    int value,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13),
          ),
        ),
        Text(
          value.toString(),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  // ==========================================
  // BUILD
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Laporan Penjualan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _loadReport,
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 48,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loadReport,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : _buildReportContent(),
      floatingActionButton: _isLoading || _errorMessage != null
          ? null
          : FloatingActionButton.extended(
              onPressed: _isExporting ? null : _exportPdf,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: _isExporting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.picture_as_pdf),
              label: Text(
                _isExporting ? 'Membuat PDF...' : 'Export PDF',
              ),
            ),
    );
  }
}