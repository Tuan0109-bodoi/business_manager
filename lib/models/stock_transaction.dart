enum StockTransactionType {
  stockIn('in', 'Nhập kho'),
  stockOut('out', 'Xuất kho');

  const StockTransactionType(this.value, this.label);

  final String value;
  final String label;

  static StockTransactionType fromValue(String? value) =>
      value == stockOut.value ? stockOut : stockIn;
}

/// Một lần nhập hoặc xuất kho.
class StockTransaction {
  const StockTransaction({
    this.id,
    required this.itemId,
    this.itemName,
    this.itemUnit,
    required this.type,
    required this.quantity,
    this.note = '',
    required this.createdAt,
    this.createdBy = '',
  });

  final int? id;
  final int itemId;

  /// Tên & đơn vị hàng hóa, có được khi JOIN với bảng warehouse_items.
  final String? itemName;
  final String? itemUnit;

  final StockTransactionType type;
  final int quantity;
  final String note;
  final DateTime createdAt;
  final String createdBy;

  bool get isStockIn => type == StockTransactionType.stockIn;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'item_id': itemId,
      'type': type.value,
      'quantity': quantity,
      'note': note,
      'created_at': createdAt.toIso8601String(),
      'created_by': createdBy,
    };
  }

  factory StockTransaction.fromMap(Map<String, dynamic> map) {
    return StockTransaction(
      id: map['id'] as int?,
      itemId: map['item_id'] as int? ?? 0,
      itemName: map['item_name'] as String?,
      itemUnit: map['item_unit'] as String?,
      type: StockTransactionType.fromValue(map['type'] as String?),
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      note: map['note'] as String? ?? '',
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
      createdBy: map['created_by'] as String? ?? '',
    );
  }
}
