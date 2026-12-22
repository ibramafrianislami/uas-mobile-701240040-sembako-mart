class OrderModel {
  final int? id;
  final String orderNumber;
  final int userId;
  final int? addressId;
  final String recipientName;
  final String recipientPhone;
  final String shippingAddress;
  final String? notes;
  final int subtotal;
  final int shippingCost;
  final int total;
  final String paymentMethod;
  final String paymentStatus;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const OrderModel({
    this.id,
    required this.orderNumber,
    required this.userId,
    this.addressId,
    required this.recipientName,
    required this.recipientPhone,
    required this.shippingAddress,
    this.notes,
    required this.subtotal,
    required this.shippingCost,
    required this.total,
    required this.paymentMethod,
    this.paymentStatus = 'pending',
    this.status = 'pending',
    this.createdAt,
    this.updatedAt,
  });

  factory OrderModel.fromMap(Map<String, Object?> map) {
    return OrderModel(
      id: map['id'] as int?,
      orderNumber: map['order_number'] as String,
      userId: map['user_id'] as int,
      addressId: map['address_id'] as int?,
      recipientName: map['recipient_name'] as String,
      recipientPhone: map['recipient_phone'] as String,
      shippingAddress: map['shipping_address'] as String,
      notes: map['notes'] as String?,
      subtotal: map['subtotal'] as int,
      shippingCost: map['shipping_cost'] as int,
      total: map['total'] as int,
      paymentMethod: map['payment_method'] as String,
      paymentStatus: map['payment_status'] as String,
      status: map['status'] as String,
      createdAt: map['created_at'] == null
          ? null
          : DateTime.parse(map['created_at'] as String),
      updatedAt: map['updated_at'] == null
          ? null
          : DateTime.parse(map['updated_at'] as String),
    );
  }

  String get statusLabel {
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
        return 'Tidak Diketahui';
    }
  }

  bool get canBeCancelled => status == 'pending';
}
