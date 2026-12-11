/// Hàng hóa trong kho.
class WarehouseItem {
  const WarehouseItem({
    this.id,
    required this.sku,
    required this.name,
    required this.category,
    required this.unit,
    required this.costPrice,
    required this.salePrice,
    required this.quantity,
    required this.minStock,
    required this.updatedAt,
  });

  final int? id;
  final String sku;
  final String name;
  final String category;
  final String unit;
  final double costPrice;
  final double salePrice;
  final int quantity;
  final int minStock;
  final DateTime updatedAt;

  /// Cảnh báo tồn kho thấp khi số lượng không vượt quá mức tối thiểu.
  bool get isLowStock => quantity <= minStock;

  bool get isOutOfStock => quantity <= 0;

  double get stockValue => quantity * costPrice;

  WarehouseItem copyWith({
    int? id,
    String? sku,
    String? name,
    String? category,
    String? unit,
    double? costPrice,
    double? salePrice,
    int? quantity,
    int? minStock,
    DateTime? updatedAt,
  }) {
    return WarehouseItem(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      category: category ?? this.category,
      unit: unit ?? this.unit,
      costPrice: costPrice ?? this.costPrice,
      salePrice: salePrice ?? this.salePrice,
      quantity: quantity ?? this.quantity,
      minStock: minStock ?? this.minStock,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'sku': sku,
      'name': name,
      'category': category,
      'unit': unit,
      'cost_price': costPrice,
      'sale_price': salePrice,
      'quantity': quantity,
      'min_stock': minStock,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory WarehouseItem.fromMap(Map<String, dynamic> map) {
    return WarehouseItem(
      id: map['id'] as int?,
      sku: map['sku'] as String? ?? '',
      name: map['name'] as String? ?? '',
      category: map['category'] as String? ?? '',
      unit: map['unit'] as String? ?? '',
      costPrice: (map['cost_price'] as num?)?.toDouble() ?? 0,
      salePrice: (map['sale_price'] as num?)?.toDouble() ?? 0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      minStock: (map['min_stock'] as num?)?.toInt() ?? 0,
      updatedAt:
          DateTime.tryParse(map['updated_at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
