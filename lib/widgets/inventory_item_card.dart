import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/warehouse_item.dart';
import 'common_widgets.dart';

enum InventoryAction { edit, stockIn, stockOut, history, delete }

class InventoryItemCard extends StatelessWidget {
  const InventoryItemCard({
    super.key,
    required this.item,
    required this.canManage,
    required this.onTap,
    required this.onAction,
  });

  final WarehouseItem item;
  final bool canManage;
  final VoidCallback onTap;
  final ValueChanged<InventoryAction> onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final stockColor = item.isOutOfStock
        ? palette.danger
        : (item.isLowStock ? palette.warning : palette.success);
    // Tỉ lệ tồn so với gấp 3 lần mức tối thiểu – thanh trực quan mức tồn.
    final target = (item.minStock * 3).clamp(1, 1 << 30);
    final ratio = (item.quantity / target).clamp(0.0, 1.0);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.md, Spacing.xs, Spacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(icon: Icons.inventory_2_outlined, color: stockColor),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${item.sku} · ${item.category}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall?.copyWith(color: palette.textMuted),
                    ),
                    const SizedBox(height: Spacing.sm),
                    Row(
                      children: [
                        Text(
                          '${Formatters.number(item.quantity)} ${item.unit}',
                          style: context.text.bodyMedium?.copyWith(
                            color: stockColor,
                            fontWeight: FontWeight.w700,
                            fontFeatures: tabularFigures,
                          ),
                        ),
                        const SizedBox(width: Spacing.sm),
                        if (item.isLowStock)
                          StatusBadge(
                            label: item.isOutOfStock ? 'Hết hàng' : 'Sắp hết',
                            color: stockColor,
                            icon: Icons.warning_amber_rounded,
                          ),
                        const Spacer(),
                        Text(
                          Formatters.currency(item.salePrice),
                          style: context.text.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            fontFeatures: tabularFigures,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Spacing.sm),
                    Semantics(
                      label: 'Mức tồn kho',
                      value: '${item.quantity} trên mức tối thiểu ${item.minStock}',
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 4,
                          color: stockColor,
                          backgroundColor: palette.surfaceMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<InventoryAction>(
                tooltip: 'Thao tác với ${item.name}',
                icon: Icon(Icons.more_vert, color: palette.textMuted),
                onSelected: onAction,
                itemBuilder: (_) => [
                  if (canManage) ...[
                    _menuItem(InventoryAction.edit, Icons.edit_outlined, 'Sửa thông tin'),
                    _menuItem(InventoryAction.stockIn, Icons.south_west, 'Nhập kho'),
                    _menuItem(InventoryAction.stockOut, Icons.north_east, 'Xuất kho'),
                  ],
                  _menuItem(InventoryAction.history, Icons.history, 'Lịch sử nhập/xuất'),
                  if (canManage) ...[
                    const PopupMenuDivider(),
                    _menuItem(InventoryAction.delete, Icons.delete_outline, 'Xóa', color: palette.danger),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  PopupMenuItem<InventoryAction> _menuItem(InventoryAction action, IconData icon, String label, {Color? color}) {
    return PopupMenuItem(
      value: action,
      child: Row(
        spacing: Spacing.md,
        children: [
          Icon(icon, size: 20, color: color),
          Text(label, style: TextStyle(color: color)),
        ],
      ),
    );
  }
}
