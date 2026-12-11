import 'dart:math';

import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';

/// Dữ liệu mẫu được tạo ở lần chạy đầu tiên để demo (nhân viên, hàng hóa,
/// ~2 tháng hóa đơn bán hàng). Tồn kho cuối cùng luôn khớp với lịch sử
/// nhập/xuất.
class SampleData {
  SampleData._();

  static Future<void> seed(Database db) async {
    await _seedEmployees(db);
    await _seedInventoryAndSales(db);
  }

  static Future<void> _seedEmployees(Database db) async {
    const employees = [
      ('NV001', 'Nguyễn Văn An', 'Giám đốc', 'Ban giám đốc', '0901234567', 'an.nguyen@congty.vn', 35000000, '2019-03-01', true),
      ('NV002', 'Trần Thị Bình', 'Kế toán trưởng', 'Kế toán', '0912345678', 'binh.tran@congty.vn', 22000000, '2019-06-15', true),
      ('NV003', 'Lê Hoàng Cường', 'Thủ kho', 'Kho vận', '0987654321', 'cuong.le@congty.vn', 14000000, '2020-01-10', true),
      ('NV004', 'Phạm Minh Dũng', 'Nhân viên kho', 'Kho vận', '0978123456', 'dung.pham@congty.vn', 9500000, '2021-08-02', true),
      ('NV005', 'Hoàng Thu Hà', 'Nhân viên bán hàng', 'Kinh doanh', '0934567890', 'ha.hoang@congty.vn', 10500000, '2021-11-20', true),
      ('NV006', 'Vũ Đức Huy', 'Trưởng phòng kinh doanh', 'Kinh doanh', '0945678901', 'huy.vu@congty.vn', 24000000, '2020-05-05', true),
      ('NV007', 'Đặng Ngọc Lan', 'Chuyên viên nhân sự', 'Nhân sự', '0356789012', 'lan.dang@congty.vn', 13000000, '2022-02-14', true),
      ('NV008', 'Bùi Quang Minh', 'Nhân viên bán hàng', 'Kinh doanh', '0367890123', 'minh.bui@congty.vn', 10000000, '2022-09-01', false),
    ];
    for (final (code, name, position, department, phone, email, salary, start, active) in employees) {
      await db.insert('employees', {
        'code': code,
        'full_name': name,
        'position': position,
        'department': department,
        'phone': phone,
        'email': email,
        'salary': salary,
        'start_date': DateTime.parse(start).toIso8601String(),
        'is_active': active ? 1 : 0,
      });
    }
  }

