import 'package:sqflite/sqflite.dart';

import '../core/app_exception.dart';
import '../core/text_utils.dart';
import '../models/employee.dart';
import 'database_helper.dart';

class EmployeeService {
  EmployeeService({DatabaseHelper? db}) : _db = db ?? DatabaseHelper.instance;

  static const String _table = 'employees';

  final DatabaseHelper _db;

  /// Lấy danh sách nhân viên, lọc theo phòng ban/trạng thái và tìm kiếm
  /// không dấu theo tên, mã, SĐT, email, chức vụ.
  Future<List<Employee>> getEmployees({
    String query = '',
    String? department,
    bool activeOnly = false,
  }) async {
    final db = await _db.database;
    final where = <String>[];
    final args = <Object?>[];
    if (department != null) {
      where.add('department = ?');
      args.add(department);
    }
    if (activeOnly) where.add('is_active = 1');

    final rows = await db.query(
      _table,
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'code',
    );
    return rows
        .map(Employee.fromMap)
        .where((e) => TextUtils.matches(query, [e.fullName, e.code, e.phone, e.email, e.position]))
        .toList();
  }

  Future<List<String>> getDepartments() async {
    final db = await _db.database;
    final rows = await db.rawQuery('SELECT DISTINCT department FROM $_table ORDER BY department');
    return rows.map((r) => r['department'] as String).toList();
  }

  Future<int> countActive() async {
    final db = await _db.database;
    final rows = await db.rawQuery('SELECT COUNT(*) FROM $_table WHERE is_active = 1');
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  /// Gợi ý mã nhân viên tiếp theo, ví dụ "NV009".
  Future<String> suggestNextCode() async {
    final db = await _db.database;
    final rows = await db.query(_table, columns: ['code'], where: 'code LIKE ?', whereArgs: ['NV%']);
    var max = 0;
    for (final row in rows) {
      final number = int.tryParse((row['code'] as String).substring(2)) ?? 0;
      if (number > max) max = number;
    }
    return 'NV${(max + 1).toString().padLeft(3, '0')}';
  }

  Future<Employee> insertEmployee(Employee employee) async {
    final db = await _db.database;
    await _ensureUniqueCode(db, employee.code);
    try {
      final id = await db.insert(_table, employee.toMap()..remove('id'));
      return employee.copyWith(id: id);
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw AppException('Mã nhân viên "${employee.code}" đã tồn tại');
      }
      rethrow;
    }
  }

  Future<void> updateEmployee(Employee employee) async {
    final id = employee.id;
    if (id == null) throw const AppException('Nhân viên chưa được lưu');
    final db = await _db.database;
    await _ensureUniqueCode(db, employee.code, excludeId: id);
    final count = await db.update(
      _table,
      employee.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [id],
    );
    if (count == 0) throw const AppException('Không tìm thấy nhân viên để cập nhật');
  }

  Future<void> deleteEmployee(int id) async {
    final db = await _db.database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> _ensureUniqueCode(Database db, String code, {int? excludeId}) async {
    final rows = await db.query(
      _table,
      columns: ['id'],
      where: excludeId == null ? 'code = ?' : 'code = ? AND id != ?',
      whereArgs: excludeId == null ? [code] : [code, excludeId],
      limit: 1,
    );
    if (rows.isNotEmpty) throw AppException('Mã nhân viên "$code" đã tồn tại');
  }
}
