import 'package:flutter/material.dart';

import '../../core/app_exception.dart';
import '../../core/app_theme.dart';
import '../../core/formatters.dart';
import '../../models/app_user.dart';
import '../../models/sales_order.dart';
import '../../services/sales_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/sales_order_card.dart';

/// Chi tiết hóa đơn. Trả về `true` khi hóa đơn bị hủy/xóa để màn trước tải lại.
class SalesOrderDetailScreen extends StatefulWidget {
  const SalesOrderDetailScreen({super.key, required this.orderId, required this.user});

  final int orderId;
  final AppUser user;

  @override
  State<SalesOrderDetailScreen> createState() => _SalesOrderDetailScreenState();
}

class _SalesOrderDetailScreenState extends State<SalesOrderDetailScreen> {
  final _service = SalesService();

  SalesOrder? _order;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final order = await _service.getOrder(widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = order;
        _loading = false;
        _error = order == null ? 'Không tìm thấy hóa đơn' : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Không thể tải hóa đơn.\n$e';
      });
    }
  }

  Future<void> _cancelOrder(SalesOrder order) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Hủy hóa đơn',
      message: 'Bạn có chắc muốn hủy hóa đơn ${order.code}?\n'
          'Số lượng sản phẩm sẽ được hoàn lại vào kho.',
      confirmText: 'Hủy hóa đơn',
      cancelText: 'Không',
      isDestructive: true,
    );
    if (!confirmed) return;
    await _runAction(
      () => _service.cancelOrder(order.id!, cancelledBy: widget.user.username),
      'Đã hủy hóa đơn ${order.code} và hoàn kho',
    );
  }

  Future<void> _deleteOrder(SalesOrder order) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Xóa hóa đơn',
      message: 'Xóa vĩnh viễn hóa đơn ${order.code}? Thao tác này không thể hoàn tác.',
      confirmText: 'Xóa',
      isDestructive: true,
    );
    if (!confirmed) return;
    await _runAction(() => _service.deleteOrder(order.id!), 'Đã xóa hóa đơn ${order.code}');
  }

  Future<void> _runAction(Future<void> Function() action, String successMessage) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      showAppSnackBar(context, successMessage);
      Navigator.pop(context, true);
    } on AppException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    } catch (e) {
      if (mounted) showAppSnackBar(context, 'Đã xảy ra lỗi: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    return Scaffold(
      appBar: AppBar(title: Text(order?.code ?? 'Chi tiết hóa đơn')),
      body: AsyncStateView(
        loading: _loading,
        error: _error,
        isEmpty: order == null,
        onRetry: _load,
        child: order == null ? const SizedBox.shrink() : _buildContent(order),
      ),
      bottomNavigationBar: order == null ? null : _buildActions(order),
    );
  }

  Widget _buildContent(SalesOrder order) {
    final palette = context.palette;
    final statusColor = orderStatusColor(context, order.status);

    final infoCard = SectionCard(
      title: 'Thông tin hóa đơn',
      icon: Icons.receipt_long_outlined,
      trailing: StatusBadge(label: order.status.label, color: statusColor, icon: orderStatusIcon(order.status)),
      child: Column(
        children: [
          _InfoRow(icon: Icons.tag, label: 'Mã hóa đơn', value: order.code),
          _InfoRow(icon: Icons.schedule, label: 'Ngày tạo', value: Formatters.dateTime(order.createdAt)),
          _InfoRow(icon: Icons.person_outline, label: 'Người tạo', value: order.createdBy),
          _InfoRow(icon: Icons.storefront_outlined, label: 'Khách hàng', value: order.customerName),
          if (order.customerPhone.isNotEmpty)
            _InfoRow(icon: Icons.phone_outlined, label: 'Số điện thoại', value: order.customerPhone),
          if (order.note.isNotEmpty) _InfoRow(icon: Icons.notes, label: 'Ghi chú', value: order.note),
        ],
      ),
    );

    final itemsCard = SectionCard(
      title: 'Sản phẩm (${order.items.length})',
      icon: Icons.shopping_bag_outlined,
      child: Column(
        children: [
          for (final line in order.items) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Spacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(line.itemName, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                        Text(
                          '${line.quantity} × ${Formatters.currency(line.unitPrice)}',
                          style: context.text.bodySmall?.copyWith(color: palette.textMuted, fontFeatures: tabularFigures),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    Formatters.currency(line.subtotal),
                    style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w600, fontFeatures: tabularFigures),
                  ),
                ],
              ),
            ),
            const Divider(),
          ],
          const SizedBox(height: Spacing.lg),
          Container(
            padding: const EdgeInsets.all(Spacing.lg),
            decoration: BoxDecoration(
              color: palette.surfaceMuted,
              borderRadius: BorderRadius.circular(Spacing.radiusSm),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text('Tổng cộng', style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                ),
                Text(
                  Formatters.currency(order.total),
                  style: context.text.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: tabularFigures,
                    color: order.isCompleted ? palette.textPrimary : palette.textMuted,
                    decoration: order.isCompleted ? null : TextDecoration.lineThrough,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final gutter = Spacing.gutter(constraints.maxWidth);
        return ListView(
          padding: EdgeInsets.all(gutter),
          children: [
            PageContainer(
              maxWidth: 1100,
              child: constraints.maxWidth >= 900
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: Spacing.lg,
                      children: [Expanded(flex: 2, child: infoCard), Expanded(flex: 3, child: itemsCard)],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: Spacing.lg,
                      children: [infoCard, itemsCard],
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget? _buildActions(SalesOrder order) {
    final role = widget.user.role;
    final canCancel = order.isCompleted && role.canSell;
    final canDelete = !order.isCompleted && role.canDeleteOrders;
    if (!canCancel && !canDelete) return null;
    final palette = context.palette;

    return Material(
      color: palette.surface,
      child: Container(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: palette.border))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.xl, vertical: Spacing.md),
            // Row (không dùng Align) để thanh chỉ cao bằng nút, không chiếm cả màn hình.
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                canCancel
                  ? OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.danger,
                        side: BorderSide(color: palette.danger.withValues(alpha: 0.5)),
                      ),
                      onPressed: _busy ? null : () => _cancelOrder(order),
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Hủy hóa đơn (hoàn kho)'),
                    )
                  : FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: palette.danger, foregroundColor: Colors.white),
                      onPressed: _busy ? null : () => _deleteOrder(order),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Xóa hóa đơn'),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final muted = context.palette.textMuted;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 18, color: muted)),
          const SizedBox(width: Spacing.md),
          SizedBox(
            width: 110,
            child: Text(label, style: context.text.bodyMedium?.copyWith(color: muted)),
          ),
          Expanded(child: Text(value, style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}
