import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/formatters.dart';
import '../../models/app_user.dart';
import '../../models/sales_order.dart';
import '../../services/sales_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive.dart';
import '../../widgets/sales_order_card.dart';
import 'sales_order_detail_screen.dart';
import 'sales_order_form_screen.dart';

enum _PeriodFilter {
  all('Mọi thời gian', null),
  today('Hôm nay', 0),
  week('7 ngày', 6),
  month('30 ngày', 29);

  const _PeriodFilter(this.label, this.daysBack);

  final String label;
  final int? daysBack;

  DateTime? get from {
    final days = daysBack;
    if (days == null) return null;
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - days);
  }
}

class SalesOrderListScreen extends StatefulWidget {
  const SalesOrderListScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<SalesOrderListScreen> createState() => _SalesOrderListScreenState();
}

class _SalesOrderListScreenState extends State<SalesOrderListScreen> {
  final _service = SalesService();

  List<SalesOrder> _orders = const [];
  String _query = '';
  OrderStatus? _status;
  _PeriodFilter _period = _PeriodFilter.all;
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
      final orders = await _service.getOrders(query: _query, status: _status, from: _period.from);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _orders = orders;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _loading = false;
        _error = 'Không thể tải danh sách hóa đơn.\n$e';
      });
    }
  }

  Future<void> _createOrder() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => SalesOrderFormScreen(user: widget.user)),
    );
    if (created == true) await _load();
  }

  Future<void> _openDetail(SalesOrder order) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => SalesOrderDetailScreen(orderId: order.id!, user: widget.user)),
    );
    if (changed == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final revenue = _orders.where((o) => o.isCompleted).fold<double>(0, (sum, o) => sum + o.total);

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.lg, Spacing.lg, Spacing.xs),
            child: AppSearchField(
              hintText: 'Tìm theo mã hóa đơn, khách hàng, SĐT...',
              onChanged: (value) {
                _query = value;
                _load();
              },
            ),
          ),
          FilterChipBar(
            children: [
              for (final period in _PeriodFilter.values)
                ChoiceChip(
                  label: Text(period.label),
                  selected: _period == period,
                  onSelected: (_) {
                    setState(() => _period = period);
                    _load();
                  },
                ),
              const SizedBox(height: 24, child: VerticalDivider()),
              ChoiceChip(
                label: const Text('Mọi trạng thái'),
                selected: _status == null,
                onSelected: (_) {
                  setState(() => _status = null);
                  _load();
                },
              ),
              for (final status in OrderStatus.values)
                ChoiceChip(
                  label: Text(status.label),
                  selected: _status == status,
                  onSelected: (_) {
                    setState(() => _status = status);
                    _load();
                  },
                ),
            ],
          ),
          ResultSummary(text: '${_orders.length} hóa đơn · Doanh thu ${Formatters.currency(revenue)}'),
          Expanded(
            child: AsyncStateView(
              loading: _loading,
              error: _error,
              isEmpty: _orders.isEmpty,
              onRetry: _load,
              emptyMessage: 'Không có hóa đơn phù hợp',
              emptyIcon: Icons.receipt_long_outlined,
              child: RefreshIndicator(
                onRefresh: _load,
                child: ResponsiveItemList(
                  itemCount: _orders.length,
                  gridItemHeight: 104,
                  itemBuilder: (context, index) {
                    final order = _orders[index];
                    return SalesOrderCard(order: order, onTap: () => _openDetail(order));
                  },
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: widget.user.role.canSell
          ? FloatingActionButton.extended(
              onPressed: _createOrder,
              icon: const Icon(Icons.add_shopping_cart),
              label: const Text('Tạo hóa đơn'),
            )
          : null,
    );
  }
}
