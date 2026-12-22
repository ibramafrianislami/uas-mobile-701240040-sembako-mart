import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/order_item_model.dart';
import '../../models/order_model.dart';
import '../../repositories/order_repository.dart';

class AdminOrderDetailScreen extends StatefulWidget {
  final int orderId;

  const AdminOrderDetailScreen({
    super.key,
    required this.orderId,
  });

  @override
  State<AdminOrderDetailScreen> createState() =>
      _AdminOrderDetailScreenState();
}

class _AdminOrderDetailScreenState
    extends State<AdminOrderDetailScreen> {
  final OrderRepository _orderRepository = OrderRepository();

  OrderModel? _order;
  List<OrderItemModel> _items = [];

  bool _isLoading = true;
  bool _isUpdating = false;
  String? _errorMessage;

  final Map<String, String> _statusLabels = {
    'pending': 'Menunggu Konfirmasi',
    'processing': 'Diproses',
    'shipped': 'Dikirim',
    'completed': 'Selesai',
    'cancelled': 'Dibatalkan',
  };

  final Map<String, List<String>> _allowedTransitions = {
    'pending': ['processing', 'cancelled'],
    'processing': ['shipped'],
    'shipped': ['completed'],
    'completed': [],
    'cancelled': [],
  };

  @override
  void initState() {
    super.initState();
    _loadOrderDetail();
  }

  Future<void> _loadOrderDetail() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final order = await _orderRepository.getAdminOrderById(
        widget.orderId,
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
        _items = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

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

    return 'Rp${buffer.toString()}';
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';

    final value = date.toLocal();

    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    final year = value.year;
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');

    return '$day/$month/$year $hour:$minute';
  }

  String _paymentMethodLabel(String method) {
    switch (method.toLowerCase()) {
      case 'cod':
        return 'Bayar di Tempat (COD)';
      case 'transfer':
        return 'Transfer Bank';
      case 'cash':
        return 'Tunai';
      default:
        return method;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'processing':
        return Colors.blue;
      case 'shipped':
        return Colors.indigo;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 13,
              ),
            ),
          ),
          const Text(': '),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _statusLabels[status] ?? 'Tidak Diketahui',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildOrderItems() {
    if (_items.isEmpty) {
      return const Text(
        'Tidak ada detail produk pada pesanan ini.',
        style: TextStyle(color: Colors.grey),
      );
    }

    return Column(
      children: _items.map((item) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: AppColors.primary,
                  size: 27,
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
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${item.quantity} x ${_formatCurrency(item.unitPrice)}',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _formatCurrency(item.subtotal),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Future<void> _changeOrderStatus(String newStatus) async {
    final order = _order;

    if (order == null || _isUpdating) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Ubah Status Pesanan'),
          content: Text(
            'Apakah Anda yakin ingin mengubah status pesanan '
            'menjadi "${_statusLabels[newStatus]}"?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Ya, Ubah'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() {
      _isUpdating = true;
    });

    try {
      await _orderRepository.updateOrderStatus(
        orderId: widget.orderId,
        newStatus: newStatus,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Status pesanan berhasil diperbarui.'),
          backgroundColor: Colors.green,
        ),
      );

      await _loadOrderDetail();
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
          _isUpdating = false;
        });
      }
    }
  }

  Future<void> _markAsPaid() async {
    final order = _order;

    if (order == null || _isUpdating) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Konfirmasi Pembayaran'),
          content: const Text(
            'Pastikan pembayaran pelanggan benar-benar sudah diterima '
            'dan diverifikasi. Tandai pesanan ini sebagai sudah dibayar?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Ya, Sudah Dibayar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() {
      _isUpdating = true;
    });

    try {
      await _orderRepository.updatePaymentStatus(
        orderId: widget.orderId,
        newPaymentStatus: 'paid',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Status pembayaran berhasil diperbarui.'),
          backgroundColor: Colors.green,
        ),
      );

      await _loadOrderDetail();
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
          _isUpdating = false;
        });
      }
    }
  }

  Widget _buildOrderSummary(OrderModel order) {
    return Column(
      children: [
        _buildInfoRow(
          'Subtotal',
          _formatCurrency(order.subtotal),
        ),
        _buildInfoRow(
          'Ongkos Kirim',
          _formatCurrency(order.shippingCost),
        ),
        const Divider(),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Total Pembayaran',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            Text(
              _formatCurrency(order.total),
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailContent(OrderModel order) {
    final nextStatuses = _allowedTransitions[order.status] ?? [];

    final paymentMethod = order.paymentMethod.toLowerCase();
    final isPaid = order.paymentStatus.toLowerCase() == 'paid';
    final isCancelled = order.status == 'cancelled';

    final isCodOrCash =
        paymentMethod == 'cod' || paymentMethod == 'cash';

    // Transfer dapat diverifikasi selama pesanan tidak dibatalkan.
    // COD/tunai hanya dapat dilunasi setelah pesanan selesai.
    final canMarkAsPaid = !isPaid &&
        !isCancelled &&
        (!isCodOrCash || order.status == 'completed');

    String? paymentHint;

    if (!isPaid && isCodOrCash && !isCancelled) {
      paymentHint = order.status == 'completed'
          ? 'Pastikan pelanggan sudah menerima barang dan membayar.'
          : 'Pembayaran COD/tunai dapat dilunasi setelah pesanan selesai.';
    } else if (!isPaid &&
        paymentMethod == 'transfer' &&
        !isCancelled) {
      paymentHint = 'Verifikasi pembayaran transfer sebelum menandai lunas.';
    } else if (isCancelled) {
      paymentHint = 'Pesanan dibatalkan. Pembayaran tidak dapat diproses.';
    }

    return RefreshIndicator(
      onRefresh: _loadOrderDetail,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Informasi Pesanan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildInfoRow('Nomor Pesanan', order.orderNumber),
                  _buildInfoRow(
                    'Tanggal Pesanan',
                    _formatDate(order.createdAt),
                  ),
                  _buildInfoRow(
                    'Status Pesanan',
                    _statusLabels[order.status] ?? order.status,
                  ),
                  _buildInfoRow(
                    'ID Pelanggan',
                    order.userId.toString(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Informasi Pelanggan'),
                  _buildInfoRow('Nama', order.recipientName),
                  _buildInfoRow('Telepon', order.recipientPhone),
                  _buildInfoRow('Alamat', order.shippingAddress),
                  _buildInfoRow(
                    'Catatan',
                    order.notes ?? '-',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Produk yang Dipesan'),
                  _buildOrderItems(),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Rincian Pembayaran'),
                  _buildInfoRow(
                    'Metode',
                    _paymentMethodLabel(order.paymentMethod),
                  ),
                  _buildInfoRow(
                    'Status',
                    isPaid ? 'Sudah Dibayar' : 'Belum Dibayar',
                  ),
                  const SizedBox(height: 8),
                  _buildOrderSummary(order),

                  if (paymentHint != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline,
                            color: Colors.blue,
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              paymentHint,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.blue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (canMarkAsPaid) ...[
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _isUpdating ? null : _markAsPaid,
                        icon: const Icon(Icons.payments_outlined),
                        label: const Text('Tandai Sudah Dibayar'),
                      ),
                    ),
                  ],

                  if (isPaid) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.green,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Pembayaran sudah dikonfirmasi lunas.',
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Pengelolaan Status Pesanan'),
                  _buildStatusBadge(order.status),
                  const SizedBox(height: 16),
                  if (nextStatuses.isEmpty)
                    Text(
                      order.status == 'completed'
                          ? 'Pesanan sudah selesai.'
                          : 'Tidak ada perubahan status yang tersedia.',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    )
                  else
                    ...nextStatuses.map((status) {
                      final isCancel = status == 'cancelled';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _isUpdating
                                ? null
                                : () => _changeOrderStatus(status),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isCancel
                                  ? Colors.red
                                  : AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                vertical: 13,
                              ),
                            ),
                            icon: Icon(
                              isCancel
                                  ? Icons.cancel_outlined
                                  : Icons.arrow_forward,
                            ),
                            label: Text(
                              isCancel
                                  ? 'Batalkan Pesanan'
                                  : 'Ubah ke ${_statusLabels[status]}',
                            ),
                          ),
                        ),
                      );
                    }),
                  if (_isUpdating) ...[
                    const SizedBox(height: 8),
                    const Center(
                      child: CircularProgressIndicator(),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text(
          'Detail Pesanan',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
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
                        ElevatedButton(
                          onPressed: _loadOrderDetail,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : _order == null
                  ? const Center(
                      child: Text('Pesanan tidak ditemukan.'),
                    )
                  : Stack(
                      children: [
                        _buildDetailContent(_order!),
                        if (_isUpdating)
                          const Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            child: LinearProgressIndicator(),
                          ),
                      ],
                    ),
    );
  }
}