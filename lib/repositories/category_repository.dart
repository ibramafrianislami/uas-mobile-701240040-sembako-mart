
import '../core/database/database_helper.dart';
import '../models/category_model.dart';

class CategoryRepository {
  final DatabaseHelper _databaseHelper;

  CategoryRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper =
            databaseHelper ?? DatabaseHelper.instance;

  Future<List<CategoryModel>> getAllCategories() async {
    try {
      final db = await _databaseHelper.database;

      final result = await db.query(
        'categories',
        orderBy: 'name ASC',
      );

      return result
          .map((map) => CategoryModel.fromMap(map))
          .toList();
    } catch (e) {
      throw Exception('Gagal mengambil kategori: $e');
    }
  }

  Future<int> addCategory(CategoryModel category) async {
    try {
      final name = category.name.trim();

      if (name.isEmpty) {
        throw Exception('Nama kategori wajib diisi.');
      }

      final db = await _databaseHelper.database;

      return await db.insert(
        'categories',
        {
          'name': name,
          'description':
              category.description?.trim().isEmpty ?? true
                  ? null
                  : category.description!.trim(),
          'icon_name': category.iconName,
          'created_at': DateTime.now().toIso8601String(),
        },
      );
    } catch (e) {
      if (e.toString().contains('UNIQUE constraint failed')) {
        throw Exception('Nama kategori sudah digunakan.');
      }

      throw Exception(
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<int> updateCategory(CategoryModel category) async {
    try {
      if (category.id == null) {
        throw Exception('ID kategori tidak valid.');
      }

      final name = category.name.trim();

      if (name.isEmpty) {
        throw Exception('Nama kategori wajib diisi.');
      }

      final db = await _databaseHelper.database;

      return await db.update(
        'categories',
        {
          'name': name,
          'description':
              category.description?.trim().isEmpty ?? true
                  ? null
                  : category.description!.trim(),
          'icon_name': category.iconName,
        },
        where: 'id = ?',
        whereArgs: [category.id],
      );
    } catch (e) {
      if (e.toString().contains('UNIQUE constraint failed')) {
        throw Exception('Nama kategori sudah digunakan.');
      }

      throw Exception(
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<int> deleteCategory(int id) async {
    try {
      final db = await _databaseHelper.database;

      return await db.delete(
        'categories',
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      if (e.toString().contains('FOREIGN KEY constraint failed')) {
        throw Exception(
          'Kategori tidak dapat dihapus karena masih digunakan oleh produk.',
        );
      }

      throw Exception(
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }
}
