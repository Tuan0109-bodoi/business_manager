import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../core/text_utils.dart';
import '../models/warehouse_item.dart';
import 'common_widgets.dart';

/// Bottom sheet chọn sản phẩm (có tìm kiếm) khi tạo hóa đơn.
Future<WarehouseItem?> showProductPicker(BuildContext context, List<WarehouseItem> products) {
  return showModalBottomSheet<WarehouseItem>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ProductPickerSheet(products: products),
  );
}

class _ProductPickerSheet extends StatefulWidget {
  const _ProductPickerSheet({required this.products});

  final List<WarehouseItem> products;

  @override
  State<_ProductPickerSheet> createState() => _ProductPickerSheetState();
}

class _ProductPickerSheetState extends State<_ProductPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final palette = context.palette;
    final filtered = widget.products
        .where((p) => TextUtils.matches(_query, [p.name, p.sku, p.category]))
        .toList();

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: media.size.height * 0.75,
        child: Column(
          children: [
            Text('Chọn sản phẩm', style: context.text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            Padding(
              padding: const EdgeInsets.all(Spacing.lg),
              child: AppSearchField(
                hintText: 'Tìm sản phẩm theo tên, mã...',
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? const EmptyState(message: 'Không tìm thấy sản phẩm còn hàng')
                  : ListView.separated(
                      padding: EdgeInsets.only(bottom: media.padding.bottom + Spacing.lg),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const Divider(indent: Spacing.lg, endIndent: Spacing.lg),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.xs),
                          leading: IconTile(
                            icon: Icons.inventory_2_outlined,
                            color: item.isLowStock ? palette.warning : palette.success,
                            size: 40,
                          ),
                          title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            '${item.sku} · Còn ${item.quantity} ${item.unit}',
                            style: TextStyle(color: palette.textMuted),
                          ),
                          trailing: Text(
                            Formatters.currency(item.salePrice),
                            style: context.text.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: tabularFigures,
                            ),
                          ),
                          onTap: () => Navigator.pop(context, item),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
