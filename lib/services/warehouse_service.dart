import 'package:sqflite/sqflite.dart';

import '../core/app_exception.dart';
import '../core/text_utils.dart';
import '../models/stock_transaction.dart';
import '../models/warehouse_item.dart';
import 'database_helper.dart';

/// Nghiệp vụ kho: CRUD hàng hóa, nhập/xuất kho, cảnh báo tồn kho thấp.
class WarehouseService {
  WarehouseService({DatabaseHelper? db}) : _db = db ?? DatabaseHelper.instance;

  static const String _table = 'warehouse_items';
  static const String _txTable = 'stock_transactions';

  final DatabaseHelper _db;

  Future<List<WarehouseItem>> getItems({
    String query = '',
    String? category,
    bool lowStockOnly = false,
  }) async {
    final db = await _db.database;
    final where = <String>[];
    final args = <Object?>[];
    if (category != null) {
      where.add('category = ?');
      args.add(category);
    }
    if (lowStockOnly) where.add('quantity <= min_stock');

    final rows = await db.query(
      _table,
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'name COLLATE NOCASE',
    );
    return rows
        .map(WarehouseItem.fromMap)
        .where((item) => TextUtils.matches(query, [item.name, item.sku, item.category]))
        .toList();
  }

  Future<WarehouseItem?> getItemById(int id) async {
    final db = await _db.database;
    return _findById(db, id);
  }

  Future<List<WarehouseItem>> getLowStockItems() => getItems(lowStockOnly: true);

  Future<List<String>> getCategories() async {
    final db = await _db.database;
    final rows = await db.rawQuery('SELECT DISTINCT category FROM $_table ORDER BY category');
    return rows.map((r) => r['category'] as String).toList();
  }

  /// Thêm hàng hóa mới; nếu có tồn đầu kỳ thì ghi nhận một phiếu nhập kho.
  Future<WarehouseItem> insertItem(WarehouseItem item, {required String createdBy}) async {
    final db = await _db.database;
    try {
      return await db.transaction((txn) async {
        await _ensureUniqueSku(txn, item.sku);
        final now = DateTime.now();
        final id = await txn.insert(_table, item.copyWith(updatedAt: now).toMap()..remove('id'));
        if (item.quantity > 0) {
          await txn.insert(
            _txTable,
            StockTransaction(
              itemId: id,
              type: StockTransactionType.stockIn,
              quantity: item.quantity,
              note: 'Tồn đầu kỳ',
              createdAt: now,
              createdBy: createdBy,
            ).toMap(),
          );
        }
        return item.copyWith(id: id, updatedAt: now);
      });
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw AppException('Mã hàng "${item.sku}" đã tồn tại');
      }
      rethrow;
    }
  }

  /// Cập nhật thông tin hàng hóa. Số lượng tồn chỉ thay đổi qua nhập/xuất kho.
  Future<void> updateItem(WarehouseItem item) async {
    final id = item.id;
    if (id == null) throw const AppException('Hàng hóa chưa được lưu');
    final db = await _db.database;
    await _ensureUniqueSku(db, item.sku, excludeId: id);
    final values = item.copyWith(updatedAt: DateTime.now()).toMap()
      ..remove('id')
      ..remove('quantity');
    final count = await db.update(_table, values, where: 'id = ?', whereArgs: [id]);
    if (count == 0) throw const AppException('Không tìm thấy hàng hóa để cập nhật');
  }

  Future<void> deleteItem(int id) async {
    final db = await _db.database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  /// Ghi nhận nhập/xuất kho và cập nhật số lượng tồn trong cùng một transaction.
  Future<WarehouseItem> recordTransaction({
    required int itemId,
    required StockTransactionType type,
    required int quantity,
    String note = '',
    required String createdBy,
  }) async {
    if (quantity <= 0) throw const AppException('Số lượng phải lớn hơn 0');
    final db = await _db.database;
    return db.transaction((txn) async {
      final item = await _findById(txn, itemId);
      if (item == null) throw const AppException('Không tìm thấy hàng hóa');

      final newQuantity = type == StockTransactionType.stockIn
          ? item.quantity + quantity
          : item.quantity - quantity;
      if (newQuantity < 0) {
        throw AppException(
          'Không đủ tồn kho: "${item.name}" chỉ còn ${item.quantity} ${item.unit}',
        );
      }

      final now = DateTime.now();
      await txn.update(
        _table,
        {'quantity': newQuantity, 'updated_at': now.toIso8601String()},
        where: 'id = ?',
        whereArgs: [itemId],
      );
      await txn.insert(
        _txTable,
        StockTransaction(
          itemId: itemId,
          type: type,
          quantity: quantity,
          note: note.trim(),
          createdAt: now,
          createdBy: createdBy,
        ).toMap(),
      );
      return item.copyWith(quantity: newQuantity, updatedAt: now);
    });
  }

  Future<List<StockTransaction>> getTransactions({
    int? itemId,
    StockTransactionType? type,
    String query = '',
    int limit = 500,
  }) async {
    final db = await _db.database;
    final where = <String>[];
    final args = <Object?>[];
    if (itemId != null) {
      where.add('t.item_id = ?');
      args.add(itemId);
    }
    if (type != null) {
      where.add('t.type = ?');
      args.add(type.value);
    }
    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT t.*, w.name AS item_name, w.unit AS item_unit
      FROM $_txTable t
      LEFT JOIN $_table w ON w.id = t.item_id
      $whereClause
      ORDER BY t.created_at DESC, t.id DESC
      LIMIT ?
    ''', [...args, limit]);
    return rows
        .map(StockTransaction.fromMap)
        .where((t) => TextUtils.matches(query, [t.itemName, t.note, t.createdBy]))
        .toList();
  }

  Future<WarehouseItem?> _findById(DatabaseExecutor executor, int id) async {
    final rows = await executor.query(_table, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : WarehouseItem.fromMap(rows.first);
  }

  Future<void> _ensureUniqueSku(DatabaseExecutor executor, String sku, {int? excludeId}) async {
    final rows = await executor.query(
      _table,
      columns: ['id'],
      where: excludeId == null ? 'sku = ?' : 'sku = ? AND id != ?',
      whereArgs: excludeId == null ? [sku] : [sku, excludeId],
      limit: 1,
    );
    if (rows.isNotEmpty) throw AppException('Mã hàng "$sku" đã tồn tại');
  }
}
