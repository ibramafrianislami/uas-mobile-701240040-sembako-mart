class CategoryModel {
  final int? id;
  final String name;
  final String? description;
  final String? iconName;
  final DateTime? createdAt;

  const CategoryModel({
    this.id,
    required this.name,
    this.description,
    this.iconName,
    this.createdAt,
  });

  factory CategoryModel.fromMap(Map<String, Object?> map) {
    return CategoryModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      description: map['description'] as String?,
      iconName: map['icon_name'] as String?,
      createdAt: map['created_at'] == null
          ? null
          : DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'icon_name': iconName,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}
