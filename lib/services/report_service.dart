import 'package:intl/intl.dart';

import '../models/report_summary.dart';
import '../models/sales_order.dart';
import 'database_helper.dart';
import 'employee_service.dart';
import 'sales_service.dart';
import 'warehouse_service.dart';

/// Thống kê doanh thu theo ngày/tháng và dữ liệu màn hình Tổng quan.
/// Chỉ tính các hóa đơn ở trạng thái "Hoàn thành".
class ReportService {
  ReportService({DatabaseHelper? db}) : _db = db ?? DatabaseHelper.instance;

  final DatabaseHelper _db;

  static final DateFormat _dayKey = DateFormat('yyyy-MM-dd');
  static final DateFormat _monthKey = DateFormat('yyyy-MM');
  static final DateFormat _dayLabel = DateFormat('dd/MM');
  static final DateFormat _monthLabel = DateFormat('MM/yy');

  static DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<ReportSummary> getSummary(DateTime from, DateTime to) async {
    final db = await _db.database;
    final args = [OrderStatus.completed.value, from.toIso8601String(), to.toIso8601String()];
    final orderRows = await db.rawQuery('''
      SELECT COUNT(*) AS cnt, COALESCE(SUM(total), 0) AS revenue
      FROM sales_orders
      WHERE status = ? AND created_at >= ? AND created_at < ?
    ''', args);
    final itemRows = await db.rawQuery('''
      SELECT COALESCE(SUM(i.quantity), 0) AS qty
      FROM sales_order_items i JOIN sales_orders o ON o.id = i.order_id
      WHERE o.status = ? AND o.created_at >= ? AND o.created_at < ?
    ''', args);
    return ReportSummary(
      from: from,
      to: to,
      totalRevenue: (orderRows.first['revenue'] as num).toDouble(),
      orderCount: (orderRows.first['cnt'] as num).toInt(),
      itemsSold: (itemRows.first['qty'] as num).toInt(),
    );
  }

  /// Doanh thu từng ngày, bắt đầu từ [fromDay], gồm cả những ngày bằng 0.
  Future<List<RevenuePoint>> revenueByDay(DateTime fromDay, int days) async {
    final start = _startOfDay(fromDay);
    final end = DateTime(start.year, start.month, start.day + days);
    final grouped = await _groupRevenue(start, end, 10);
    return [
      for (var i = 0; i < days; i++)
        _point(DateTime(start.year, start.month, start.day + i), grouped, _dayKey, _dayLabel),
    ];
  }

  /// Doanh thu từng tháng, bắt đầu từ tháng chứa [fromMonth].
  Future<List<RevenuePoint>> revenueByMonth(DateTime fromMonth, int months) async {
    final start = DateTime(fromMonth.year, fromMonth.month);
    final end = DateTime(start.year, start.month + months);
    final grouped = await _groupRevenue(start, end, 7);
    return [
      for (var i = 0; i < months; i++)
        _point(DateTime(start.year, start.month + i), grouped, _monthKey, _monthLabel),
    ];
  }

  Future<List<TopProduct>> topProducts(DateTime from, DateTime to, {int limit = 5}) async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT i.item_name AS name, SUM(i.quantity) AS qty, SUM(i.quantity * i.unit_price) AS revenue
      FROM sales_order_items i JOIN sales_orders o ON o.id = i.order_id
      WHERE o.status = ? AND o.created_at >= ? AND o.created_at < ?
      GROUP BY i.item_id, i.item_name
      ORDER BY revenue DESC
      LIMIT ?
    ''', [OrderStatus.completed.value, from.toIso8601String(), to.toIso8601String(), limit]);
    return rows
        .map((r) => TopProduct(
              itemName: r['name'] as String,
              quantity: (r['qty'] as num).toInt(),
              revenue: (r['revenue'] as num).toDouble(),
            ))
        .toList();
  }

  Future<ReportData> getReport(ReportPeriod period, {DateTime? now}) async {
    final today = _startOfDay(now ?? DateTime.now());
    final tomorrow = DateTime(today.year, today.month, today.day + 1);

    final DateTime from;
    final List<RevenuePoint> points;
    switch (period) {
      case ReportPeriod.last7Days:
        from = DateTime(today.year, today.month, today.day - 6);
        points = await revenueByDay(from, 7);
      case ReportPeriod.last30Days:
        from = DateTime(today.year, today.month, today.day - 29);
        points = await revenueByDay(from, 30);
      case ReportPeriod.last12Months:
        from = DateTime(today.year, today.month - 11);
        points = await revenueByMonth(from, 12);
    }

    return ReportData(
      period: period,
      summary: await getSummary(from, tomorrow),
      points: points,
      topProducts: await topProducts(from, tomorrow),
    );
  }

  Future<DashboardData> getDashboard({DateTime? now}) async {
    final current = now ?? DateTime.now();
    final today = _startOfDay(current);
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final monthStart = DateTime(today.year, today.month);

    final todaySummary = await getSummary(today, tomorrow);
    final monthSummary = await getSummary(monthStart, tomorrow);

    final db = await _db.database;
    final stockRows = await db.rawQuery('''
      SELECT COUNT(*) AS cnt,
        COALESCE(SUM(quantity), 0) AS units,
        COALESCE(SUM(quantity * cost_price), 0) AS value
      FROM warehouse_items
    ''');

    return DashboardData(
      todayRevenue: todaySummary.totalRevenue,
      todayOrders: todaySummary.orderCount,
      monthRevenue: monthSummary.totalRevenue,
      monthOrders: monthSummary.orderCount,
      totalItems: (stockRows.first['cnt'] as num).toInt(),
      totalUnits: (stockRows.first['units'] as num).toInt(),
      stockValue: (stockRows.first['value'] as num).toDouble(),
      lowStockItems: await WarehouseService(db: _db).getLowStockItems(),
      activeEmployees: await EmployeeService(db: _db).countActive(),
      recentOrders: await SalesService(db: _db).getOrders(limit: 5),
      last7Days: await revenueByDay(DateTime(today.year, today.month, today.day - 6), 7),
    );
  }

  /// Nhóm doanh thu theo tiền tố [keyLength] ký tự của created_at
  /// (10 = theo ngày "yyyy-MM-dd", 7 = theo tháng "yyyy-MM").
  Future<Map<String, (double, int)>> _groupRevenue(DateTime from, DateTime to, int keyLength) async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT substr(created_at, 1, $keyLength) AS period,
        COALESCE(SUM(total), 0) AS revenue, COUNT(*) AS cnt
      FROM sales_orders
      WHERE status = ? AND created_at >= ? AND created_at < ?
      GROUP BY period
    ''', [OrderStatus.completed.value, from.toIso8601String(), to.toIso8601String()]);
    return {
      for (final r in rows)
        r['period'] as String: ((r['revenue'] as num).toDouble(), (r['cnt'] as num).toInt()),
    };
  }

  RevenuePoint _point(
    DateTime period,
    Map<String, (double, int)> grouped,
    DateFormat keyFormat,
    DateFormat labelFormat,
  ) {
    final value = grouped[keyFormat.format(period)];
    return RevenuePoint(
      period: period,
      label: labelFormat.format(period),
      revenue: value?.$1 ?? 0,
      orderCount: value?.$2 ?? 0,
    );
  }
}
