import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_exception.dart';
import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../models/app_user.dart';
import '../../models/warehouse_item.dart';
import '../../services/warehouse_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive.dart';

/// Màn hình dùng chung cho Thêm mới (item == null) và Sửa hàng hóa.
class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({super.key, this.item, required this.user});

  final WarehouseItem? item;
  final AppUser user;

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = WarehouseService();

  late final _skuController = TextEditingController(text: widget.item?.sku ?? '');
  late final _nameController = TextEditingController(text: widget.item?.name ?? '');
  late final _categoryController = TextEditingController(text: widget.item?.category ?? '');
  late final _unitController = TextEditingController(text: widget.item?.unit ?? 'cái');
  late final _costController = TextEditingController(
    text: widget.item == null ? '' : Formatters.moneyInput(widget.item!.costPrice),
  );
  late final _saleController = TextEditingController(
    text: widget.item == null ? '' : Formatters.moneyInput(widget.item!.salePrice),
  );
  late final _quantityController = TextEditingController(text: '${widget.item?.quantity ?? 0}');
  late final _minStockController = TextEditingController(text: '${widget.item?.minStock ?? 5}');

  List<String> _categories = const [];
  bool _saving = false;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _service.getCategories();
      if (mounted) setState(() => _categories = categories);
    } catch (_) {
      // Không bắt buộc – người dùng vẫn có thể tự nhập danh mục.
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _skuController,
      _nameController,
      _categoryController,
      _unitController,
      _costController,
      _saleController,
      _quantityController,
      _minStockController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _validateSalePrice(String? value) {
    final error = Validators.money(value, 'Giá bán');
    if (error != null) return error;
    final sale = Formatters.parseMoney(value)!;
    final cost = Formatters.parseMoney(_costController.text) ?? 0;
    if (sale < cost) return 'Giá bán không được thấp hơn giá nhập';
    return null;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final item = WarehouseItem(
      id: widget.item?.id,
      sku: _skuController.text.trim().toUpperCase(),
      name: _nameController.text.trim(),
      category: _categoryController.text.trim(),
      unit: _unitController.text.trim(),
      costPrice: Formatters.parseMoney(_costController.text) ?? 0,
      salePrice: Formatters.parseMoney(_saleController.text) ?? 0,
      quantity: _isEdit ? widget.item!.quantity : int.parse(_quantityController.text.trim()),
      minStock: int.parse(_minStockController.text.trim()),
      updatedAt: DateTime.now(),
    );

    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await _service.updateItem(item);
      } else {
        await _service.insertItem(item, createdBy: widget.user.username);
      }
      if (!mounted) return;
      showAppSnackBar(context, _isEdit ? 'Đã cập nhật "${item.name}"' : 'Đã thêm "${item.name}"');
      Navigator.pop(context, true);
    } on AppException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    } catch (e) {
      if (mounted) showAppSnackBar(context, 'Không thể lưu hàng hóa: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final digitsOnly = [FilteringTextInputFormatter.digitsOnly];

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Sửa hàng hóa' : 'Thêm hàng hóa')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    SectionCard(
                      title: 'Thông tin hàng hóa',
                      icon: Icons.info_outline,
                      child: Column(
                        spacing: 16,
                        children: [
                          ResponsiveFieldRow(
                            children: [
                              TextFormField(
                                controller: _skuController,
                                textCapitalization: TextCapitalization.characters,
                                decoration: const InputDecoration(
                                  labelText: 'Mã hàng (SKU) *',
                                  hintText: 'VD: SP013',
                                  prefixIcon: Icon(Icons.qr_code),
                                ),
                                validator: (v) => Validators.code(v, 'Mã hàng'),
                              ),
                              TextFormField(
                                controller: _nameController,
                                textCapitalization: TextCapitalization.sentences,
                                decoration: const InputDecoration(
                                  labelText: 'Tên hàng hóa *',
                                  prefixIcon: Icon(Icons.label_outline),
                                ),
                                validator: Validators.required('Tên hàng hóa'),
                              ),
                            ],
                          ),
                          ResponsiveFieldRow(
                            children: [
                              SuggestionTextField(
                                controller: _categoryController,
                                label: 'Danh mục *',
                                icon: Icons.category_outlined,
                                suggestions: _categories,
                                validator: Validators.required('Danh mục'),
                              ),
                              TextFormField(
                                controller: _unitController,
                                decoration: const InputDecoration(
                                  labelText: 'Đơn vị tính *',
                                  hintText: 'cái, hộp, ram...',
                                  prefixIcon: Icon(Icons.straighten),
                                ),
                                validator: Validators.required('Đơn vị tính'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SectionCard(
                      title: 'Giá & tồn kho',
                      icon: Icons.sell_outlined,
                      child: Column(
                        spacing: 16,
                        children: [
                          ResponsiveFieldRow(
                            children: [
                              TextFormField(
                                controller: _costController,
                                keyboardType: TextInputType.number,
                                inputFormatters: digitsOnly,
                                decoration: const InputDecoration(
                                  labelText: 'Giá nhập *',
                                  suffixText: '₫',
                                  prefixIcon: Icon(Icons.download_outlined),
                                ),
                                validator: (v) => Validators.money(v, 'Giá nhập', allowZero: true),
                              ),
                              TextFormField(
                                controller: _saleController,
                                keyboardType: TextInputType.number,
                                inputFormatters: digitsOnly,
                                decoration: const InputDecoration(
                                  labelText: 'Giá bán *',
                                  suffixText: '₫',
                                  prefixIcon: Icon(Icons.upload_outlined),
                                ),
                                validator: _validateSalePrice,
                              ),
                            ],
                          ),
                          ResponsiveFieldRow(
                            children: [
                              TextFormField(
                                controller: _quantityController,
                                enabled: !_isEdit,
                                keyboardType: TextInputType.number,
                                inputFormatters: digitsOnly,
                                decoration: InputDecoration(
                                  labelText: _isEdit ? 'Tồn kho hiện tại' : 'Tồn đầu kỳ *',
                                  helperText: _isEdit ? 'Thay đổi tồn kho qua chức năng Nhập/Xuất kho' : null,
                                  prefixIcon: const Icon(Icons.inventory_outlined),
                                ),
                                validator: (v) => Validators.integer(v, 'Số lượng', max: 1000000),
                              ),
                              TextFormField(
                                controller: _minStockController,
                                keyboardType: TextInputType.number,
                                inputFormatters: digitsOnly,
                                decoration: const InputDecoration(
                                  labelText: 'Tồn tối thiểu *',
                                  helperText: 'Cảnh báo khi tồn kho ≤ mức này',
                                  prefixIcon: Icon(Icons.warning_amber_outlined),
                                ),
                                validator: (v) => Validators.integer(v, 'Tồn tối thiểu', max: 1000000),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.save_outlined),
                      label: Text(_isEdit ? 'Lưu thay đổi' : 'Thêm hàng hóa'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
