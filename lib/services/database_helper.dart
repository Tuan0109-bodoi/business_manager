import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../core/security.dart';
import '../models/app_user.dart';
import 'sample_data.dart';

/// Quản lý kết nối SQLite: tạo bảng, dữ liệu mẫu và cung cấp [Database].
class DatabaseHelper {
  DatabaseHelper({
    DatabaseFactory? dbFactory,
    String? path,
    this.seedSampleData = true,
  })  : _dbFactory = dbFactory,
        _path = path;

  /// Instance dùng chung cho toàn ứng dụng.
  static final DatabaseHelper instance = DatabaseHelper();

  static const int _version = 1;
  static const String _fileName = 'business_manager.db';

  final DatabaseFactory? _dbFactory;
  final String? _path;
  final bool seedSampleData;

  Future<Database>? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null) return existing;

    final opening = _open();
    _database = opening;
    try {
      return await opening;
    } catch (_) {
      _database = null; // cho phép thử mở lại ở lần gọi sau
      rethrow;
    }
  }

  Future<void> close() async {
    final opening = _database;
    _database = null;
    if (opening != null) {
      await (await opening).close();
    }
  }

  Future<Database> _open() async {
    final factory = _dbFactory ?? databaseFactory;
    final path = _path ?? p.join(await factory.getDatabasesPath(), _fileName);
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _version,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _onCreate,
        singleInstance: path != inMemoryDatabasePath,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        full_name TEXT NOT NULL,
        role TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE employees (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        full_name TEXT NOT NULL,
        position TEXT NOT NULL,
        department TEXT NOT NULL,
        phone TEXT NOT NULL,
        email TEXT NOT NULL DEFAULT '',
        salary REAL NOT NULL DEFAULT 0,
        start_date TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');
    await db.execute('''
      CREATE TABLE warehouse_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sku TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        unit TEXT NOT NULL,
        cost_price REAL NOT NULL DEFAULT 0,
        sale_price REAL NOT NULL DEFAULT 0,
        quantity INTEGER NOT NULL DEFAULT 0 CHECK (quantity >= 0),
        min_stock INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE stock_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_id INTEGER NOT NULL REFERENCES warehouse_items(id) ON DELETE CASCADE,
        type TEXT NOT NULL CHECK (type IN ('in', 'out')),
        quantity INTEGER NOT NULL CHECK (quantity > 0),
        note TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        created_by TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE TABLE sales_orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        customer_name TEXT NOT NULL,
        customer_phone TEXT NOT NULL DEFAULT '',
        note TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL,
        total REAL NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        created_by TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE TABLE sales_order_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL REFERENCES sales_orders(id) ON DELETE CASCADE,
        item_id INTEGER NOT NULL,
        item_name TEXT NOT NULL,
        unit_price REAL NOT NULL,
        quantity INTEGER NOT NULL CHECK (quantity > 0)
      )
    ''');
    await db.execute('CREATE INDEX idx_orders_created_at ON sales_orders(created_at)');
    await db.execute('CREATE INDEX idx_stock_tx_item ON stock_transactions(item_id)');
    await db.execute('CREATE INDEX idx_order_items_order ON sales_order_items(order_id)');

    await _seedUsers(db);
    if (seedSampleData) {
      await SampleData.seed(db);
    }
  }

  Future<void> _seedUsers(Database db) async {
    const users = [
      ('admin', 'Quản trị hệ thống', UserRole.admin),
      ('thukho', 'Lê Hoàng Cường', UserRole.warehouse),
      ('banhang', 'Hoàng Thu Hà', UserRole.sales),
    ];
    for (final (username, fullName, role) in users) {
      await db.insert('users', {
        'username': username,
        'password_hash': hashPassword('123456'),
        'full_name': fullName,
        'role': role.value,
      });
    }
  }
}
