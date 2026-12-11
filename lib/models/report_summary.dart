import 'sales_order.dart';
import 'warehouse_item.dart';

/// Tổng hợp doanh thu trong một khoảng thời gian [from, to).
class ReportSummary {
  const ReportSummary({
    required this.from,
    required this.to,
    required this.totalRevenue,
    required this.orderCount,
    required this.itemsSold,
  });

  final DateTime from;
  final DateTime to;
  final double totalRevenue;
  final int orderCount;
  final int itemsSold;

  double get averageOrderValue => orderCount == 0 ? 0 : totalRevenue / orderCount;
}

/// Doanh thu của một ngày hoặc một tháng (một cột trên biểu đồ).
class RevenuePoint {
  const RevenuePoint({
    required this.period,
    required this.label,
    required this.revenue,
    required this.orderCount,
  });

  final DateTime period;
  final String label;
  final double revenue;
  final int orderCount;
}

class TopProduct {
  const TopProduct({
    required this.itemName,
    required this.quantity,
    required this.revenue,
  });

  final String itemName;
  final int quantity;
  final double revenue;
}

enum ReportPeriod {
  last7Days('7 ngày'),
  last30Days('30 ngày'),
  last12Months('12 tháng');

  const ReportPeriod(this.label);

  final String label;

  bool get isMonthly => this == ReportPeriod.last12Months;
}

class ReportData {
  const ReportData({
    required this.period,
    required this.summary,
    required this.points,
    required this.topProducts,
  });

  final ReportPeriod period;
  final ReportSummary summary;
  final List<RevenuePoint> points;
  final List<TopProduct> topProducts;
}

/// Dữ liệu cho màn hình Tổng quan.
class DashboardData {
  const DashboardData({
    required this.todayRevenue,
    required this.todayOrders,
    required this.monthRevenue,
    required this.monthOrders,
    required this.totalItems,
    required this.totalUnits,
    required this.stockValue,
    required this.lowStockItems,
    required this.activeEmployees,
    required this.recentOrders,
    required this.last7Days,
  });

  final double todayRevenue;
  final int todayOrders;
  final double monthRevenue;
  final int monthOrders;
  final int totalItems;
  final int totalUnits;
  final double stockValue;
  final List<WarehouseItem> lowStockItems;
  final int activeEmployees;
  final List<SalesOrder> recentOrders;
  final List<RevenuePoint> last7Days;
}
