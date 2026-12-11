enum OrderStatus {
  completed('completed', 'Hoàn thành'),
  cancelled('cancelled', 'Đã hủy');

  const OrderStatus(this.value, this.label);

  final String value;
  final String label;

  static OrderStatus fromValue(String? value) =>
      value == cancelled.value ? cancelled : completed;
}

/// Một dòng sản phẩm trong hóa đơn (lưu lại tên & giá tại thời điểm bán).
class SalesOrderItem {
  const SalesOrderItem({
    this.id,
    this.orderId,
    required this.itemId,
    required this.itemName,
    required this.unitPrice,
    required this.quantity,
  });

  final int? id;
  final int? orderId;
  final int itemId;
  final String itemName;
  final double unitPrice;
  final int quantity;

  double get subtotal => unitPrice * quantity;

  SalesOrderItem copyWith({int? id, int? orderId, int? quantity}) {
    return SalesOrderItem(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      itemId: itemId,
      itemName: itemName,
      unitPrice: unitPrice,
      quantity: quantity ?? this.quantity,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (orderId != null) 'order_id': orderId,
      'item_id': itemId,
      'item_name': itemName,
      'unit_price': unitPrice,
      'quantity': quantity,
    };
  }

  factory SalesOrderItem.fromMap(Map<String, dynamic> map) {
    return SalesOrderItem(
      id: map['id'] as int?,
      orderId: map['order_id'] as int?,
      itemId: map['item_id'] as int? ?? 0,
      itemName: map['item_name'] as String? ?? '',
      unitPrice: (map['unit_price'] as num?)?.toDouble() ?? 0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Hóa đơn bán hàng.
class SalesOrder {
  const SalesOrder({
    this.id,
    required this.code,
    required this.customerName,
    this.customerPhone = '',
    this.note = '',
    this.status = OrderStatus.completed,
    required this.total,
    required this.createdAt,
    this.createdBy = '',
    this.items = const [],
    int? lineCount,
  }) : _lineCount = lineCount;

  final int? id;
  final String code;
  final String customerName;
  final String customerPhone;
  final String note;
  final OrderStatus status;
  final double total;
  final DateTime createdAt;
  final String createdBy;
  final List<SalesOrderItem> items;
  final int? _lineCount;

  /// Số dòng sản phẩm (dùng được cả khi danh sách chưa tải chi tiết items).
  int get lineCount => items.isNotEmpty ? items.length : (_lineCount ?? 0);

  bool get isCompleted => status == OrderStatus.completed;

  SalesOrder copyWith({int? id, String? code, OrderStatus? status, List<SalesOrderItem>? items}) {
    return SalesOrder(
      id: id ?? this.id,
      code: code ?? this.code,
      customerName: customerName,
      customerPhone: customerPhone,
      note: note,
      status: status ?? this.status,
      total: total,
      createdAt: createdAt,
      createdBy: createdBy,
      items: items ?? this.items,
      lineCount: _lineCount,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'code': code,
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'note': note,
      'status': status.value,
      'total': total,
      'created_at': createdAt.toIso8601String(),
      'created_by': createdBy,
    };
  }

  factory SalesOrder.fromMap(
    Map<String, dynamic> map, {
    List<SalesOrderItem> items = const [],
  }) {
    return SalesOrder(
      id: map['id'] as int?,
      code: map['code'] as String? ?? '',
      customerName: map['customer_name'] as String? ?? '',
      customerPhone: map['customer_phone'] as String? ?? '',
      note: map['note'] as String? ?? '',
      status: OrderStatus.fromValue(map['status'] as String?),
      total: (map['total'] as num?)?.toDouble() ?? 0,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
      createdBy: map['created_by'] as String? ?? '',
      items: items,
      lineCount: (map['item_count'] as num?)?.toInt(),
    );
  }
}
