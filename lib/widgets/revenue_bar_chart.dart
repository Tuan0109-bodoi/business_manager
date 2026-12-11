import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/report_summary.dart';

/// Biểu đồ cột doanh thu (không cần thư viện ngoài): có lưới, nhãn trục Y,
/// cột cuối (kỳ hiện tại) được tô màu nhấn. Di chuột / nhấn giữ để xem chi tiết.
class RevenueBarChart extends StatelessWidget {
  const RevenueBarChart({super.key, required this.points, this.height = 220});

  final List<RevenuePoint> points;
  final double height;

  static const double _axisWidth = 52;

  /// Làm tròn giá trị lớn nhất lên một mốc "đẹp" để chia lưới.
  static double _niceMax(double value) {
    if (value <= 0) return 1;
    final magnitude = math.pow(10, (math.log(value) / math.ln10).floor()).toDouble();
    for (final step in [1.0, 2.0, 2.5, 5.0, 10.0]) {
      if (step * magnitude >= value) return step * magnitude;
    }
    return 10 * magnitude;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (points.isEmpty) {
      return SizedBox(height: height, child: const Center(child: Text('Chưa có dữ liệu')));
    }

    final maxRevenue = points.fold<double>(0, (m, p) => math.max(m, p.revenue));
    final total = points.fold<double>(0, (s, p) => s + p.revenue);
    final niceMax = _niceMax(maxRevenue);
    const gridLines = 4;
    final labelStyle = context.text.labelSmall?.copyWith(color: palette.textMuted, fontFeatures: tabularFigures);

    return Semantics(
      label: 'Biểu đồ doanh thu ${points.length} kỳ, tổng ${Formatters.currency(total)}, '
          'cao nhất ${Formatters.currency(maxRevenue)}',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final plotWidth = constraints.maxWidth - _axisWidth;
          final labelEvery = math.max(1, (points.length * 44 / plotWidth).ceil());
          final gap = points.length > 20 ? 1.5 : (points.length > 10 ? 3.0 : 6.0);

          return Column(
            children: [
              SizedBox(
                height: height,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Nhãn trục Y
                    SizedBox(
                      width: _axisWidth,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = gridLines; i >= 0; i--)
                            Text(Formatters.compactCurrency(niceMax * i / gridLines), style: labelStyle),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Stack(
                        children: [
                          // Đường lưới ngang
                          Positioned.fill(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                for (var i = 0; i <= gridLines; i++)
                                  Container(height: 1, color: i == gridLines ? palette.border : palette.surfaceMuted),
                              ],
                            ),
                          ),
                          Positioned.fill(
                            top: 6,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var i = 0; i < points.length; i++)
                                  Expanded(child: _Bar(point: points[i], max: niceMax, gap: gap, highlight: i == points.length - 1)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Spacing.sm),
              Row(
                children: [
                  const SizedBox(width: _axisWidth),
                  for (var i = 0; i < points.length; i++)
                    Expanded(
                      child: Text(
                        i % labelEvery == 0 || i == points.length - 1 && points.length <= 12 ? points[i].label : '',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        style: labelStyle,
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.point, required this.max, required this.gap, required this.highlight});

  final RevenuePoint point;
  final double max;
  final double gap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final factor = point.revenue <= 0 ? 0.0 : math.max(0.015, point.revenue / max);
    final color = highlight ? palette.brand : palette.brand.withValues(alpha: 0.45);

    return Tooltip(
      message: '${point.label}\n${Formatters.currency(point.revenue)} · ${point.orderCount} hóa đơn',
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: gap),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: factor),
            duration: context.motion(const Duration(milliseconds: 450)),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => FractionallySizedBox(
              widthFactor: 1,
              heightFactor: value,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
