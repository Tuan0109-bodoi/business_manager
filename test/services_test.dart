import 'package:business_manager/core/app_exception.dart';
import 'package:business_manager/models/report_summary.dart';
import 'package:business_manager/models/sales_order.dart';
import 'package:business_manager/models/stock_transaction.dart';
import 'package:business_manager/models/warehouse_item.dart';
import 'package:business_manager/services/auth_service.dart';
import 'package:business_manager/services/database_helper.dart';
import 'package:business_manager/services/report_service.dart';
import 'package:business_manager/services/sales_service.dart';
import 'package:business_manager/services/warehouse_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatabaseHelper helper;
  late WarehouseService warehouse;
  late SalesService sales;
  late ReportService reports;

  setUpAll(sqfliteFfiInit);

  setUp(() {
    helper = DatabaseHelper(
      dbFactory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
      seedSampleData: false,
    );
    warehouse = WarehouseService(db: helper);
    sales = SalesService(db: helper);
    reports = ReportService(db: helper);
  });

  tearDown(() => helper.close());

  Future<WarehouseItem> addItem({String sku = 'SP001', int quantity = 10}) {
    return warehouse.insertItem(
      WarehouseItem(
        sku: sku,
        name: 'Chuột không dây $sku',
        category: 'Phụ kiện',
        unit: 'cái',
        costPrice: 100000,
        salePrice: 150000,
        quantity: quantity,
        minStock: 3,
        updatedAt: DateTime.now(),
      ),
      createdBy: 'test',
    );
  }

  SalesOrderItem lineOf(WarehouseItem item, int quantity) => SalesOrderItem(
        itemId: item.id!,
        itemName: item.name,
        unitPrice: item.salePrice,
        quantity: quantity,
      );

  group('Đăng nhập', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('đúng tài khoản thì trả về người dùng và lưu phiên', () async {
      final auth = AuthService(db: helper);
      final user = await auth.login('admin', '123456');
      expect(user, isNotNull);
      expect(user!.role.canManageEmployees, isTrue);

      final restored = await auth.restoreSession();
      expect(restored?.username, 'admin');

      await auth.logout();
      expect(await auth.restoreSession(), isNull);
    });

    test('sai mật khẩu thì trả về null', () async {
      expect(await AuthService(db: helper).login('admin', 'sai-mat-khau'), isNull);
    });
  });

  group('Kho hàng', () {
    test('thêm hàng hóa ghi nhận phiếu nhập tồn đầu kỳ', () async {
      final item = await addItem(quantity: 10);
      final transactions = await warehouse.getTransactions(itemId: item.id);
      expect(transactions, hasLength(1));
      expect(transactions.first.type, StockTransactionType.stockIn);
      expect(transactions.first.quantity, 10);
    });

    test('không cho phép trùng mã SKU', () async {
      await addItem(sku: 'SP001');
      await expectLater(addItem(sku: 'SP001'), throwsA(isA<AppException>()));
    });

    test('xuất kho vượt quá tồn bị từ chối, tồn không đổi', () async {
      final item = await addItem(quantity: 5);
      await expectLater(
        warehouse.recordTransaction(
          itemId: item.id!,
          type: StockTransactionType.stockOut,
          quantity: 6,
          createdBy: 'test',
        ),
        throwsA(isA<AppException>()),
      );
      expect((await warehouse.getItemById(item.id!))!.quantity, 5);
    });

    test('tìm kiếm không phân biệt dấu và lọc hàng sắp hết', () async {
      await addItem(sku: 'SP001', quantity: 2);
      await addItem(sku: 'SP002', quantity: 50);
      expect(await warehouse.getItems(query: 'chuot khong day'), hasLength(2));
      final low = await warehouse.getItems(lowStockOnly: true);
      expect(low.map((e) => e.sku), ['SP001']);
    });
  });

  group('Bán hàng', () {
    test('tạo hóa đơn tự động tính tổng và trừ kho', () async {
      final item = await addItem(quantity: 10);
      final order = await sales.createOrder(
        customerName: 'Khách lẻ',
        items: [lineOf(item, 3)],
        createdBy: 'test',
      );

      expect(order.total, 450000);
      expect(order.code, startsWith('HD'));
      expect((await warehouse.getItemById(item.id!))!.quantity, 7);

      final outs = await warehouse.getTransactions(itemId: item.id, type: StockTransactionType.stockOut);
      expect(outs.single.quantity, 3);
    });

    test('không đủ tồn kho thì không tạo hóa đơn nào', () async {
      final item = await addItem(quantity: 2);
      await expectLater(
        sales.createOrder(customerName: 'Khách lẻ', items: [lineOf(item, 5)], createdBy: 'test'),
        throwsA(isA<AppException>()),
      );
      expect(await sales.getOrders(), isEmpty);
      expect((await warehouse.getItemById(item.id!))!.quantity, 2);
    });

    test('hủy hóa đơn hoàn trả tồn kho', () async {
      final item = await addItem(quantity: 10);
      final order = await sales.createOrder(customerName: 'A', items: [lineOf(item, 4)], createdBy: 'test');

      await sales.cancelOrder(order.id!, cancelledBy: 'test');

      expect((await sales.getOrder(order.id!))!.status, OrderStatus.cancelled);
      expect((await warehouse.getItemById(item.id!))!.quantity, 10);
      await expectLater(sales.cancelOrder(order.id!, cancelledBy: 'test'), throwsA(isA<AppException>()));
    });

    test('chỉ xóa được hóa đơn đã hủy', () async {
      final item = await addItem(quantity: 10);
      final order = await sales.createOrder(customerName: 'A', items: [lineOf(item, 1)], createdBy: 'test');
      await expectLater(sales.deleteOrder(order.id!), throwsA(isA<AppException>()));

      await sales.cancelOrder(order.id!, cancelledBy: 'test');
      await sales.deleteOrder(order.id!);
      expect(await sales.getOrder(order.id!), isNull);
    });
  });

  group('Báo cáo', () {
    test('doanh thu chỉ tính hóa đơn hoàn thành', () async {
      final item = await addItem(quantity: 20);
      await sales.createOrder(customerName: 'A', items: [lineOf(item, 2)], createdBy: 'test');
      final cancelled = await sales.createOrder(customerName: 'B', items: [lineOf(item, 5)], createdBy: 'test');
      await sales.cancelOrder(cancelled.id!, cancelledBy: 'test');

      final report = await reports.getReport(ReportPeriod.last7Days);
      expect(report.summary.totalRevenue, 300000);
      expect(report.summary.orderCount, 1);
      expect(report.summary.itemsSold, 2);
      expect(report.points, hasLength(7));
      expect(report.points.last.revenue, 300000);
      expect(report.topProducts.single.quantity, 2);
    });
  });
}
