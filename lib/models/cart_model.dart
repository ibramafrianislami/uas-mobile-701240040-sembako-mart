class CartModel {
  final int cartId;
  final int userId;
  final int productId;
  final String productName;
  final int price;
  final int quantity;
  final int stock;
  final String? imagePath;

  const CartModel({
    required this.cartId,
    required this.userId,
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
    required this.stock,
    this.imagePath,
  });

  factory CartModel.fromMap(Map<String, Object?> map) {
    return CartModel(
      cartId: map['cart_id'] as int,
      userId: map['user_id'] as int,
      productId: map['product_id'] as int,
      productName: map['name'] as String,
      price: map['price'] as int,
      quantity: map['quantity'] as int,
      stock: map['stock'] as int,
      imagePath: map['image_path'] as String?,
    );
  }

  int get subtotal => price * quantity;

  bool get isStockAvailable => quantity <= stock;

  CartModel copyWith({int? quantity}) {
    return CartModel(
      cartId: cartId,
      userId: userId,
      productId: productId,
      productName: productName,
      price: price,
      quantity: quantity ?? this.quantity,
      stock: stock,
      imagePath: imagePath,
    );
  }
}
