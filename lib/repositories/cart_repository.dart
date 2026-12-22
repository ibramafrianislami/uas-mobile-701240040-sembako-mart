
import '../core/database/database_helper.dart';
import '../models/cart_model.dart';

class CartRepository {
  final DatabaseHelper _databaseHelper;

  CartRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  // ==========================================
  // GET CART ITEMS
  // ==========================================

  Future<List<CartModel>> getCartItems(int userId) async {
    try {
      final result = await _databaseHelper.getCartItems(userId);

      return result.map((map) => CartModel.fromMap(map)).toList();
    } catch (e) {
      throw Exception('Gagal mengambil keranjang: $e');
    }
  }

  // ==========================================
  // ADD TO CART
  // ==========================================

  Future<int> addToCart({
    required int userId,
    required int productId,
    int quantity = 1,
  }) async {
    try {
      return await _databaseHelper.addToCart(
        userId: userId,
        productId: productId,
        quantity: quantity,
      );
    } catch (e) {
      throw Exception('Gagal menambahkan produk ke keranjang: $e');
    }
  }

  // ==========================================
  // UPDATE CART QUANTITY
  // ==========================================

  Future<int> updateQuantity({
    required int cartId,
    required int quantity,
  }) async {
    try {
      return await _databaseHelper.updateCartQuantity(
        cartId: cartId,
        quantity: quantity,
      );
    } catch (e) {
      throw Exception('Gagal mengubah jumlah produk: $e');
    }
  }

  // ==========================================
  // REMOVE CART ITEM
  // ==========================================

  Future<int> removeCartItem(int cartId) async {
    try {
      return await _databaseHelper.removeCartItem(cartId);
    } catch (e) {
      throw Exception('Gagal menghapus produk dari keranjang: $e');
    }
  }

  // ==========================================
  // CLEAR CART
  // ==========================================

  Future<int> clearCart(int userId) async {
    try {
      return await _databaseHelper.clearCart(userId);
    } catch (e) {
      throw Exception('Gagal mengosongkan keranjang: $e');
    }
  }

  // ==========================================
  // GET CART TOTAL
  // ==========================================

  Future<int> getCartTotal(int userId) async {
    final items = await getCartItems(userId);

    return items.fold<int>(
      0,
      (total, item) => total + item.subtotal,
    );
  }

  // ==========================================
  // GET CART ITEM COUNT
  // ==========================================

  Future<int> getCartItemCount(int userId) async {
    final items = await getCartItems(userId);

    return items.fold<int>(
      0,
      (total, item) => total + item.quantity,
    );
  }

  // ==========================================
  // VALIDATE STOCK
  // ==========================================

  Future<bool> validateStock(int userId) async {
    final items = await getCartItems(userId);

    return items.every((item) => item.isStockAvailable);
  }
}