  static Future<void> _seedInventoryAndSales(Database db) async {
    // sku, tên, danh mục, đơn vị, giá nhập, giá bán, tồn đầu kỳ, tồn tối thiểu
    const products = [
      ('SP001', 'Laptop Dell Inspiron 15', 'Máy tính', 'cái', 14500000, 16990000, 34, 5),
      ('SP002', 'Laptop HP Pavilion 14', 'Máy tính', 'cái', 13200000, 15490000, 28, 5),
      ('SP003', 'Chuột Logitech M331', 'Phụ kiện', 'cái', 250000, 349000, 60, 15),
      ('SP004', 'Bàn phím cơ Akko 3087', 'Phụ kiện', 'cái', 950000, 1290000, 32, 8),
      ('SP005', 'Màn hình LG 24 inch', 'Màn hình', 'cái', 2600000, 3190000, 30, 5),
      ('SP006', 'Màn hình Samsung 27 inch', 'Màn hình', 'cái', 4100000, 4890000, 16, 4),
      ('SP007', 'Tai nghe Sony WH-CH520', 'Âm thanh', 'cái', 900000, 1190000, 30, 6),
      ('SP008', 'Loa Bluetooth JBL Go 3', 'Âm thanh', 'cái', 700000, 990000, 18, 5),
      ('SP009', 'Giấy in A4 Double A', 'Văn phòng phẩm', 'ram', 62000, 85000, 220, 40),
      ('SP010', 'Mực in HP 12A', 'Văn phòng phẩm', 'hộp', 1250000, 1590000, 16, 5),
      ('SP011', 'USB Kingston 64GB', 'Phụ kiện', 'cái', 110000, 159000, 50, 20),
      ('SP012', 'Ổ cứng SSD Samsung 500GB', 'Linh kiện', 'cái', 1150000, 1450000, 26, 6),
    ];
    const customers = [
      'Công ty TNHH Minh Phát',
      'Anh Tuấn',
      'Chị Hoa',
      'Trường THCS Lê Lợi',
      'Khách lẻ',
      'Công ty CP Sao Việt',
      'Anh Khoa',
      'Văn phòng luật Hòa Bình',
      'Chị Mai',
    ];
    const phones = ['0903111222', '0918222333', '', '0389444555', '', '0977555666', '0866777888', '', '0399888777'];

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final openingDate = today.subtract(const Duration(days: 75));
    final codeDate = DateFormat('yyMMdd');

    final ids = <int>[];
    final stock = <int, int>{};
    for (final (sku, name, category, unit, cost, sale, initial, minStock) in products) {
      final id = await db.insert('warehouse_items', {
        'sku': sku,
        'name': name,
        'category': category,
        'unit': unit,
        'cost_price': cost,
        'sale_price': sale,
        'quantity': initial,
        'min_stock': minStock,
        'updated_at': now.toIso8601String(),
      });
      ids.add(id);
      stock[id] = initial;
      await _insertTransaction(db, id, 'in', initial, 'Tồn đầu kỳ', openingDate, 'thukho');
    }

    final random = Random(2026);
    for (var daysAgo = 60; daysAgo >= 0; daysAgo--) {
      final day = DateTime(today.year, today.month, today.day - daysAgo);
      final orderCount = random.nextInt(4); // 0–3 hóa đơn mỗi ngày
      var sequence = 0;

      for (var n = 0; n < orderCount; n++) {
        var createdAt = day.add(Duration(hours: 8 + random.nextInt(10), minutes: random.nextInt(60)));
        if (createdAt.isAfter(now)) {
          createdAt = now.subtract(Duration(minutes: 20 * (n + 1)));
        }

        final lines = <Map<String, Object?>>[];
        final usedIds = <int>{};
        var total = 0.0;
        final lineCount = 1 + random.nextInt(3);
        for (var l = 0; l < lineCount; l++) {
          final index = random.nextInt(products.length);
          final id = ids[index];
          final product = products[index];
          if (!usedIds.add(id)) continue;
          final quantity = product.$4 == 'ram' ? 2 + random.nextInt(8) : 1 + random.nextInt(2);
          if (stock[id]! < quantity) continue;
          stock[id] = stock[id]! - quantity;
          lines.add({
            'item_id': id,
            'item_name': product.$2,
            'unit_price': product.$6,
            'quantity': quantity,
          });
          total += product.$6 * quantity;
        }
        if (lines.isEmpty) continue;

        sequence++;
        final code = 'HD${codeDate.format(day)}-${sequence.toString().padLeft(3, '0')}';
        final customerIndex = random.nextInt(customers.length);
        final cancelled = random.nextInt(14) == 0;

        final orderId = await db.insert('sales_orders', {
          'code': code,
          'customer_name': customers[customerIndex],
          'customer_phone': phones[customerIndex],
          'note': '',
          'status': cancelled ? 'cancelled' : 'completed',
          'total': total,
          'created_at': createdAt.toIso8601String(),
          'created_by': 'banhang',
        });

        for (final line in lines) {
          final itemId = line['item_id'] as int;
          final quantity = line['quantity'] as int;
          await db.insert('sales_order_items', {...line, 'order_id': orderId});
          await _insertTransaction(db, itemId, 'out', quantity, 'Bán hàng - $code', createdAt, 'banhang');
          if (cancelled) {
            stock[itemId] = stock[itemId]! + quantity;
            await _insertTransaction(db, itemId, 'in', quantity, 'Hủy hóa đơn $code',
                createdAt.add(const Duration(minutes: 30)), 'admin');
          }
        }
      }
    }

    for (final id in ids) {
      await db.update('warehouse_items', {'quantity': stock[id]}, where: 'id = ?', whereArgs: [id]);
    }
  }

  static Future<void> _insertTransaction(
    Database db,
    int itemId,
    String type,
    int quantity,
    String note,
    DateTime createdAt,
    String createdBy,
  ) {
    return db.insert('stock_transactions', {
      'item_id': itemId,
      'type': type,
      'quantity': quantity,
      'note': note,
      'created_at': createdAt.toIso8601String(),
      'created_by': createdBy,
    });
  }
}
