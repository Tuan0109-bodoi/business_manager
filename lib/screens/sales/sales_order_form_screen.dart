import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_exception.dart';
import '../../core/app_theme.dart';
import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../models/app_user.dart';
import '../../models/sales_order.dart';
import '../../models/warehouse_item.dart';
import '../../services/sales_service.dart';
import '../../services/warehouse_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/product_picker_sheet.dart';

class _CartLine {
  _CartLine(this.item, this.quantity);

  final WarehouseItem item;
  int quantity;

  double get subtotal => item.salePrice * quantity;
}

/// Tạo hóa đơn bán hàng: chọn sản phẩm, tự tính tổng tiền, tự động trừ kho.
class SalesOrderFormScreen extends StatefulWidget {
  const SalesOrderFormScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<SalesOrderFormScreen> createState() => _SalesOrderFormScreenState();
}

class _SalesOrderFormScreenState extends State<SalesOrderFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _customerNameController = TextEditingController();
  final _customerPhoneController = TextEditingController();
  final _noteController = TextEditingController();
  final _warehouseService = WarehouseService();
  final _salesService = SalesService();

  final List<_CartLine> _lines = [];
  List<WarehouseItem> _products = const [];
  bool _loadingProducts = true;
  bool _saving = false;
  String? _linesError;

  double get _total => _lines.fold(0, (sum, line) => sum + line.subtotal);

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    try {
      final products = await _warehouseService.getItems();
      if (!mounted) return;
      setState(() {
        _products = products;
        _loadingProducts = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingProducts = false);
      showAppSnackBar(context, 'Không thể tải danh sách sản phẩm: $e', isError: true);
    }
  }

  Future<void> _addProduct() async {
    final available = _products.where((p) => p.quantity > 0).toList();
    if (available.isEmpty) {
      showAppSnackBar(context, 'Kho không còn sản phẩm nào để bán', isError: true);
      return;
    }
    final picked = await showProductPicker(context, available);
    if (picked == null || !mounted) return;

    final index = _lines.indexWhere((line) => line.item.id == picked.id);
    if (index >= 0) {
      _changeQuantity(_lines[index], 1);
      return;
    }
    setState(() {
      _lines.add(_CartLine(picked, 1));
      _linesError = null;
    });
  }

  void _changeQuantity(_CartLine line, int delta) {
    final newQuantity = line.quantity + delta;
    if (newQuantity < 1) return;
    if (newQuantity > line.item.quantity) {
      showAppSnackBar(context, '"${line.item.name}" chỉ còn ${line.item.quantity} ${line.item.unit}', isError: true);
      return;
    }
    setState(() => line.quantity = newQuantity);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final formValid = _formKey.currentState!.validate();
    if (_lines.isEmpty) {
      setState(() => _linesError = 'Vui lòng thêm ít nhất 1 sản phẩm vào hóa đơn');
    }
    if (!formValid || _lines.isEmpty) return;

    final confirmed = await showConfirmDialog(
      context,
      title: 'Xác nhận tạo hóa đơn',
      message: 'Khách hàng: ${_customerNameController.text.trim()}\n'
          'Số sản phẩm: ${_lines.length}\n'
          'Tổng tiền: ${Formatters.currency(_total)}\n\n'
          'Số lượng tồn kho sẽ được trừ tự động.',
      confirmText: 'Tạo hóa đơn',
      icon: Icons.receipt_long_outlined,
    );
    if (!confirmed) return;

    setState(() => _saving = true);
    try {
      final order = await _salesService.createOrder(
        customerName: _customerNameController.text,
        customerPhone: _customerPhoneController.text.replaceAll(' ', ''),
        note: _noteController.text,
        createdBy: widget.user.username,
        items: [
          for (final line in _lines)
            SalesOrderItem(
              itemId: line.item.id!,
              itemName: line.item.name,
              unitPrice: line.item.salePrice,
              quantity: line.quantity,
            ),
        ],
      );
      if (!mounted) return;
      showAppSnackBar(context, 'Đã tạo hóa đơn ${order.code} • ${Formatters.currency(order.total)}');
      Navigator.pop(context, true);
    } on AppException catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.message, isError: true);
      await _loadProducts(); // tồn kho có thể đã thay đổi
    } catch (e) {
      if (mounted) showAppSnackBar(context, 'Không thể tạo hóa đơn: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tạo hóa đơn bán hàng')),
      body: Form(
        key: _formKey,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final customerCard = _buildCustomerCard();
            final itemsCard = _buildItemsCard();
            if (constraints.maxWidth >= 900) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 16,
                  children: [
                    Expanded(flex: 2, child: customerCard),
                    Expanded(flex: 3, child: itemsCard),
                  ],
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [customerCard, const SizedBox(height: 16), itemsCard],
            );
          },
        ),
      ),
      bottomNavigationBar: _buildTotalBar(),
    );
  }

  Widget _buildCustomerCard() {
    return SectionCard(
      title: 'Thông tin khách hàng',
      icon: Icons.person_outline,
      child: Column(
        spacing: 16,
        children: [
          TextFormField(
            controller: _customerNameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Tên khách hàng *',
              hintText: 'VD: Khách lẻ, Công ty ABC...',
              prefixIcon: Icon(Icons.person_outline),
            ),
            validator: Validators.required('Tên khách hàng'),
          ),
          TextFormField(
            controller: _customerPhoneController,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))],
            decoration: const InputDecoration(
              labelText: 'Số điện thoại',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            validator: (v) => Validators.phone(v, isRequired: false),
          ),
          TextFormField(
            controller: _noteController,
            maxLines: 2,
            maxLength: 200,
            decoration: const InputDecoration(
              labelText: 'Ghi chú',
              prefixIcon: Icon(Icons.notes),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsCard() {
    return SectionCard(
      title: 'Sản phẩm (${_lines.length})',
      icon: Icons.shopping_cart_outlined,
      trailing: FilledButton.tonalIcon(
        onPressed: _loadingProducts ? null : _addProduct,
        icon: const Icon(Icons.add),
        label: const Text('Thêm'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_loadingProducts)
            const Padding(padding: EdgeInsets.all(Spacing.lg), child: Center(child: CircularProgressIndicator()))
          else if (_lines.isEmpty)
            EmptyState(
              icon: Icons.add_shopping_cart,
              message: 'Chưa có sản phẩm nào.\nNhấn "Thêm" để chọn sản phẩm từ kho.',
              action: OutlinedButton.icon(
                onPressed: _addProduct,
                icon: const Icon(Icons.add),
                label: const Text('Chọn sản phẩm'),
              ),
            ),
          for (final line in _lines) ...[
            _CartLineTile(
              line: line,
              onDecrease: () => _changeQuantity(line, -1),
              onIncrease: () => _changeQuantity(line, 1),
              onRemove: () => setState(() => _lines.remove(line)),
            ),
            const Divider(height: 1),
          ],
          if (_linesError != null)
            Padding(
              padding: const EdgeInsets.only(top: Spacing.sm),
              child: Row(
                spacing: Spacing.xs,
                children: [
                  Icon(Icons.error_outline, size: 18, color: context.palette.danger),
                  Expanded(child: Text(_linesError!, style: TextStyle(color: context.palette.danger))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTotalBar() {
    final palette = context.palette;
    return Material(
      color: palette.surface,
      child: Container(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: palette.border))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.xl, vertical: Spacing.md),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tổng cộng · ${_lines.fold<int>(0, (s, l) => s + l.quantity)} sản phẩm',
                        style: context.text.bodySmall?.copyWith(color: palette.textMuted),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          Formatters.currency(_total),
                          style: context.text.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontFeatures: tabularFigures,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: palette.onBrand),
                        )
                      : const Icon(Icons.check),
                  label: const Text('Tạo hóa đơn'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CartLineTile extends StatelessWidget {
  const _CartLineTile({
    required this.line,
    required this.onDecrease,
    required this.onIncrease,
    required this.onRemove,
  });

  final _CartLine line;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final item = line.item;
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(item.name, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
              ),
              IconButton(
                tooltip: 'Xóa "${item.name}" khỏi hóa đơn',
                icon: Icon(Icons.delete_outline, color: palette.danger),
                onPressed: onRemove,
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${Formatters.currency(item.salePrice)} · Còn ${item.quantity} ${item.unit}',
                  style: context.text.bodySmall?.copyWith(color: palette.textMuted, fontFeatures: tabularFigures),
                ),
              ),
              // Bộ tăng/giảm số lượng – nút 44px đủ vùng chạm.
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: palette.border),
                  borderRadius: BorderRadius.circular(Spacing.radiusSm),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Giảm số lượng',
                      onPressed: line.quantity > 1 ? onDecrease : null,
                      icon: const Icon(Icons.remove, size: 18),
                    ),
                    SizedBox(
                      width: 36,
                      child: Semantics(
                        label: 'Số lượng',
                        child: Text(
                          '${line.quantity}',
                          textAlign: TextAlign.center,
                          style: context.text.titleSmall?.copyWith(fontWeight: FontWeight.w700, fontFeatures: tabularFigures),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tăng số lượng',
                      onPressed: line.quantity < item.quantity ? onIncrease : null,
                      icon: const Icon(Icons.add, size: 18),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Spacing.md),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 96),
                child: Text(
                  Formatters.currency(line.subtotal),
                  textAlign: TextAlign.end,
                  style: context.text.titleSmall?.copyWith(fontWeight: FontWeight.w700, fontFeatures: tabularFigures),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
