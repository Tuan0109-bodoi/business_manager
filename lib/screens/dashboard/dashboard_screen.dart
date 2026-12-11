import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/formatters.dart';
import '../../models/app_user.dart';
import '../../models/report_summary.dart';
import '../../services/report_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive.dart';
import '../../widgets/revenue_bar_chart.dart';
import '../../widgets/sales_order_card.dart';
import '../app_section.dart';
import '../sales/sales_order_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.user, this.onNavigate, this.onShowLowStock});

  final AppUser user;
  final ValueChanged<AppSection>? onNavigate;
  final VoidCallback? onShowLowStock;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _reportService = ReportService();
  late Future<DashboardData> _future = _reportService.getDashboard();

  Future<void> _refresh() async {
    final future = _reportService.getDashboard();
    setState(() => _future = future);
    try {
      await future;
    } catch (_) {
      // Lỗi được hiển thị bởi FutureBuilder.
    }
  }

  Future<void> _openOrder(int orderId) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => SalesOrderDetailScreen(orderId: orderId, user: widget.user)),
    );
    if (changed == true) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DashboardData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done && !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorView(message: 'Không thể tải dữ liệu tổng quan.\n${snapshot.error}', onRetry: _refresh);
        }
        return RefreshIndicator(onRefresh: _refresh, child: _buildContent(snapshot.requireData));
      },
    );
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Chào buổi sáng';
    if (hour < 14) return 'Chào buổi trưa';
    if (hour < 18) return 'Chào buổi chiều';
    return 'Chào buổi tối';
  }

  Widget _buildContent(DashboardData data) {
    final palette = context.palette;
    final role = widget.user.role;
    final cards = <Widget>[
      if (role.canViewRevenue) ...[
        StatCard(
          icon: Icons.payments_outlined,
          label: 'Doanh thu hôm nay',
          value: Formatters.currency(data.todayRevenue),
          caption: '${data.todayOrders} hóa đơn',
          color: palette.success,
          onTap: () => widget.onNavigate?.call(AppSection.sales),
        ),
        StatCard(
          icon: Icons.calendar_month_outlined,
          label: 'Doanh thu tháng này',
          value: Formatters.currency(data.monthRevenue),
          caption: '${data.monthOrders} hóa đơn',
          color: palette.info,
          onTap: role.canViewReports ? () => widget.onNavigate?.call(AppSection.reports) : null,
        ),
      ],
      StatCard(
        icon: Icons.inventory_2_outlined,
        label: 'Mặt hàng trong kho',
        value: Formatters.number(data.totalItems),
        caption: '${Formatters.number(data.totalUnits)} đơn vị tồn',
        color: palette.purple,
        onTap: () => widget.onNavigate?.call(AppSection.inventory),
      ),
      StatCard(
        icon: Icons.warning_amber_rounded,
        label: 'Cảnh báo tồn kho thấp',
        value: '${data.lowStockItems.length}',
        caption: data.lowStockItems.isEmpty ? 'Tồn kho ổn định' : 'mặt hàng cần nhập thêm',
        color: data.lowStockItems.isEmpty ? palette.success : palette.warning,
        onTap: widget.onShowLowStock,
      ),
      if (role.canManageInventory)
        StatCard(
          icon: Icons.account_balance_wallet_outlined,
          label: 'Giá trị tồn kho',
          value: Formatters.compactCurrency(data.stockValue),
          caption: 'Tính theo giá nhập',
          color: palette.info,
        ),
      if (role.canManageEmployees)
        StatCard(
          icon: Icons.groups_outlined,
          label: 'Nhân viên đang làm',
          value: '${data.activeEmployees}',
          caption: 'Xem danh sách nhân sự',
          color: palette.brand,
          onTap: () => widget.onNavigate?.call(AppSection.employees),
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final gutter = Spacing.gutter(width);
        final columns = width < Breakpoints.tablet ? 2 : (width < 1000 || cards.length != 4 ? 3 : 4);
        final isWide = width >= 960;

        final lowStockCard = _buildLowStockCard(data);
        final chartCard = role.canViewRevenue
            ? SectionCard(
                title: 'Doanh thu 7 ngày gần nhất',
                subtitle: 'Tổng ${Formatters.currency(data.last7Days.fold<double>(0, (s, p) => s + p.revenue))}',
                icon: Icons.show_chart,
                child: RevenueBarChart(points: data.last7Days, height: 200),
              )
            : null;

        return ListView(
          padding: EdgeInsets.all(gutter),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            PageContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '$_greeting, ${widget.user.fullName}',
                    style: context.text.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
                  ),
                  const SizedBox(height: Spacing.xs),
                  Text(
                    data.lowStockItems.isEmpty
                        ? 'Mọi thứ đang vận hành ổn định.'
                        : 'Có ${data.lowStockItems.length} mặt hàng cần được nhập thêm.',
                    style: context.text.bodyMedium?.copyWith(color: palette.textMuted),
                  ),
                  const SizedBox(height: Spacing.xl),
                  GridView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisExtent: 132,
                      crossAxisSpacing: Spacing.lg,
                      mainAxisSpacing: Spacing.lg,
                    ),
                    children: cards,
                  ),
                  const SizedBox(height: Spacing.xl),
                  if (chartCard != null && isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: Spacing.lg,
                      children: [
                        Expanded(flex: 3, child: chartCard),
                        Expanded(flex: 2, child: lowStockCard),
                      ],
                    )
                  else ...[
                    ?chartCard,
                    if (chartCard != null) const SizedBox(height: Spacing.lg),
                    lowStockCard,
                  ],
                  if (role.canViewRevenue) ...[
                    const SizedBox(height: Spacing.lg),
                    SectionCard(
                      title: 'Hóa đơn gần đây',
                      icon: Icons.receipt_long_outlined,
                      trailing: TextButton(
                        onPressed: () => widget.onNavigate?.call(AppSection.sales),
                        child: const Text('Xem tất cả'),
                      ),
                      child: data.recentOrders.isEmpty
                          ? const EmptyState(message: 'Chưa có hóa đơn nào', icon: Icons.receipt_long_outlined)
                          : Column(
                              spacing: Spacing.sm,
                              children: [
                                for (final order in data.recentOrders)
                                  SalesOrderCard(order: order, onTap: () => _openOrder(order.id!)),
                              ],
                            ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLowStockCard(DashboardData data) {
    final palette = context.palette;
    return SectionCard(
      title: 'Hàng sắp hết',
      subtitle: '${data.lowStockItems.length} mặt hàng dưới mức tối thiểu',
      icon: Icons.warning_amber_rounded,
      trailing: data.lowStockItems.isEmpty
          ? null
          : TextButton(onPressed: widget.onShowLowStock, child: const Text('Xem tất cả')),
      child: data.lowStockItems.isEmpty
          ? const EmptyState(message: 'Tất cả mặt hàng đều đủ tồn kho', icon: Icons.verified_outlined)
          : Column(
              children: [
                for (final item in data.lowStockItems.take(5))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
                    child: Row(
                      children: [
                        IconTile(
                          icon: item.isOutOfStock ? Icons.remove_shopping_cart_outlined : Icons.trending_down,
                          color: item.isOutOfStock ? palette.danger : palette.warning,
                          size: 36,
                        ),
                        const SizedBox(width: Spacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              Text(
                                '${item.sku} · Tối thiểu ${item.minStock}',
                                style: context.text.bodySmall?.copyWith(color: palette.textMuted),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(
                          label: item.isOutOfStock ? 'Hết hàng' : 'Còn ${item.quantity} ${item.unit}',
                          color: item.isOutOfStock ? palette.danger : palette.warning,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
