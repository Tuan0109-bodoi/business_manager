import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';

import '../core/app_exception.dart';
import '../core/text_utils.dart';
import '../models/sales_order.dart';
import '../models/stock_transaction.dart';
import '../models/warehouse_item.dart';
import 'database_helper.dart';

/// Nghiệp vụ bán hàng: tạo hóa đơn (tự động trừ kho), hủy hóa đơn (hoàn kho).
class SalesService {
  SalesService({DatabaseHelper? db}) : _db = db ?? DatabaseHelper.instance;

  static const String _orders = 'sales_orders';
  static const String _orderItems = 'sales_order_items';
  static const String _items = 'warehouse_items';
  static const String _txTable = 'stock_transactions';

  final DatabaseHelper _db;

  Future<List<SalesOrder>> getOrders({
    String query = '',
    OrderStatus? status,
    DateTime? from,
    DateTime? to,
    int? limit,
  }) async {
    final db = await _db.database;
    final where = <String>[];
    final args = <Object?>[];
    if (status != null) {
      where.add('o.status = ?');
      args.add(status.value);
    }
    if (from != null) {
      where.add('o.created_at >= ?');
      args.add(from.toIso8601String());
    }
    if (to != null) {
      where.add('o.created_at < ?');
      args.add(to.toIso8601String());
    }
    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final limitClause = limit == null ? '' : 'LIMIT $limit';

    final rows = await db.rawQuery('''
      SELECT o.*,
        (SELECT COUNT(*) FROM $_orderItems i WHERE i.order_id = o.id) AS item_count
      FROM $_orders o
      $whereClause
      ORDER BY o.created_at DESC, o.id DESC
      $limitClause
    ''', args);
    return rows
        .map((row) => SalesOrder.fromMap(row))
        .where((o) => TextUtils.matches(query, [o.code, o.customerName, o.customerPhone]))
        .toList();
  }

