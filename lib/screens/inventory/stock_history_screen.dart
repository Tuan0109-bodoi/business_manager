import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/formatters.dart';
import '../../models/stock_transaction.dart';
import '../../models/warehouse_item.dart';
import '../../services/warehouse_service.dart';
import '../../widgets/common_widgets.dart';

enum _TypeFilter { all, stockIn, stockOut }

/// Lịch sử nhập/xuất kho – của toàn bộ kho hoặc của một mặt hàng.
class StockHistoryScreen extends StatefulWidget {
  const StockHistoryScreen({super.key, this.item});

  final WarehouseItem? item;

  @override
  State<StockHistoryScreen> createState() => _StockHistoryScreenState();
}

class _StockHistoryScreenState extends State<StockHistoryScreen> {
  final _service = WarehouseService();

  List<StockTransaction> _transactions = const [];
  _TypeFilter _filter = _TypeFilter.all;
  String _query = '';
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    try {
      final transactions = await _service.getTransactions(
        itemId: widget.item?.id,
        query: _query,
        type: switch (_filter) {
          _TypeFilter.all => null,
          _TypeFilter.stockIn => StockTransactionType.stockIn,
          _TypeFilter.stockOut => StockTransactionType.stockOut,
        },
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _transactions = transactions;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _loading = false;
        _error = 'Không thể tải lịch sử kho.\n$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Scaffold(
      appBar: AppBar(title: Text(item == null ? 'Lịch sử nhập/xuất kho' : 'Lịch sử: ${item.name}')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    if (item == null)
                      AppSearchField(
                        hintText: 'Tìm theo tên hàng, ghi chú, người thực hiện...',
                        onChanged: (value) {
                          _query = value;
                          _load();
                        },
                      ),
                    SegmentedButton<_TypeFilter>(
                      segments: const [
                        ButtonSegment(value: _TypeFilter.all, label: Text('Tất cả')),
                        ButtonSegment(value: _TypeFilter.stockIn, label: Text('Nhập kho'), icon: Icon(Icons.south_west)),
                        ButtonSegment(value: _TypeFilter.stockOut, label: Text('Xuất kho'), icon: Icon(Icons.north_east)),
                      ],
                      selected: {_filter},
                      showSelectedIcon: false,
                      onSelectionChanged: (selection) {
                        setState(() => _filter = selection.first);
                        _load();
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: AsyncStateView(
                  loading: _loading,
                  error: _error,
                  isEmpty: _transactions.isEmpty,
                  onRetry: _load,
                  emptyMessage: 'Chưa có giao dịch nhập/xuất nào',
                  emptyIcon: Icons.history,
                  child: RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                      itemCount: _transactions.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) => _TransactionTile(transaction: _transactions[index]),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.transaction});

  final StockTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final isIn = transaction.isStockIn;
    final palette = context.palette;
    final color = isIn ? palette.success : palette.warning;
    final subtitle = [
      if (transaction.note.isNotEmpty) transaction.note,
      '${Formatters.dateTime(transaction.createdAt)} · ${transaction.createdBy}',
    ].join('\n');

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.xs),
        leading: IconTile(icon: isIn ? Icons.south_west : Icons.north_east, color: color, size: 40),
        title: Text(
          transaction.itemName ?? 'Hàng hóa #${transaction.itemId}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(subtitle, style: TextStyle(color: palette.textMuted)),
        isThreeLine: transaction.note.isNotEmpty,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${isIn ? '+' : '−'}${transaction.quantity} ${transaction.itemUnit ?? ''}',
              style: context.text.titleSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
                fontFeatures: tabularFigures,
              ),
            ),
            Text(transaction.type.label, style: context.text.labelSmall?.copyWith(color: palette.textMuted)),
          ],
        ),
      ),
    );
  }
}
