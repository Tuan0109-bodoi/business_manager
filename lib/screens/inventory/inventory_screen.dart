import 'package:flutter/material.dart';

import '../../core/app_exception.dart';
import '../../core/app_theme.dart';
import '../../models/app_user.dart';
import '../../models/stock_transaction.dart';
import '../../models/warehouse_item.dart';
import '../../services/warehouse_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/inventory_item_card.dart';
import '../../widgets/responsive.dart';
import '../../widgets/stock_transaction_dialog.dart';
import 'item_form_screen.dart';
import 'stock_history_screen.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key, required this.user, this.initialLowStockOnly = false});

  final AppUser user;
  final bool initialLowStockOnly;

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _service = WarehouseService();

  List<WarehouseItem> _items = const [];
  List<String> _categories = const [];
  String _query = '';
  String? _category;
  late bool _lowStockOnly = widget.initialLowStockOnly;
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  bool get _canManage => widget.user.role.canManageInventory;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    try {
      final items = await _service.getItems(query: _query, category: _category, lowStockOnly: _lowStockOnly);
      final categories = await _service.getCategories();
      if (!mounted || requestId != _requestId) return; // bỏ kết quả của lần tìm kiếm cũ
      setState(() {
        _items = items;
        _categories = categories;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _loading = false;
        _error = 'Không thể tải danh sách hàng hóa.\n$e';
      });
    }
  }

  void _setFilter({String? category, bool? lowStockOnly, bool clearCategory = false}) {
    setState(() {
      if (clearCategory) _category = null;
      if (category != null) _category = category;
      if (lowStockOnly != null) _lowStockOnly = lowStockOnly;
    });
    _load();
  }

  Future<void> _openForm([WarehouseItem? item]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ItemFormScreen(item: item, user: widget.user)),
    );
    if (saved == true) await _load();
  }

  void _openHistory([WarehouseItem? item]) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => StockHistoryScreen(item: item)));
  }

  Future<void> _recordMovement(WarehouseItem item, StockTransactionType type) async {
    final input = await showStockTransactionDialog(context, item: item, initialType: type);
    if (input == null) return;
    try {
      final updated = await _service.recordTransaction(
        itemId: item.id!,
        type: input.type,
        quantity: input.quantity,
        note: input.note,
        createdBy: widget.user.username,
      );
      if (!mounted) return;
      showAppSnackBar(
        context,
        '${input.type.label} ${input.quantity} ${item.unit} "${item.name}" thành công. Tồn mới: ${updated.quantity}',
      );
      await _load();
    } on AppException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    } catch (e) {
      if (mounted) showAppSnackBar(context, 'Đã xảy ra lỗi: $e', isError: true);
    }
  }

  Future<void> _delete(WarehouseItem item) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Xóa hàng hóa',
      message: 'Bạn có chắc muốn xóa "${item.name}" (${item.sku})?\n'
          'Lịch sử nhập/xuất của mặt hàng này cũng sẽ bị xóa và không thể khôi phục.',
      confirmText: 'Xóa',
      isDestructive: true,
    );
    if (!confirmed) return;
    try {
      await _service.deleteItem(item.id!);
      if (!mounted) return;
      showAppSnackBar(context, 'Đã xóa "${item.name}"');
      await _load();
    } catch (e) {
      if (mounted) showAppSnackBar(context, 'Không thể xóa: $e', isError: true);
    }
  }

  void _onAction(WarehouseItem item, InventoryAction action) {
    switch (action) {
      case InventoryAction.edit:
        _openForm(item);
      case InventoryAction.stockIn:
        _recordMovement(item, StockTransactionType.stockIn);
      case InventoryAction.stockOut:
        _recordMovement(item, StockTransactionType.stockOut);
      case InventoryAction.history:
        _openHistory(item);
      case InventoryAction.delete:
        _delete(item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lowCount = _items.where((e) => e.isLowStock).length;

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.lg, Spacing.lg, Spacing.xs),
            child: Row(
              children: [
                Expanded(
                  child: AppSearchField(
                    hintText: 'Tìm theo tên, mã hàng, danh mục...',
                    onChanged: (value) {
                      _query = value;
                      _load();
                    },
                  ),
                ),
                const SizedBox(width: Spacing.sm),
                OutlinedButton.icon(
                  onPressed: () => _openHistory(),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(48, 52)),
                  icon: const Icon(Icons.history),
                  label: Text(context.isMobile ? 'Lịch sử' : 'Lịch sử nhập/xuất'),
                ),
              ],
            ),
          ),
          FilterChipBar(
            children: [
              FilterChip(
                avatar: _lowStockOnly ? null : Icon(Icons.warning_amber_rounded, size: 18, color: context.palette.warning),
                label: const Text('Sắp hết hàng'),
                selected: _lowStockOnly,
                selectedColor: context.palette.warning.withValues(alpha: 0.16),
                checkmarkColor: context.palette.warning,
                onSelected: (value) => _setFilter(lowStockOnly: value),
              ),
              const SizedBox(height: 24, child: VerticalDivider()),
              ChoiceChip(
                label: const Text('Tất cả danh mục'),
                selected: _category == null,
                onSelected: (_) => _setFilter(clearCategory: true),
              ),
              for (final category in _categories)
                ChoiceChip(
                  label: Text(category),
                  selected: _category == category,
                  onSelected: (_) => _setFilter(category: category),
                ),
            ],
          ),
          ResultSummary(text: '${_items.length} mặt hàng${lowCount > 0 ? ' · $lowCount sắp hết hàng' : ''}'),
          Expanded(
            child: AsyncStateView(
              loading: _loading,
              error: _error,
              isEmpty: _items.isEmpty,
              onRetry: _load,
              emptyMessage: 'Không tìm thấy hàng hóa phù hợp',
              emptyIcon: Icons.inventory_2_outlined,
              child: RefreshIndicator(
                onRefresh: _load,
                child: ResponsiveItemList(
                  itemCount: _items.length,
                  gridItemHeight: 132,
                  itemBuilder: (context, index) {
                    final item = _items[index];
                    return InventoryItemCard(
                      item: item,
                      canManage: _canManage,
                      onTap: () {
                        if (_canManage) {
                          _openForm(item);
                        } else {
                          _openHistory(item);
                        }
                      },
                      onAction: (action) => _onAction(item, action),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: _canManage
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add),
              label: const Text('Thêm hàng'),
            )
          : null,
    );
  }
}
