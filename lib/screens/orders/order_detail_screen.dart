import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '../../models/order_item_model.dart';
import '../../models/order_model.dart';
import '../../repositories/order_repository.dart';
import '../../services/session_manager.dart';
import '../../services/order_invoice_pdf_service.dart';

class OrderDetailScreen extends StatefulWidget {
  final int orderId;

  const OrderDetailScreen({
    super.key,
    required this.orderId,
  });

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final OrderRepository _orderRepository = OrderRepository();
  final OrderInvoicePdfService _invoiceService =
      OrderInvoicePdfService();

  OrderModel? _order;
  List<OrderItemModel> _orderItems = [];

  bool _isLoading = true;
  bool _isCancelling = false;
  bool _isPrinting = false;

  String? _errorMessage;

  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  final List<Map<String, String>> _timelineSteps = [
    {
      'status': 'pending',
      'title': 'Menunggu Konfirmasi',
      'description': 'Pesanan berhasil dibuat dan menunggu konfirmasi admin.',
    },
    {
      'status': 'processing',
      'title': 'Pesanan Diproses',
      'description': 'Pesanan sedang disiapkan oleh pihak toko.',
    },
    {
      'status': 'shipped',
      'title': 'Pesanan Dikirim',
      'description': 'Pesanan sedang dalam perjalanan menuju alamat kamu.',
    },
    {
      'status': 'completed',
      'title': 'Pesanan Selesai',
      'description': 'Pesanan telah diterima. Terima kasih sudah berbelanja!',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadOrderDetail();
  }

  // ==========================================
  // LOAD DETAIL PESANAN
  // ==========================================

  Future<void> _loadOrderDetail() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final userId = await SessionManager().getUserId();

      if (userId == null) {
        throw Exception(
          'Sesi pengguna tidak ditemukan. Silakan login kembali.',
        );
      }

      final order = await _orderRepository.getOrderById(
        orderId: widget.orderId,
        userId: userId,
      );

      if (order == null) {
        throw Exception('Pesanan tidak ditemukan.');
      }

      final items = await _orderRepository.getOrderItems(
        widget.orderId,
      );

      if (!mounted) return;

      setState(() {
        _order = order;
        _orderItems = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  // ==========================================
  // CETAK / SIMPAN INVOICE PDF
  // ==========================================

  Future<void> _printInvoice() async {
    if (_order == null || _isPrinting) return;

    setState(() {
      _isPrinting = true;
    });

    try {
      final pdfBytes = await _invoiceService.generateInvoice(
        order: _order!,
        items: _orderItems,
      );

      if (!mounted) return;

      await Printing.layoutPdf(
        onLayout: (_) async => pdfBytes,
        name: 'Invoice_${_order!.orderNumber}.pdf',
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal membuat invoice: '
            '${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPrinting = false;
        });
      }
    }
  }

  // ==========================================
  // BATALKAN PESANAN
  // ==========================================

  Future<void> _cancelOrder() async {
    if (_order == null || _isCancelling) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Batalkan Pesanan?'),
          content: const Text(
            'Apakah kamu yakin ingin membatalkan pesanan ini? '
            'Pesanan yang sudah dibatalkan tidak dapat dipulihkan.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Tidak'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Ya, Batalkan'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isCancelling = true;
    });

    try {
      final userId = await SessionManager().getUserId();

      if (userId == null) {
        throw Exception('Sesi pengguna tidak ditemukan.');
      }

      await _orderRepository.cancelOrder(
        orderId: widget.orderId,
        userId: userId,
      );

      if (!mounted) return;

      await _loadOrderDetail();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesanan berhasil dibatalkan.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isCancelling = false;
        });
      }
    }
  }

  // ==========================================
  // FORMAT DATA
  // ==========================================

  String _formatCurrency(int amount) {
    return _currencyFormat.format(amount);
  }

  String _formatDate(DateTime? date) {
    if (date == null) {
      return 'Tanggal tidak tersedia';
    }

    return DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(date);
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

  Color _statusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'processing':
        return Colors.blue;
      case 'shipped':
        return Colors.deepPurple;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // ==========================================
  // SECTION CARD
  // ==========================================

  Widget _buildSection({
    required String title,
    required Widget child,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }

  // ==========================================
  // STATUS TIMELINE
  // ==========================================

  Widget _buildStatusTimeline(OrderModel order) {
    if (order.status == 'cancelled') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.red.withValues(alpha: 0.3),
          ),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.cancel_outlined,
              color: Colors.red,
              size: 32,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pesanan Dibatalkan',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Pesanan ini telah dibatalkan dan tidak akan '
                    'dilanjutkan ke proses berikutnya.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final currentIndex = _timelineSteps.indexWhere(
      (step) => step['status'] == order.status,
    );

    final activeIndex = currentIndex < 0 ? 0 : currentIndex;

    return Column(
      children: List.generate(_timelineSteps.length, (index) {
        final step = _timelineSteps[index];
        final isCompleted = index < activeIndex;
        final isCurrent = index == activeIndex;
        final isLast = index == _timelineSteps.length - 1;

        return _buildTimelineStep(
          title: step['title']!,
          description: step['description']!,
          isCompleted: isCompleted,
          isCurrent: isCurrent,
          isLast: isLast,
        );
      }),
    );
  }

  Widget _buildTimelineStep({
    required String title,
    required String description,
    required bool isCompleted,
    required bool isCurrent,
    required bool isLast,
  }) {
    final Color stepColor = isCompleted
        ? Colors.green
        : isCurrent
            ? Colors.green.shade700
            : Colors.grey.shade400;

    final Color textColor = isCompleted || isCurrent
        ? Colors.black87
        : Colors.grey.shade500;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 34,
            child: Column(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: isCompleted || isCurrent
                        ? stepColor
                        : Colors.grey.shade100,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: stepColor,
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    isCompleted || isCurrent
                        ? Icons.check
                        : Icons.circle_outlined,
                    color: isCompleted || isCurrent
                        ? Colors.white
                        : Colors.grey.shade400,
                    size: 17,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      constraints: const BoxConstraints(
                        minHeight: 42,
                      ),
                      color: isCompleted
                          ? Colors.green
                          : Colors.grey.shade300,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: 3,
                bottom: isLast ? 0 : 25,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isCurrent
                                ? FontWeight.bold
                                : FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                      ),
                      if (isCurrent)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Saat ini',
                            style: TextStyle(
                              color: Colors.green,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: isCurrent
                          ? Colors.grey.shade700
                          : Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // INFORMASI PESANAN
  // ==========================================

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ),
          const Text(': '),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // ITEM PESANAN
  // ==========================================

  Widget _buildOrderItem(OrderItemModel item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.shopping_bag_outlined,
              color: Colors.grey.shade600,
              size: 28,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${item.quantity} x ${_formatCurrency(item.unitPrice)}',
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _formatCurrency(item.subtotal),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TOMBOL BATALKAN
  // ==========================================

  Widget _buildCancelButton(OrderModel order) {
    if (order.status != 'pending') {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _isCancelling ? null : _cancelOrder,
          icon: _isCancelling
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              : const Icon(Icons.cancel_outlined),
          label: Text(
            _isCancelling
                ? 'Membatalkan Pesanan...'
                : 'Batalkan Pesanan',
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.red,
            side: const BorderSide(color: Colors.red),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // TOMBOL INVOICE
  // ==========================================

  Widget _buildInvoiceButton() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _isPrinting ? null : _printInvoice,
          icon: _isPrinting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.picture_as_pdf_outlined),
          label: Text(
            _isPrinting
                ? 'Menyiapkan Invoice...'
                : 'Cetak / Simpan Invoice PDF',
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green.shade700,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // KONTEN DETAIL PESANAN
  // ==========================================

  Widget _buildOrderContent() {
    final order = _order!;

    return RefreshIndicator(
      onRefresh: _loadOrderDetail,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSection(
            title: 'Informasi Pesanan',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoRow('Nomor Pesanan', order.orderNumber),
                _buildInfoRow('Tanggal', _formatDate(order.createdAt)),
                _buildInfoRow(
                  'Metode Pembayaran',
                  _paymentMethodLabel(order.paymentMethod),
                ),
                _buildInfoRow(
                  'Status Pembayaran',
                  _paymentStatusLabel(order.paymentStatus),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const SizedBox(
                      width: 125,
                      child: Text('Status Pesanan'),
                    ),
                    const Text(': '),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _statusColor(order.status).withValues(
                          alpha: 0.12,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        order.statusLabel,
                        style: TextStyle(
                          color: _statusColor(order.status),
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // TIMELINE STATUS PESANAN
          _buildSection(
            title: 'Perjalanan Pesanan',
            child: _buildStatusTimeline(order),
          ),

          _buildSection(
            title: 'Informasi Penerima',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoRow('Nama', order.recipientName),
                _buildInfoRow('Nomor Telepon', order.recipientPhone),
                _buildInfoRow('Alamat', order.shippingAddress),
                if (order.notes != null && order.notes!.trim().isNotEmpty)
                  _buildInfoRow('Catatan', order.notes!),
              ],
            ),
          ),

          _buildSection(
            title: 'Produk Pesanan',
            child: _orderItems.isEmpty
                ? const Text('Tidak ada produk dalam pesanan ini.')
                : Column(
                    children: _orderItems.map(_buildOrderItem).toList(),
                  ),
          ),

          _buildSection(
            title: 'Rincian Pembayaran',
            child: Column(
              children: [
                _buildInfoRow(
                  'Subtotal',
                  _formatCurrency(order.subtotal),
                ),
                _buildInfoRow(
                  'Ongkos Kirim',
                  _formatCurrency(order.shippingCost),
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Pembayaran',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _formatCurrency(order.total),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          _buildInvoiceButton(),
          _buildCancelButton(order),
        ],
      ),
    );
  }

  // ==========================================
  // BUILD
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Pesanan'),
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
                          size: 48,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loadOrderDetail,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : _buildOrderContent(),
    );
  }
}