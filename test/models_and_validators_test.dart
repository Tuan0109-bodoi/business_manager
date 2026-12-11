import 'package:business_manager/core/formatters.dart';
import 'package:business_manager/core/text_utils.dart';
import 'package:business_manager/core/validators.dart';
import 'package:business_manager/models/employee.dart';
import 'package:business_manager/models/sales_order.dart';
import 'package:business_manager/models/warehouse_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Model toMap/fromMap', () {
    test('Employee giữ nguyên dữ liệu', () {
      final employee = Employee(
        id: 1,
        code: 'NV001',
        fullName: 'Nguyễn Văn An',
        position: 'Giám đốc',
        department: 'Ban giám đốc',
        phone: '0901234567',
        email: 'an@congty.vn',
        salary: 35000000,
        startDate: DateTime(2020, 1, 15),
        isActive: false,
      );
      final copy = Employee.fromMap(employee.toMap());
      expect(copy.code, employee.code);
      expect(copy.fullName, employee.fullName);
      expect(copy.salary, employee.salary);
      expect(copy.startDate, employee.startDate);
      expect(copy.isActive, isFalse);
    });

    test('WarehouseItem cảnh báo tồn thấp', () {
      final item = WarehouseItem(
        sku: 'SP001',
        name: 'Chuột',
        category: 'Phụ kiện',
        unit: 'cái',
        costPrice: 1,
        salePrice: 2,
        quantity: 3,
        minStock: 3,
        updatedAt: DateTime(2026),
      );
      expect(item.isLowStock, isTrue);
      expect(WarehouseItem.fromMap(item.toMap()).quantity, 3);
      expect(item.copyWith(quantity: 4).isLowStock, isFalse);
    });

    test('SalesOrderItem tính thành tiền', () {
      const line = SalesOrderItem(itemId: 1, itemName: 'A', unitPrice: 150000, quantity: 3);
      expect(line.subtotal, 450000);
      expect(OrderStatus.fromValue('cancelled'), OrderStatus.cancelled);
    });
  });

  group('Validators', () {
    test('số điện thoại', () {
      expect(Validators.phone('0901234567'), isNull);
      expect(Validators.phone('+84901234567'), isNull);
      expect(Validators.phone('12345'), isNotNull);
      expect(Validators.phone('', isRequired: false), isNull);
      expect(Validators.phone(''), isNotNull);
    });

    test('email', () {
      expect(Validators.email('a@b.vn'), isNull);
      expect(Validators.email('sai-email'), isNotNull);
      expect(Validators.email(''), isNull);
    });

    test('tiền và số nguyên', () {
      expect(Validators.money('150000', 'Giá'), isNull);
      expect(Validators.money('0', 'Giá'), isNotNull);
      expect(Validators.money('0', 'Giá', allowZero: true), isNull);
      expect(Validators.money('abc', 'Giá'), isNotNull);
      expect(Validators.integer('5', 'SL', min: 1), isNull);
      expect(Validators.integer('0', 'SL', min: 1), isNotNull);
      expect(Validators.integer('1.5', 'SL'), isNotNull);
    });

    test('họ tên và mã', () {
      expect(Validators.personName('Trần Thị Bình'), isNull);
      expect(Validators.personName('Bình 2'), isNotNull);
      expect(Validators.code('NV001', 'Mã'), isNull);
      expect(Validators.code('NV 001', 'Mã'), isNotNull);
    });
  });

  group('Tiện ích', () {
    test('bỏ dấu tiếng Việt khi tìm kiếm', () {
      expect(TextUtils.normalize('Nguyễn Văn Đức'), 'nguyen van duc');
      expect(TextUtils.matches('duc', ['Nguyễn Văn Đức']), isTrue);
      expect(TextUtils.matches('', ['bất kỳ']), isTrue);
      expect(TextUtils.initials('Nguyễn Văn An'), 'VA');
    });

    test('định dạng và đọc số tiền', () {
      expect(Formatters.parseMoney('1.500.000'), 1500000);
      expect(Formatters.parseMoney(''), isNull);
      expect(Formatters.compactCurrency(1500000), '1,5 tr');
    });
  });
}
