class ProductModel {
  final int? id;
  final int categoryId;
  final String name;
  final String? description;
  final int price;
  final int stock;
  final String? imagePath;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ProductModel({
    this.id,
    required this.categoryId,
    required this.name,
    this.description,
    required this.price,
    required this.stock,
    this.imagePath,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  factory ProductModel.fromMap(Map<String, Object?> map) {
    return ProductModel(
      id: map['id'] as int?,
      categoryId: map['category_id'] as int,
      name: map['name'] as String,
      description: map['description'] as String?,
      price: map['price'] as int,
      stock: map['stock'] as int,
      imagePath: map['image_path'] as String?,
      isActive: (map['is_active'] as int) == 1,
      createdAt: map['created_at'] == null
          ? null
          : DateTime.parse(map['created_at'] as String),
      updatedAt: map['updated_at'] == null
          ? null
          : DateTime.parse(map['updated_at'] as String),
    );
  }

  // Data untuk INSERT produk.
  // Timestamp dibuat oleh DatabaseHelper.
  Map<String, Object?> toInsertMap() {
    return {
      'category_id': categoryId,
      'name': name,
      'description': description,
      'price': price,
      'stock': stock,
      'image_path': imagePath,
      'is_active': isActive ? 1 : 0,
    };
  }

  // Data untuk UPDATE produk.
  Map<String, Object?> toUpdateMap() {
    return toInsertMap();
  }

  ProductModel copyWith({
    int? id,
    int? categoryId,
    String? name,
    String? description,
    int? price,
    int? stock,
    String? imagePath,
    bool? isActive,
  }) {
    return ProductModel(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      imagePath: imagePath ?? this.imagePath,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
