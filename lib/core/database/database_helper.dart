import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../services/password_service.dart';

class DatabaseHelper {
  DatabaseHelper._privateConstructor();

  static final DatabaseHelper instance =
      DatabaseHelper._privateConstructor();

  static Database? _database;

  static const String _databaseName = 'sembako_mart.db';
  static const int _databaseVersion = 2;

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, _databaseName);

    return openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createTables(db);
    await _createIndexes(db);
    await _seedCategories(db);
    await _seedProducts(db);
    await _seedAdmin(db);
  }

  Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _seedAdmin(db);
    }
  }

  Future<void> _seedAdmin(Database db) async {
    const adminEmail = 'admin@sembakomart.com';
    const adminPassword = 'Admin123!';

    final existingAdmin = await db.query(
      'users',
      columns: ['id', 'role'],
      where: 'email = ?',
      whereArgs: [adminEmail],
      limit: 1,
    );

    if (existingAdmin.isNotEmpty) {
      if (existingAdmin.first['role'] == 'admin') return;

      throw Exception(
        'Email admin bawaan sudah digunakan akun customer. '
        'Gunakan email admin lain atau ubah email akun customer tersebut.',
      );
    }

    final passwordService = PasswordService();
    final salt = passwordService.generateSalt();
    final passwordHash = await passwordService.hashPassword(
      adminPassword,
      salt,
    );

    await db.insert(
      'users',
      {
        'full_name': 'Administrator',
        'email': adminEmail,
        'password_hash': passwordHash,
        'password_salt': salt,
        'phone': null,
        'role': 'admin',
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  // ==========================================
  // TABLE CREATION
  // ==========================================

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL COLLATE NOCASE UNIQUE,
        password_hash TEXT NOT NULL,
        password_salt TEXT NOT NULL,
        phone TEXT,
        role TEXT NOT NULL DEFAULT 'customer'
          CHECK(role IN ('admin', 'customer')),
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        description TEXT,
        icon_name TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        description TEXT,
        price INTEGER NOT NULL CHECK(price >= 0),
        stock INTEGER NOT NULL DEFAULT 0 CHECK(stock >= 0),
        image_path TEXT,
        is_active INTEGER NOT NULL DEFAULT 1
          CHECK(is_active IN (0, 1)),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id)
          REFERENCES categories(id)
          ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE addresses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        label TEXT NOT NULL,
        recipient_name TEXT NOT NULL,
        phone TEXT NOT NULL,
        full_address TEXT NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0
          CHECK(is_default IN (0, 1)),
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id)
          REFERENCES users(id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE cart (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        quantity INTEGER NOT NULL DEFAULT 1
          CHECK(quantity > 0),
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id)
          REFERENCES users(id)
          ON DELETE CASCADE,
        FOREIGN KEY (product_id)
          REFERENCES products(id)
          ON DELETE CASCADE,
        UNIQUE(user_id, product_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_number TEXT NOT NULL UNIQUE,
        user_id INTEGER NOT NULL,
        address_id INTEGER,
        recipient_name TEXT NOT NULL,
        recipient_phone TEXT NOT NULL,
        shipping_address TEXT NOT NULL,
        notes TEXT,
        subtotal INTEGER NOT NULL CHECK(subtotal >= 0),
        shipping_cost INTEGER NOT NULL DEFAULT 0
          CHECK(shipping_cost >= 0),
        total INTEGER NOT NULL CHECK(total >= 0),
        payment_method TEXT NOT NULL
          CHECK(payment_method IN ('cod', 'bank_transfer')),
        payment_status TEXT NOT NULL DEFAULT 'pending'
          CHECK(payment_status IN ('pending', 'paid')),
        status TEXT NOT NULL DEFAULT 'pending'
          CHECK(status IN (
            'pending',
            'processing',
            'shipped',
            'completed',
            'cancelled'
          )),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id)
          REFERENCES users(id)
          ON DELETE RESTRICT,
        FOREIGN KEY (address_id)
          REFERENCES addresses(id)
          ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE order_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL,
        product_id INTEGER,
        product_name TEXT NOT NULL,
        product_image_path TEXT,
        quantity INTEGER NOT NULL CHECK(quantity > 0),
        unit_price INTEGER NOT NULL CHECK(unit_price >= 0),
        subtotal INTEGER NOT NULL CHECK(subtotal >= 0),
        FOREIGN KEY (order_id)
          REFERENCES orders(id)
          ON DELETE CASCADE,
        FOREIGN KEY (product_id)
          REFERENCES products(id)
          ON DELETE SET NULL
      )
    ''');
  }

  // ==========================================
  // INDEXES
  // ==========================================

  Future<void> _createIndexes(Database db) async {
    await db.execute('''
      CREATE INDEX idx_products_category
      ON products(category_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_products_name
      ON products(name)
    ''');

    await db.execute('''
      CREATE INDEX idx_cart_user
      ON cart(user_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_orders_user
      ON orders(user_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_orders_status
      ON orders(status)
    ''');

    await db.execute('''
      CREATE INDEX idx_order_items_order
      ON order_items(order_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_addresses_user
      ON addresses(user_id)
    ''');
  }

  // ==========================================
  // SEED CATEGORIES
  // ==========================================

  Future<void> _seedCategories(Database db) async {
    final now = DateTime.now().toIso8601String();

    final categories = [
      {
        'name': 'Beras',
        'description': 'Berbagai jenis beras berkualitas',
        'icon_name': 'rice_bowl',
      },
      {
        'name': 'Minyak Goreng',
        'description': 'Minyak goreng untuk kebutuhan memasak',
        'icon_name': 'water_drop',
      },
      {
        'name': 'Gula dan Garam',
        'description': 'Gula dan garam kebutuhan dapur',
        'icon_name': 'icecream',
      },
      {
        'name': 'Telur',
        'description': 'Telur segar berkualitas',
        'icon_name': 'egg',
      },
      {
        'name': 'Tepung',
        'description': 'Berbagai jenis tepung',
        'icon_name': 'bakery',
      },
      {
        'name': 'Mie Instan',
        'description': 'Mie instan berbagai varian',
        'icon_name': 'ramen',
      },
      {
        'name': 'Susu dan Minuman',
        'description': 'Susu dan minuman keluarga',
        'icon_name': 'local_drink',
      },
      {
        'name': 'Bumbu Dapur',
        'description': 'Bumbu dan penyedap masakan',
        'icon_name': 'soup',
      },
      {
        'name': 'Kebutuhan Rumah Tangga',
        'description': 'Produk kebutuhan rumah tangga',
        'icon_name': 'home',
      },
    ];

    for (final category in categories) {
      await db.insert(
        'categories',
        {
          ...category,
          'created_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  // ==========================================
  // SEED PRODUCTS
  // ==========================================

  Future<void> _seedProducts(Database db) async {
    final productCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM products'),
        ) ??
        0;

    if (productCount > 0) return;

    final categories = await db.query('categories');

    final categoryIds = {
      for (final category in categories)
        category['name'] as String: category['id'] as int,
    };

    final now = DateTime.now().toIso8601String();

    final products = [
      {
        'category': 'Beras',
        'name': 'Beras Premium 5 Kg',
        'description': 'Beras premium berkualitas, pulen dan bersih.',
        'price': 75000,
        'stock': 50,
      },
      {
        'category': 'Beras',
        'name': 'Beras Ramos 5 Kg',
        'description': 'Beras Ramos pilihan keluarga.',
        'price': 68000,
        'stock': 40,
      },
      {
        'category': 'Beras',
        'name': 'Beras Pandan Wangi 5 Kg',
        'description': 'Beras dengan aroma pandan alami.',
        'price': 85000,
        'stock': 30,
      },
      {
        'category': 'Minyak Goreng',
        'name': 'Minyak Goreng 1 Liter',
        'description': 'Minyak goreng jernih untuk memasak.',
        'price': 18000,
        'stock': 60,
      },
      {
        'category': 'Minyak Goreng',
        'name': 'Minyak Goreng 2 Liter',
        'description': 'Kemasan ekonomis untuk keluarga.',
        'price': 35000,
        'stock': 45,
      },
      {
        'category': 'Minyak Goreng',
        'name': 'Minyak Goreng Premium 1 L',
        'description': 'Minyak goreng berkualitas premium.',
        'price': 20000,
        'stock': 35,
      },
      {
        'category': 'Gula dan Garam',
        'name': 'Gula Pasir 1 Kg',
        'description': 'Gula pasir putih berkualitas.',
        'price': 17000,
        'stock': 70,
      },
      {
        'category': 'Gula dan Garam',
        'name': 'Gula Merah 500 Gram',
        'description': 'Gula merah untuk kebutuhan dapur.',
        'price': 15000,
        'stock': 30,
      },
      {
        'category': 'Gula dan Garam',
        'name': 'Garam Dapur 500 Gram',
        'description': 'Garam dapur untuk memasak.',
        'price': 5000,
        'stock': 80,
      },
      {
        'category': 'Telur',
        'name': 'Telur Ayam 1 Kg',
        'description': 'Telur ayam segar pilihan.',
        'price': 29000,
        'stock': 50,
      },
      {
        'category': 'Telur',
        'name': 'Telur Ayam Kampung 1 Kg',
        'description': 'Telur ayam kampung berkualitas.',
        'price': 45000,
        'stock': 25,
      },
      {
        'category': 'Tepung',
        'name': 'Tepung Terigu 1 Kg',
        'description': 'Tepung terigu serbaguna.',
        'price': 12000,
        'stock': 60,
      },
      {
        'category': 'Tepung',
        'name': 'Tepung Tapioka 500 Gram',
        'description': 'Tepung tapioka untuk aneka masakan.',
        'price': 8000,
        'stock': 40,
      },
      {
        'category': 'Mie Instan',
        'name': 'Mie Instan Goreng',
        'description': 'Mie instan rasa goreng.',
        'price': 3500,
        'stock': 100,
      },
      {
        'category': 'Mie Instan',
        'name': 'Mie Instan Kuah',
        'description': 'Mie instan dengan kuah gurih.',
        'price': 3500,
        'stock': 100,
      },
      {
        'category': 'Susu dan Minuman',
        'name': 'Susu Kental Manis',
        'description': 'Susu kental manis untuk keluarga.',
        'price': 12000,
        'stock': 40,
      },
      {
        'category': 'Susu dan Minuman',
        'name': 'Susu UHT 1 Liter',
        'description': 'Susu UHT untuk konsumsi sehari-hari.',
        'price': 19000,
        'stock': 35,
      },
      {
        'category': 'Bumbu Dapur',
        'name': 'Kecap Manis 600 ml',
        'description': 'Kecap manis untuk pelengkap masakan.',
        'price': 18000,
        'stock': 30,
      },
      {
        'category': 'Bumbu Dapur',
        'name': 'Penyedap Rasa 250 Gram',
        'description': 'Penyedap rasa untuk berbagai masakan.',
        'price': 9000,
        'stock': 50,
      },
      {
        'category': 'Kebutuhan Rumah Tangga',
        'name': 'Sabun Cuci Piring 750 ml',
        'description': 'Sabun cuci piring untuk rumah tangga.',
        'price': 15000,
        'stock': 35,
      },
    ];

    for (final product in products) {
      final categoryId =
          categoryIds[product['category'] as String];

      if (categoryId == null) continue;

      await db.insert(
        'products',
        {
          'category_id': categoryId,
          'name': product['name'],
          'description': product['description'],
          'price': product['price'],
          'stock': product['stock'],
          'image_path': null,
          'is_active': 1,
          'created_at': now,
          'updated_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  // ==========================================
  // CATEGORY QUERIES
  // ==========================================

  Future<List<Map<String, Object?>>> getCategories() async {
    final db = await database;
    return db.query('categories', orderBy: 'name ASC');
  }

  // ==========================================
  // PRODUCT QUERIES
  // ==========================================

  Future<List<Map<String, Object?>>> getProducts({
    int? categoryId,
    String? keyword,
    bool sortByPrice = false,
  }) async {
    final db = await database;

    final conditions = <String>['is_active = 1'];
    final arguments = <Object?>[];

    if (categoryId != null) {
      conditions.add('category_id = ?');
      arguments.add(categoryId);
    }

    if (keyword != null && keyword.trim().isNotEmpty) {
      conditions.add('name LIKE ?');
      arguments.add('%${keyword.trim()}%');
    }

    return db.query(
      'products',
      where: conditions.join(' AND '),
      whereArgs: arguments,
      orderBy: sortByPrice ? 'price ASC' : 'name ASC',
    );
  }

  Future<Map<String, Object?>?> getProductById(int id) async {
    final db = await database;

    final result = await db.query(
      'products',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return result.first;
  }

  // ==========================================
  // PRODUCT CRUD
  // ==========================================

  Future<int> insertProduct(
    Map<String, Object?> product,
  ) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    return db.insert(
      'products',
      {
        ...product,
        'created_at': now,
        'updated_at': now,
      },
    );
  }

  Future<int> updateProduct(
    int id,
    Map<String, Object?> product,
  ) async {
    final db = await database;

    return db.update(
      'products',
      {
        ...product,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteProduct(int id) async {
    final db = await database;

    return db.delete(
      'products',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ==========================================
  // CART QUERY
  // ==========================================

  Future<List<Map<String, Object?>>> getCartItems(
    int userId,
  ) async {
    final db = await database;

    return db.rawQuery(
      '''
      SELECT
        cart.id AS cart_id,
        cart.user_id,
        cart.product_id,
        cart.quantity,
        products.name,
        products.price,
        products.stock,
        products.image_path,
        (cart.quantity * products.price) AS subtotal
      FROM cart
      INNER JOIN products
        ON cart.product_id = products.id
      WHERE cart.user_id = ?
        AND products.is_active = 1
      ORDER BY cart.created_at DESC
      ''',
      [userId],
    );
  }

  // ==========================================
  // CART OPERATIONS
  // ==========================================

  Future<int> addToCart({
    required int userId,
    required int productId,
    int quantity = 1,
  }) async {
    if (quantity <= 0) {
      throw Exception('Jumlah produk harus lebih dari 0');
    }

    final db = await database;

    return db.transaction<int>((txn) async {
      final products = await txn.query(
        'products',
        columns: ['id', 'stock', 'is_active'],
        where: 'id = ?',
        whereArgs: [productId],
        limit: 1,
      );

      if (products.isEmpty) {
        throw Exception('Produk tidak ditemukan');
      }

      final product = products.first;

      if (product['is_active'] != 1) {
        throw Exception('Produk sedang tidak tersedia');
      }

      final stock = product['stock'] as int;

      final cartItems = await txn.query(
        'cart',
        columns: ['id', 'quantity'],
        where: 'user_id = ? AND product_id = ?',
        whereArgs: [userId, productId],
        limit: 1,
      );

      final currentQuantity = cartItems.isEmpty
          ? 0
          : cartItems.first['quantity'] as int;

      final newQuantity = currentQuantity + quantity;

      if (newQuantity > stock) {
        throw Exception('Stok produk tidak mencukupi');
      }

      if (cartItems.isNotEmpty) {
        final cartId = cartItems.first['id'] as int;

        await txn.update(
          'cart',
          {'quantity': newQuantity},
          where: 'id = ?',
          whereArgs: [cartId],
        );

        return cartId;
      }

      return txn.insert(
        'cart',
        {
          'user_id': userId,
          'product_id': productId,
          'quantity': quantity,
          'created_at': DateTime.now().toIso8601String(),
        },
      );
    });
  }

  Future<int> updateCartQuantity({
    required int cartId,
    required int quantity,
  }) async {
    if (quantity <= 0) {
      throw Exception('Jumlah produk minimal 1');
    }

    final db = await database;

    return db.transaction<int>((txn) async {
      final cartItems = await txn.query(
        'cart',
        columns: ['product_id'],
        where: 'id = ?',
        whereArgs: [cartId],
        limit: 1,
      );

      if (cartItems.isEmpty) {
        throw Exception('Produk tidak ditemukan dalam keranjang');
      }

      final productId = cartItems.first['product_id'] as int;

      final products = await txn.query(
        'products',
        columns: ['stock', 'is_active'],
        where: 'id = ?',
        whereArgs: [productId],
        limit: 1,
      );

      if (products.isEmpty || products.first['is_active'] != 1) {
        throw Exception('Produk sedang tidak tersedia');
      }

      final stock = products.first['stock'] as int;

      if (quantity > stock) {
        throw Exception('Stok produk tidak mencukupi');
      }

      return txn.update(
        'cart',
        {'quantity': quantity},
        where: 'id = ?',
        whereArgs: [cartId],
      );
    });
  }

  Future<int> removeCartItem(int cartId) async {
    final db = await database;

    return db.delete(
      'cart',
      where: 'id = ?',
      whereArgs: [cartId],
    );
  }

  Future<int> clearCart(int userId) async {
    final db = await database;

    return db.delete(
      'cart',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  // ==========================================
  // CHECKOUT TRANSACTION
  // ==========================================

  Future<int> checkout({
    required int userId,
    required String recipientName,
    required String recipientPhone,
    required String shippingAddress,
    required String paymentMethod,
    String? notes,
    int? addressId,
    int shippingCost = 0,
  }) async {
    if (recipientName.trim().isEmpty ||
        recipientPhone.trim().isEmpty ||
        shippingAddress.trim().isEmpty) {
      throw Exception('Data penerima dan alamat wajib diisi');
    }

    if (paymentMethod != 'cod' &&
        paymentMethod != 'bank_transfer') {
      throw Exception('Metode pembayaran tidak valid');
    }

    if (shippingCost < 0) {
      throw Exception('Ongkos kirim tidak valid');
    }

    final db = await database;

    return db.transaction<int>((txn) async {
      final users = await txn.query(
        'users',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [userId],
        limit: 1,
      );

      if (users.isEmpty) {
        throw Exception('Pengguna tidak ditemukan');
      }

      if (addressId != null) {
        final addresses = await txn.query(
          'addresses',
          columns: ['id'],
          where: 'id = ? AND user_id = ?',
          whereArgs: [addressId, userId],
          limit: 1,
        );

        if (addresses.isEmpty) {
          throw Exception('Alamat tidak ditemukan');
        }
      }

      final cartItems = await txn.rawQuery(
        '''
        SELECT
          cart.product_id,
          cart.quantity,
          products.name,
          products.price,
          products.stock,
          products.image_path,
          products.is_active
        FROM cart
        LEFT JOIN products
          ON cart.product_id = products.id
        WHERE cart.user_id = ?
        ''',
        [userId],
      );

      if (cartItems.isEmpty) {
        throw Exception('Keranjang belanja masih kosong');
      }

      var subtotal = 0;

      for (final item in cartItems) {
        if (item['name'] == null ||
            item['price'] == null ||
            item['stock'] == null ||
            item['is_active'] == null) {
          throw Exception('Salah satu produk tidak ditemukan');
        }

        final quantity = item['quantity'] as int;
        final stock = item['stock'] as int;
        final isActive = item['is_active'] as int;

        if (isActive != 1) {
          throw Exception(
            'Produk ${item['name']} sedang tidak tersedia',
          );
        }

        if (quantity > stock) {
          throw Exception(
            'Stok ${item['name']} tidak mencukupi',
          );
        }

        final price = item['price'] as int;
        subtotal += price * quantity;
      }

      final total = subtotal + shippingCost;
      final now = DateTime.now();
      final timestamp = now.toIso8601String();

      final orderNumber =
          'SM-${now.microsecondsSinceEpoch}-$userId';

      final orderId = await txn.insert(
        'orders',
        {
          'order_number': orderNumber,
          'user_id': userId,
          'address_id': addressId,
          'recipient_name': recipientName.trim(),
          'recipient_phone': recipientPhone.trim(),
          'shipping_address': shippingAddress.trim(),
          'notes': notes == null || notes.trim().isEmpty
              ? null
              : notes.trim(),
          'subtotal': subtotal,
          'shipping_cost': shippingCost,
          'total': total,
          'payment_method': paymentMethod,
          'payment_status': 'pending',
          'status': 'pending',
          'created_at': timestamp,
          'updated_at': timestamp,
        },
      );

      for (final item in cartItems) {
        final productId = item['product_id'] as int;
        final quantity = item['quantity'] as int;
        final price = item['price'] as int;

        await txn.insert(
          'order_items',
          {
            'order_id': orderId,
            'product_id': productId,
            'product_name': item['name'],
            'product_image_path': item['image_path'],
            'quantity': quantity,
            'unit_price': price,
            'subtotal': price * quantity,
          },
        );

        final updatedRows = await txn.rawUpdate(
          '''
          UPDATE products
          SET stock = stock - ?,
              updated_at = ?
          WHERE id = ?
            AND is_active = 1
            AND stock >= ?
          ''',
          [quantity, timestamp, productId, quantity],
        );

        if (updatedRows != 1) {
          throw Exception(
            'Gagal memperbarui stok produk ${item['name']}',
          );
        }
      }

      await txn.delete(
        'cart',
        where: 'user_id = ?',
        whereArgs: [userId],
      );

      return orderId;
    });
  }

  // ==========================================
  // ORDER QUERIES
  // ==========================================

  Future<List<Map<String, Object?>>> getOrders(
    int userId,
  ) async {
    final db = await database;

    return db.query(
      'orders',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
  }

  Future<Map<String, Object?>?> getOrderById(
    int orderId,
    int userId,
  ) async {
    final db = await database;

    final result = await db.query(
      'orders',
      where: 'id = ? AND user_id = ?',
      whereArgs: [orderId, userId],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return result.first;
  }

  Future<List<Map<String, Object?>>> getOrderItems(
    int orderId,
  ) async {
    final db = await database;

    return db.query(
      'order_items',
      where: 'order_id = ?',
      whereArgs: [orderId],
      orderBy: 'id ASC',
    );
  }
}