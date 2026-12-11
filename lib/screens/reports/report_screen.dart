import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/formatters.dart';
import '../../models/report_summary.dart';
import '../../services/report_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive.dart';
import '../../widgets/revenue_bar_chart.dart';

/// Báo cáo doanh thu theo ngày (7/30 ngày) hoặc theo tháng (12 tháng).
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _service = ReportService();
  ReportPeriod _period = ReportPeriod.last7Days;
  late Future<ReportData> _future = _service.getReport(_period);

  void _changePeriod(ReportPeriod period) {
    setState(() {
      _period = period;
      _future = _service.getReport(period);
    });
  }

  Future<void> _refresh() async {
    final future = _service.getReport(_period);
    setState(() => _future = future);
    try {
      await future;
    } catch (_) {
      // Lỗi được hiển thị bởi FutureBuilder.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.lg, Spacing.lg, Spacing.sm),
          child: Align(
            alignment: context.isMobile ? Alignment.center : Alignment.centerLeft,
            child: SegmentedButton<ReportPeriod>(
              segments: [
                for (final period in ReportPeriod.values)
                  ButtonSegment(
                    value: period,
                    label: Text(period.label),
                    icon: Icon(period.isMonthly ? Icons.calendar_month_outlined : Icons.calendar_view_week_outlined),
                  ),
              ],
              selected: {_period},
              showSelectedIcon: false,
              onSelectionChanged: (selection) => _changePeriod(selection.first),
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<ReportData>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return ErrorView(message: 'Không thể tải báo cáo.\n${snapshot.error}', onRetry: _refresh);
              }
              return RefreshIndicator(onRefresh: _refresh, child: _buildReport(snapshot.requireData));
            },
          ),
        ),
      ],
    );
  }

  Widget _buildReport(ReportData data) {
    final palette = context.palette;
    final summary = data.summary;
    final cards = [
      StatCard(
        icon: Icons.payments_outlined,
        label: 'Tổng doanh thu',
        value: Formatters.currency(summary.totalRevenue),
        caption: 'Từ ${Formatters.date(summary.from)} đến nay',
        color: palette.success,
      ),
      StatCard(
        icon: Icons.receipt_long_outlined,
        label: 'Số hóa đơn',
        value: Formatters.number(summary.orderCount),
        caption: 'Hóa đơn hoàn thành',
        color: palette.info,
      ),
      StatCard(
        icon: Icons.shopping_bag_outlined,
        label: 'Sản phẩm đã bán',
        value: Formatters.number(summary.itemsSold),
        caption: 'Tổng số lượng',
        color: palette.purple,
      ),
      StatCard(
        icon: Icons.trending_up,
        label: 'Giá trị TB / hóa đơn',
        value: Formatters.currency(summary.averageOrderValue),
        caption: 'Doanh thu ÷ số hóa đơn',
        color: palette.warning,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < Breakpoints.tablet;
        final isWide = constraints.maxWidth >= 960;
        final topProducts = _buildTopProducts(data.topProducts);
        final details = _buildDetails(data);

        return ListView(
          padding: EdgeInsets.fromLTRB(Spacing.lg, Spacing.sm, Spacing.lg, Spacing.xl),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            PageContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GridView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isMobile ? 2 : 4,
                      mainAxisExtent: 132,
                      crossAxisSpacing: Spacing.lg,
                      mainAxisSpacing: Spacing.lg,
                    ),
                    children: cards,
                  ),
                  const SizedBox(height: Spacing.xl),
                  SectionCard(
                    title: data.period.isMonthly ? 'Doanh thu theo tháng' : 'Doanh thu theo ngày',
                    subtitle: 'Di chuột hoặc nhấn giữ vào cột để xem chi tiết',
                    icon: Icons.bar_chart,
                    child: RevenueBarChart(points: data.points, height: isMobile ? 200 : 260),
                  ),
                  const SizedBox(height: Spacing.lg),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: Spacing.lg,
                      children: [Expanded(child: topProducts), Expanded(child: details)],
                    )
                  else ...[
                    topProducts,
                    const SizedBox(height: Spacing.lg),
                    details,
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopProducts(List<TopProduct> products) {
    final palette = context.palette;
    final maxRevenue = products.isEmpty ? 0.0 : products.first.revenue;
    return SectionCard(
      title: 'Sản phẩm bán chạy',
      subtitle: 'Xếp theo doanh thu',
      icon: Icons.emoji_events_outlined,
      child: products.isEmpty
          ? const EmptyState(message: 'Chưa có dữ liệu bán hàng trong kỳ', icon: Icons.bar_chart)
          : Column(
              spacing: Spacing.lg,
              children: [
                for (var i = 0; i < products.length; i++)
                  Semantics(
                    label: 'Hạng ${i + 1}: ${products[i].itemName}, '
                        '${Formatters.currency(products[i].revenue)}, đã bán ${products[i].quantity}',
                    excludeSemantics: true,
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: i == 0 ? palette.warning.withValues(alpha: 0.16) : palette.surfaceMuted,
                            borderRadius: BorderRadius.circular(Spacing.radiusSm),
                          ),
                          child: Text(
                            '${i + 1}',
                            style: context.text.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: i == 0 ? palette.warning : palette.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(width: Spacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 6,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      products[i].itemName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  Text(
                                    Formatters.currency(products[i].revenue),
                                    style: context.text.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: tabularFigures,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: maxRevenue == 0 ? 0 : products[i].revenue / maxRevenue,
                                        minHeight: 6,
                                        backgroundColor: palette.surfaceMuted,
                                        color: palette.brand,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: Spacing.md),
                                  Text(
                                    'SL ${products[i].quantity}',
                                    style: context.text.labelSmall?.copyWith(color: palette.textMuted, fontFeatures: tabularFigures),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _buildDetails(ReportData data) {
    final palette = context.palette;
    final rows = data.points.reversed.where((p) => p.revenue > 0).toList();
    final headerStyle = context.text.labelMedium?.copyWith(color: palette.textMuted, fontWeight: FontWeight.w600);
    final cellStyle = context.text.bodyMedium?.copyWith(fontFeatures: tabularFigures);

    return SectionCard(
      title: data.period.isMonthly ? 'Chi tiết theo tháng' : 'Chi tiết theo ngày',
      subtitle: '${rows.length} kỳ có phát sinh doanh thu',
      icon: Icons.table_rows_outlined,
      child: rows.isEmpty
          ? const EmptyState(message: 'Không có doanh thu trong kỳ', icon: Icons.table_rows_outlined)
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
                  decoration: BoxDecoration(
                    color: palette.surfaceMuted,
                    borderRadius: BorderRadius.circular(Spacing.radiusSm),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: Text('THỜI GIAN', style: headerStyle)),
                      SizedBox(width: 80, child: Text('HÓA ĐƠN', style: headerStyle, textAlign: TextAlign.end)),
                      SizedBox(width: 140, child: Text('DOANH THU', style: headerStyle, textAlign: TextAlign.end)),
                    ],
                  ),
                ),
                for (final point in rows) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.md),
                    child: Row(
                      children: [
                        Expanded(child: Text(point.label, style: cellStyle)),
                        SizedBox(width: 80, child: Text('${point.orderCount}', style: cellStyle, textAlign: TextAlign.end)),
                        SizedBox(
                          width: 140,
                          child: Text(
                            Formatters.currency(point.revenue),
                            style: cellStyle?.copyWith(fontWeight: FontWeight.w600),
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                ],
              ],
            ),
    );
  }
}
