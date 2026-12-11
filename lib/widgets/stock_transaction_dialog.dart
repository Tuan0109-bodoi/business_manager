import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/validators.dart';
import '../models/stock_transaction.dart';
import '../models/warehouse_item.dart';

class StockTransactionInput {
  const StockTransactionInput({required this.type, required this.quantity, required this.note});

  final StockTransactionType type;
  final int quantity;
  final String note;
}

/// Hộp thoại nhập/xuất kho. Trả về null nếu người dùng hủy.
Future<StockTransactionInput?> showStockTransactionDialog(
  BuildContext context, {
  required WarehouseItem item,
  StockTransactionType initialType = StockTransactionType.stockIn,
}) {
  return showDialog<StockTransactionInput>(
    context: context,
    builder: (_) => _StockTransactionDialog(item: item, initialType: initialType),
  );
}

class _StockTransactionDialog extends StatefulWidget {
  const _StockTransactionDialog({required this.item, required this.initialType});

  final WarehouseItem item;
  final StockTransactionType initialType;

  @override
  State<_StockTransactionDialog> createState() => _StockTransactionDialogState();
}

class _StockTransactionDialogState extends State<_StockTransactionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _noteController = TextEditingController();
  late StockTransactionType _type = widget.initialType;

  @override
  void dispose() {
    _quantityController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String? _validateQuantity(String? value) {
    final error = Validators.integer(value, 'Số lượng', min: 1);
    if (error != null) return error;
    final quantity = int.parse(value!.trim());
    if (_type == StockTransactionType.stockOut && quantity > widget.item.quantity) {
      return 'Vượt quá tồn kho (còn ${widget.item.quantity} ${widget.item.unit})';
    }
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      StockTransactionInput(
        type: _type,
        quantity: int.parse(_quantityController.text.trim()),
        note: _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return AlertDialog(
      title: Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                Text('Tồn hiện tại: ${item.quantity} ${item.unit}'),
                SegmentedButton<StockTransactionType>(
                  segments: const [
                    ButtonSegment(
                      value: StockTransactionType.stockIn,
                      label: Text('Nhập kho'),
                      icon: Icon(Icons.south_west),
                    ),
                    ButtonSegment(
                      value: StockTransactionType.stockOut,
                      label: Text('Xuất kho'),
                      icon: Icon(Icons.north_east),
                    ),
                  ],
                  selected: {_type},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) => setState(() => _type = selection.first),
                ),
                TextFormField(
                  controller: _quantityController,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: 'Số lượng *',
                    suffixText: item.unit,
                    prefixIcon: const Icon(Icons.numbers),
                  ),
                  validator: _validateQuantity,
                  onFieldSubmitted: (_) => _submit(),
                ),
                TextFormField(
                  controller: _noteController,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú',
                    hintText: 'VD: Nhập từ nhà cung cấp ABC',
                    prefixIcon: Icon(Icons.notes),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(onPressed: _submit, child: Text('Xác nhận ${_type.label.toLowerCase()}')),
      ],
    );
  }
}
