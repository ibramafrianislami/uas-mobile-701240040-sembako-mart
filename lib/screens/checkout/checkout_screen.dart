import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/address_model.dart';
import '../../models/cart_model.dart';
import '../../models/order_model.dart';
import '../../repositories/address_repository.dart';
import '../../repositories/cart_repository.dart';
import '../../repositories/order_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/session_manager.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();

  final _recipientController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  final CartRepository _cartRepository = CartRepository();
  final OrderRepository _orderRepository = OrderRepository();
  final AddressRepository _addressRepository = AddressRepository();

  List<CartModel> _cartItems = [];
  List<AddressModel> _addresses = [];

  AddressModel? get _selectedAddress {
    for (final address in _addresses) {
      if (address.id == _selectedAddressId) {
        return address;
      }
    }

    return null;
  }

  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  String _paymentMethod = 'cod';

  int? _userId;
  int? _selectedAddressId;

  @override
  void initState() {
    super.initState();
    _loadCheckoutData();
  }

  @override
  void dispose() {
    _recipientController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  int get _subtotal {
    return _cartItems.fold<int>(
      0,
      (total, item) => total + item.subtotal,
    );
  }

  String _formatRupiah(int price) {
    final digits = price.toString();
    final result = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      result.write(digits[i]);

      final remaining = digits.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        result.write('.');
      }
    }

    return 'Rp ${result.toString()}';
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

  Future<void> _loadCheckoutData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final userId = await SessionManager().getUserId();

      if (userId == null) {
        throw Exception(
          'Sesi pengguna tidak ditemukan. Silakan login kembali.',
        );
      }

      final items = await _cartRepository.getCartItems(userId);
      final addresses = await _addressRepository.getAddresses(userId);

      if (items.isEmpty) {
        throw Exception('Keranjang belanja masih kosong.');
      }

      if (!mounted) return;

      final defaultAddress = addresses.isEmpty
          ? null
          : addresses.firstWhere(
              (address) => address.isDefault,
              orElse: () => addresses.first,
            );

      setState(() {
        _userId = userId;
        _cartItems = items;
        _addresses = addresses;
        _isLoading = false;
      });

      if (defaultAddress != null) {
        _applyAddress(defaultAddress);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _reloadAddresses() async {
    if (_userId == null) return;

    try {
      final addresses = await _addressRepository.getAddresses(_userId!);

      if (!mounted) return;

      AddressModel? addressToSelect;

      if (_selectedAddressId != null) {
        for (final address in addresses) {
          if (address.id == _selectedAddressId) {
            addressToSelect = address;
            break;
          }
        }
      }

      addressToSelect ??= addresses.isEmpty
          ? null
          : addresses.firstWhere(
              (address) => address.isDefault,
              orElse: () => addresses.first,
            );

      setState(() {
        _addresses = addresses;
      });

      if (addressToSelect != null) {
        _applyAddress(addressToSelect);
      } else {
        setState(() {
          _selectedAddressId = null;
          _recipientController.clear();
          _phoneController.clear();
          _addressController.clear();
        });
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat alamat: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _applyAddress(AddressModel address) {
    setState(() {
      _selectedAddressId = address.id;
      _recipientController.text = address.recipientName;
      _phoneController.text = address.phone;
      _addressController.text = address.fullAddress;
    });
  }

  void _clearSelectedAddress() {
    if (_selectedAddressId == null) return;

    setState(() {
      _selectedAddressId = null;
    });
  }

  Future<void> _showAddressPicker() async {
    if (_addresses.isEmpty) {
      await _openAddressManagement();
      return;
    }

    final selectedAddress = await showModalBottomSheet<AddressModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (bottomSheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Pilih Alamat Pengiriman',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Pilih alamat tujuan untuk pesanan kamu.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _addresses.length,
                    separatorBuilder: (context, index) {
                      return const SizedBox(height: 10);
                    },
                    itemBuilder: (context, index) {
                      final address = _addresses[index];
                      final isSelected =
                          address.id == _selectedAddressId;

                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          Navigator.pop(bottomSheetContext, address);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary.withValues(alpha: 0.08)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.border,
                              width: isSelected ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                isSelected
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                color: isSelected
                                    ? AppColors.primary
                                    : Colors.grey,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          address.label,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        if (address.isDefault)
                                          Container(
                                            padding:
                                                const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primary
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: const Text(
                                              'Utama',
                                              style: TextStyle(
                                                color: AppColors.primary,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      address.recipientName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      address.phone,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      address.fullAddress,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(bottomSheetContext);
                      _openAddressManagement();
                    },
                    icon: const Icon(Icons.settings_outlined),
                    label: const Text('Kelola Alamat'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selectedAddress != null && mounted) {
      _applyAddress(selectedAddress);
    }
  }

  Future<void> _openAddressManagement() async {
    await Navigator.pushNamed(context, AppRoutes.addresses);

    if (!mounted) return;

    await _reloadAddresses();
  }

  String? _validateRequired(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName wajib diisi.';
    }

    return null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nomor telepon wajib diisi.';
    }

    final phone = value.trim();

    if (!RegExp(r'^[0-9+]{10,15}$').hasMatch(phone)) {
      return 'Nomor telepon harus 10-15 digit.';
    }

    return null;
  }

  Future<bool> _showOrderSuccessDialog({
    required int orderId,
    required OrderModel? order,
  }) async {
    final orderNumber = order?.orderNumber ?? 'ID Pesanan: $orderId';
    final total = order?.total ?? _subtotal;
    final paymentMethod =
        order?.paymentMethod ?? _paymentMethod;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: Colors.green,
                    size: 60,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Pesanan Berhasil!',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Terima kasih sudah berbelanja di SEMBAKO MART.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F8F5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.border,
                    ),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Nomor Pesanan',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      SelectableText(
                        orderNumber,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Pembayaran',
                            style: TextStyle(fontSize: 13),
                          ),
                          Text(
                            _formatRupiah(total),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Metode Pembayaran',
                            style: TextStyle(fontSize: 12),
                          ),
                          Flexible(
                            child: Text(
                              _paymentMethodLabel(paymentMethod),
                              textAlign: TextAlign.end,
                              style: const TextStyle(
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
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(dialogContext, true);
                    },
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: const Text('Lihat Detail Pesanan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext, false);
                    },
                    child: const Text('Selesai'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    return result ?? false;
  }

  Future<void> _submitOrder() async {
    if (_isSubmitting) return;

    if (!_formKey.currentState!.validate()) return;

    if (_userId == null || _cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data checkout tidak tersedia.'),
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final orderId = await _orderRepository.createOrder(
        userId: _userId!,
        recipientName: _recipientController.text.trim(),
        recipientPhone: _phoneController.text.trim(),
        shippingAddress: _addressController.text.trim(),
        paymentMethod: _paymentMethod,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        addressId: _selectedAddressId,
      );

      if (!mounted) return;

      // Ambil nomor pesanan asli dari database.
      OrderModel? order;

      try {
        order = await _orderRepository.getOrderById(
          orderId: orderId,
          userId: _userId!,
        );
      } catch (_) {
        // Pesanan sudah tersimpan. Jika pengambilan detail gagal,
        // dialog tetap ditampilkan dengan ID pesanan sebagai cadangan.
      }

      if (!mounted) return;

      final navigator = Navigator.of(context);

      final shouldViewDetails = await _showOrderSuccessDialog(
        orderId: orderId,
        order: order,
      );

      if (!mounted) return;

      // Tutup halaman checkout dan kembalikan hasil ke halaman sebelumnya.
      navigator.pop(true);

      // Jika pengguna memilih detail, buka halaman detail pesanan.
      if (shouldViewDetails) {
        navigator.pushNamed(
          AppRoutes.orderDetail,
          arguments: orderId,
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuat pesanan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    VoidCallback? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      onChanged: onChanged == null ? null : (_) => onChanged(),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        alignLabelWithHint: maxLines > 1,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.border,
          ),
        ),
      ),
    );
  }

  Widget _buildSavedAddressSection() {
    final selectedAddress = _selectedAddress;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Alamat Pengiriman',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              TextButton(
                onPressed: _isSubmitting ? null : _showAddressPicker,
                child: Text(
                  _addresses.isEmpty ? 'Tambah' : 'Pilih',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (selectedAddress != null) ...[
            Row(
              children: [
                Text(
                  selectedAddress.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (selectedAddress.isDefault) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Utama',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 5),
            Text(
              '${selectedAddress.recipientName} • ${selectedAddress.phone}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              selectedAddress.fullAddress,
              style: const TextStyle(fontSize: 13),
            ),
          ] else ...[
            const Text(
              'Belum ada alamat tersimpan. Kamu bisa mengisi alamat secara manual atau menambahkan alamat baru.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOrderItems() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ringkasan Produk',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          ..._cartItems.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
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
                        const SizedBox(height: 4),
                        Text(
                          '${item.quantity} x ${_formatRupiah(item.price)}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _formatRupiah(item.subtotal),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Subtotal',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                _formatRupiah(_subtotal),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          const Text(
            'Ongkos kirim: Gratis',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethod() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Metode Pembayaran',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 10),
          RadioGroup<String>(
            groupValue: _paymentMethod,
            onChanged: (value) {
              if (_isSubmitting || value == null) return;

              setState(() {
                _paymentMethod = value;
              });
            },
            child: Column(
              children: [
                RadioListTile<String>(
                  value: 'cod',
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Bayar di Tempat (COD)'),
                  subtitle: const Text('Bayar saat pesanan diterima'),
                  secondary: const Icon(Icons.payments_outlined),
                ),
                const Divider(),
                RadioListTile<String>(
                  value: 'bank_transfer',
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Transfer Bank'),
                  subtitle: const Text('Pembayaran melalui transfer bank'),
                  secondary: const Icon(
                    Icons.account_balance_outlined,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckoutForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Informasi Penerima',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 14),
          _buildTextField(
            controller: _recipientController,
            label: 'Nama Penerima',
            icon: Icons.person_outline_rounded,
            validator: (value) =>
                _validateRequired(value, 'Nama penerima'),
            onChanged: _clearSelectedAddress,
          ),
          const SizedBox(height: 14),
          _buildTextField(
            controller: _phoneController,
            label: 'Nomor Telepon',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            validator: _validatePhone,
            onChanged: _clearSelectedAddress,
          ),
          const SizedBox(height: 14),
          _buildTextField(
            controller: _addressController,
            label: 'Alamat Lengkap',
            icon: Icons.location_on_outlined,
            maxLines: 3,
            validator: (value) =>
                _validateRequired(value, 'Alamat lengkap'),
            onChanged: _clearSelectedAddress,
          ),
          const SizedBox(height: 14),
          _buildTextField(
            controller: _notesController,
            label: 'Catatan Pesanan (Opsional)',
            icon: Icons.note_alt_outlined,
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.border),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _submitOrder,
            child: _isSubmitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Buat Pesanan',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text(
          'Checkout',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: Colors.red,
                          size: 55,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadCheckoutData,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          _buildOrderItems(),
                          const SizedBox(height: 20),
                          _buildSavedAddressSection(),
                          const SizedBox(height: 20),
                          _buildCheckoutForm(),
                          const SizedBox(height: 20),
                          _buildPaymentMethod(),
                        ],
                      ),
                    ),
                    _buildSubmitButton(),
                  ],
                ),
    );
  }
}