  Future<SalesOrder?> getOrder(int id) async {
    final db = await _db.database;
    final rows = await db.query(_orders, where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    final itemRows = await db.query(_orderItems, where: 'order_id = ?', whereArgs: [id], orderBy: 'id');
    return SalesOrder.fromMap(rows.first, items: itemRows.map(SalesOrderItem.fromMap).toList());
  }

  /// Tạo hóa đơn: kiểm tra tồn kho, trừ kho và ghi phiếu xuất trong cùng
  /// một transaction – nếu một bước lỗi thì toàn bộ được hoàn tác.
  Future<SalesOrder> createOrder({
    required String customerName,
    String customerPhone = '',
    String note = '',
    required List<SalesOrderItem> items,
    required String createdBy,
    DateTime? createdAt,
  }) async {
    final lines = _mergeLines(items);
    if (lines.isEmpty) throw const AppException('Hóa đơn phải có ít nhất 1 sản phẩm');
    if (customerName.trim().isEmpty) throw const AppException('Vui lòng nhập tên khách hàng');

    final db = await _db.database;
    final time = createdAt ?? DateTime.now();

    return db.transaction((txn) async {
      for (final line in lines) {
        final rows = await txn.query(_items, where: 'id = ?', whereArgs: [line.itemId], limit: 1);
        if (rows.isEmpty) {
          throw AppException('Sản phẩm "${line.itemName}" không còn tồn tại trong kho');
        }
        final item = WarehouseItem.fromMap(rows.first);
        if (item.quantity < line.quantity) {
          throw AppException('Không đủ hàng: "${item.name}" chỉ còn ${item.quantity} ${item.unit}');
        }
      }

      final code = await _generateCode(txn, time);
      final total = lines.fold<double>(0, (sum, line) => sum + line.subtotal);
      final order = SalesOrder(
        code: code,
        customerName: customerName.trim(),
        customerPhone: customerPhone.trim(),
        note: note.trim(),
        total: total,
        createdAt: time,
        createdBy: createdBy,
      );
      final orderId = await txn.insert(_orders, order.toMap()..remove('id'));

      final savedLines = <SalesOrderItem>[];
      for (final line in lines) {
        final lineId = await txn.insert(_orderItems, line.copyWith(orderId: orderId).toMap()..remove('id'));
        savedLines.add(line.copyWith(id: lineId, orderId: orderId));
        await txn.rawUpdate(
          'UPDATE $_items SET quantity = quantity - ?, updated_at = ? WHERE id = ?',
          [line.quantity, time.toIso8601String(), line.itemId],
        );
        await txn.insert(
          _txTable,
          StockTransaction(
            itemId: line.itemId,
            type: StockTransactionType.stockOut,
            quantity: line.quantity,
            note: 'Bán hàng - $code',
            createdAt: time,
            createdBy: createdBy,
          ).toMap(),
        );
      }
      return order.copyWith(id: orderId, items: savedLines);
    });
  }

  /// Hủy hóa đơn đã hoàn thành và hoàn trả số lượng vào kho.
  Future<void> cancelOrder(int orderId, {required String cancelledBy}) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      final rows = await txn.query(_orders, where: 'id = ?', whereArgs: [orderId], limit: 1);
      if (rows.isEmpty) throw const AppException('Không tìm thấy hóa đơn');
      final order = SalesOrder.fromMap(rows.first);
      if (!order.isCompleted) throw const AppException('Hóa đơn đã được hủy trước đó');

      final now = DateTime.now();
      final itemRows = await txn.query(_orderItems, where: 'order_id = ?', whereArgs: [orderId]);
      for (final line in itemRows.map(SalesOrderItem.fromMap)) {
        final updated = await txn.rawUpdate(
          'UPDATE $_items SET quantity = quantity + ?, updated_at = ? WHERE id = ?',
          [line.quantity, now.toIso8601String(), line.itemId],
        );
        if (updated == 0) continue; // hàng hóa đã bị xóa khỏi kho
        await txn.insert(
          _txTable,
          StockTransaction(
            itemId: line.itemId,
            type: StockTransactionType.stockIn,
            quantity: line.quantity,
            note: 'Hủy hóa đơn ${order.code}',
            createdAt: now,
            createdBy: cancelledBy,
          ).toMap(),
        );
      }
      await txn.update(
        _orders,
        {'status': OrderStatus.cancelled.value},
        where: 'id = ?',
        whereArgs: [orderId],
      );
    });
  }

  /// Chỉ cho phép xóa hóa đơn đã hủy để không làm sai lệch tồn kho.
  Future<void> deleteOrder(int orderId) async {
    final db = await _db.database;
    final rows = await db.query(_orders, columns: ['status'], where: 'id = ?', whereArgs: [orderId]);
    if (rows.isEmpty) throw const AppException('Không tìm thấy hóa đơn');
    if (OrderStatus.fromValue(rows.first['status'] as String?) != OrderStatus.cancelled) {
      throw const AppException('Chỉ có thể xóa hóa đơn đã hủy');
    }
    await db.delete(_orders, where: 'id = ?', whereArgs: [orderId]);
  }

  /// Gộp các dòng trùng sản phẩm và loại dòng có số lượng không hợp lệ.
  List<SalesOrderItem> _mergeLines(List<SalesOrderItem> items) {
    final merged = <int, SalesOrderItem>{};
    for (final line in items) {
      if (line.quantity <= 0) {
        throw AppException('Số lượng của "${line.itemName}" phải lớn hơn 0');
      }
      final existing = merged[line.itemId];
      merged[line.itemId] = existing == null
          ? line
          : existing.copyWith(quantity: existing.quantity + line.quantity);
    }
    return merged.values.toList();
  }

  /// Sinh mã hóa đơn dạng HDyyMMdd-001.
  Future<String> _generateCode(DatabaseExecutor executor, DateTime date) async {
    final prefix = 'HD${DateFormat('yyMMdd').format(date)}-';
    final rows = await executor.query(
      _orders,
      columns: ['code'],
      where: 'code LIKE ?',
      whereArgs: ['$prefix%'],
    );
    var max = 0;
    for (final row in rows) {
      final number = int.tryParse((row['code'] as String).substring(prefix.length)) ?? 0;
      if (number > max) max = number;
    }
    return '$prefix${(max + 1).toString().padLeft(3, '0')}';
  }
}
