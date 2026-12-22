class AddressModel {
  final int? id;
  final int userId;
  final String label;
  final String recipientName;
  final String phone;
  final String fullAddress;
  final bool isDefault;
  final DateTime? createdAt;

  const AddressModel({
    this.id,
    required this.userId,
    required this.label,
    required this.recipientName,
    required this.phone,
    required this.fullAddress,
    this.isDefault = false,
    this.createdAt,
  });

  factory AddressModel.fromMap(Map<String, Object?> map) {
    return AddressModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      label: map['label'] as String,
      recipientName: map['recipient_name'] as String,
      phone: map['phone'] as String,
      fullAddress: map['full_address'] as String,
      isDefault: (map['is_default'] as int) == 1,
      createdAt: map['created_at'] == null
          ? null
          : DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'user_id': userId,
      'label': label,
      'recipient_name': recipientName,
      'phone': phone,
      'full_address': fullAddress,
      'is_default': isDefault ? 1 : 0,
      'created_at':
          createdAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
    };
  }
}
