class OrderItemModel {
  final int? id;
  final int orderId;
  final int? productId;
  final String productName;
  final String? productImagePath;
  final int quantity;
  final int unitPrice;
  final int subtotal;

  const OrderItemModel({
    this.id,
    required this.orderId,
    this.productId,
    required this.productName,
    this.productImagePath,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  factory OrderItemModel.fromMap(Map<String, Object?> map) {
    return OrderItemModel(
      id: map['id'] as int?,
      orderId: map['order_id'] as int,
      productId: map['product_id'] as int?,
      productName: map['product_name'] as String,
      productImagePath: map['product_image_path'] as String?,
      quantity: map['quantity'] as int,
      unitPrice: map['unit_price'] as int,
      subtotal: map['subtotal'] as int,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'order_id': orderId,
      'product_id': productId,
      'product_name': productName,
      'product_image_path': productImagePath,
      'quantity': quantity,
      'unit_price': unitPrice,
      'subtotal': subtotal,
    };
  }
}
