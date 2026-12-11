import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/sales_order.dart';
import 'common_widgets.dart';

Color orderStatusColor(BuildContext context, OrderStatus status) =>
    status == OrderStatus.completed ? context.palette.success : context.palette.danger;

IconData orderStatusIcon(OrderStatus status) =>
    status == OrderStatus.completed ? Icons.check_circle_outline : Icons.cancel_outlined;

class SalesOrderCard extends StatelessWidget {
  const SalesOrderCard({super.key, required this.order, required this.onTap});

  final SalesOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final cancelled = !order.isCompleted;
    final statusColor = orderStatusColor(context, order.status);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
          child: Row(
            children: [
              IconTile(icon: Icons.receipt_long_outlined, color: cancelled ? palette.textMuted : palette.info),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      order.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${order.code} · ${Formatters.dateTime(order.createdAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall?.copyWith(color: palette.textMuted, fontFeatures: tabularFigures),
                    ),
                    const SizedBox(height: Spacing.xs),
                    Row(
                      spacing: Spacing.sm,
                      children: [
                        StatusBadge(label: order.status.label, color: statusColor, icon: orderStatusIcon(order.status)),
                        Text(
                          '${order.lineCount} sản phẩm',
                          style: context.text.bodySmall?.copyWith(color: palette.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Spacing.sm),
              Text(
                Formatters.currency(order.total),
                style: context.text.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: tabularFigures,
                  color: cancelled ? palette.textMuted : palette.textPrimary,
                  decoration: cancelled ? TextDecoration.lineThrough : null,
                ),
              ),
              Icon(Icons.chevron_right, color: palette.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
