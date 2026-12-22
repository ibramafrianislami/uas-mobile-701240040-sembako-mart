
import '../core/database/database_helper.dart';
import '../models/product_model.dart';

class ProductRepository {
  final DatabaseHelper _databaseHelper;

  ProductRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  // Mengambil produk aktif untuk katalog customer.
  Future<List<ProductModel>> getProducts({
    int? categoryId,
    String? keyword,
    bool sortByPrice = false,
  }) async {
    try {
      final result = await _databaseHelper.getProducts(
        categoryId: categoryId,
        keyword: keyword,
        sortByPrice: sortByPrice,
      );

      return result.map((map) => ProductModel.fromMap(map)).toList();
    } catch (e) {
      throw Exception('Gagal mengambil produk: $e');
    }
  }

  // Mengambil seluruh produk, termasuk produk nonaktif untuk admin.
  Future<List<ProductModel>> getAllProductsForAdmin({
    String? keyword,
    int? categoryId,
  }) async {
    try {
      final db = await _databaseHelper.database;

      final conditions = <String>[];
      final arguments = <Object?>[];

      if (categoryId != null) {
        conditions.add('category_id = ?');
        arguments.add(categoryId);
      }

      if (keyword != null && keyword.trim().isNotEmpty) {
        conditions.add('name LIKE ?');
        arguments.add('%${keyword.trim()}%');
      }

      final result = await db.query(
        'products',
        where: conditions.isEmpty ? null : conditions.join(' AND '),
        whereArgs: arguments.isEmpty ? null : arguments,
        orderBy: 'name ASC',
      );

      return result.map((map) => ProductModel.fromMap(map)).toList();
    } catch (e) {
      throw Exception('Gagal mengambil seluruh produk admin: $e');
    }
  }

  // Mengambil detail produk berdasarkan ID.
  Future<ProductModel?> getProductById(int id) async {
    try {
      final result = await _databaseHelper.getProductById(id);

      if (result == null) return null;

      return ProductModel.fromMap(result);
    } catch (e) {
      throw Exception('Gagal mengambil detail produk: $e');
    }
  }

  // Menambahkan produk.
  Future<int> addProduct(ProductModel product) async {
    try {
      if (product.name.trim().isEmpty) {
        throw ArgumentError('Nama produk tidak boleh kosong.');
      }

      if (product.price < 0 || product.stock < 0) {
        throw ArgumentError('Harga dan stok tidak valid.');
      }

      return await _databaseHelper.insertProduct(
        product.toInsertMap(),
      );
    } catch (e) {
      throw Exception('Gagal menambahkan produk: $e');
    }
  }

  // Memperbarui produk.
  Future<int> updateProduct(ProductModel product) async {
    try {
      if (product.id == null) {
        throw ArgumentError('ID produk tidak ditemukan.');
      }

      if (product.name.trim().isEmpty) {
        throw ArgumentError('Nama produk tidak boleh kosong.');
      }

      if (product.price < 0 || product.stock < 0) {
        throw ArgumentError('Harga dan stok tidak valid.');
      }

      return await _databaseHelper.updateProduct(
        product.id!,
        product.toUpdateMap(),
      );
    } catch (e) {
      throw Exception('Gagal memperbarui produk: $e');
    }
  }

  // Menghapus produk.
  Future<int> deleteProduct(int id) async {
    try {
      return await _databaseHelper.deleteProduct(id);
    } catch (e) {
      throw Exception('Gagal menghapus produk: $e');
    }
  }
}
