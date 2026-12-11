import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_exception.dart';
import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../models/employee.dart';
import '../../services/employee_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive.dart';

/// Màn hình dùng chung cho Thêm mới (employee == null) và Sửa nhân viên.
class EmployeeFormScreen extends StatefulWidget {
  const EmployeeFormScreen({super.key, this.employee});

  final Employee? employee;

  @override
  State<EmployeeFormScreen> createState() => _EmployeeFormScreenState();
}

class _EmployeeFormScreenState extends State<EmployeeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = EmployeeService();

  late final _codeController = TextEditingController(text: widget.employee?.code ?? '');
  late final _nameController = TextEditingController(text: widget.employee?.fullName ?? '');
  late final _positionController = TextEditingController(text: widget.employee?.position ?? '');
  late final _departmentController = TextEditingController(text: widget.employee?.department ?? '');
  late final _phoneController = TextEditingController(text: widget.employee?.phone ?? '');
  late final _emailController = TextEditingController(text: widget.employee?.email ?? '');
  late final _salaryController = TextEditingController(
    text: widget.employee == null ? '' : Formatters.moneyInput(widget.employee!.salary),
  );
  late final _startDateController = TextEditingController(text: Formatters.date(_startDate));

  late DateTime _startDate = widget.employee?.startDate ?? DateTime.now();
  late bool _isActive = widget.employee?.isActive ?? true;
  List<String> _departments = const [];
  bool _saving = false;

  bool get _isEdit => widget.employee != null;

  @override
  void initState() {
    super.initState();
    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    try {
      final departments = await _service.getDepartments();
      final nextCode = _isEdit ? null : await _service.suggestNextCode();
      if (!mounted) return;
      setState(() => _departments = departments);
      if (nextCode != null && _codeController.text.isEmpty) _codeController.text = nextCode;
    } catch (_) {
      // Gợi ý không bắt buộc.
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _codeController,
      _nameController,
      _positionController,
      _departmentController,
      _phoneController,
      _emailController,
      _salaryController,
      _startDateController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final firstDate = DateTime(1990);
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate.isBefore(firstDate) || _startDate.isAfter(now) ? now : _startDate,
      firstDate: firstDate,
      lastDate: now,
      helpText: 'Chọn ngày vào làm',
    );
    if (picked == null) return;
    setState(() {
      _startDate = picked;
      _startDateController.text = Formatters.date(picked);
    });
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final employee = Employee(
      id: widget.employee?.id,
      code: _codeController.text.trim().toUpperCase(),
      fullName: _nameController.text.trim(),
      position: _positionController.text.trim(),
      department: _departmentController.text.trim(),
      phone: _phoneController.text.trim().replaceAll(' ', ''),
      email: _emailController.text.trim(),
      salary: Formatters.parseMoney(_salaryController.text) ?? 0,
      startDate: _startDate,
      isActive: _isActive,
    );

    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await _service.updateEmployee(employee);
      } else {
        await _service.insertEmployee(employee);
      }
      if (!mounted) return;
      showAppSnackBar(
        context,
        _isEdit ? 'Đã cập nhật nhân viên "${employee.fullName}"' : 'Đã thêm nhân viên "${employee.fullName}"',
      );
      Navigator.pop(context, true);
    } on AppException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    } catch (e) {
      if (mounted) showAppSnackBar(context, 'Không thể lưu nhân viên: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Sửa nhân viên' : 'Thêm nhân viên')),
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
                      title: 'Thông tin cá nhân',
                      icon: Icons.person_outline,
                      child: Column(
                        spacing: 16,
                        children: [
                          ResponsiveFieldRow(
                            children: [
                              TextFormField(
                                controller: _codeController,
                                textCapitalization: TextCapitalization.characters,
                                decoration: const InputDecoration(
                                  labelText: 'Mã nhân viên *',
                                  prefixIcon: Icon(Icons.badge_outlined),
                                ),
                                validator: (v) => Validators.code(v, 'Mã nhân viên'),
                              ),
                              TextFormField(
                                controller: _nameController,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                  labelText: 'Họ và tên *',
                                  prefixIcon: Icon(Icons.person_outline),
                                ),
                                validator: Validators.personName,
                              ),
                            ],
                          ),
                          ResponsiveFieldRow(
                            children: [
                              TextFormField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))],
                                decoration: const InputDecoration(
                                  labelText: 'Số điện thoại *',
                                  prefixIcon: Icon(Icons.phone_outlined),
                                ),
                                validator: Validators.phone,
                              ),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                decoration: const InputDecoration(
                                  labelText: 'Email',
                                  prefixIcon: Icon(Icons.email_outlined),
                                ),
                                validator: Validators.email,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SectionCard(
                      title: 'Công việc',
                      icon: Icons.work_outline,
                      child: Column(
                        spacing: 16,
                        children: [
                          ResponsiveFieldRow(
                            children: [
                              TextFormField(
                                controller: _positionController,
                                textCapitalization: TextCapitalization.sentences,
                                decoration: const InputDecoration(
                                  labelText: 'Chức vụ *',
                                  prefixIcon: Icon(Icons.work_outline),
                                ),
                                validator: Validators.required('Chức vụ'),
                              ),
                              SuggestionTextField(
                                controller: _departmentController,
                                label: 'Phòng ban *',
                                icon: Icons.apartment_outlined,
                                suggestions: _departments,
                                validator: Validators.required('Phòng ban'),
                              ),
                            ],
                          ),
                          ResponsiveFieldRow(
                            children: [
                              TextFormField(
                                controller: _salaryController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                decoration: const InputDecoration(
                                  labelText: 'Lương cơ bản *',
                                  suffixText: '₫',
                                  prefixIcon: Icon(Icons.payments_outlined),
                                ),
                                validator: (v) => Validators.money(v, 'Lương'),
                              ),
                              TextFormField(
                                controller: _startDateController,
                                readOnly: true,
                                onTap: _pickStartDate,
                                decoration: const InputDecoration(
                                  labelText: 'Ngày vào làm *',
                                  prefixIcon: Icon(Icons.event_outlined),
                                  suffixIcon: Icon(Icons.arrow_drop_down),
                                ),
                                validator: (_) => _startDate.isAfter(DateTime.now())
                                    ? 'Ngày vào làm không được ở tương lai'
                                    : null,
                              ),
                            ],
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Đang làm việc'),
                            subtitle: Text(_isActive ? 'Nhân viên đang công tác' : 'Nhân viên đã nghỉ việc'),
                            value: _isActive,
                            onChanged: (value) => setState(() => _isActive = value),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.save_outlined),
                      label: Text(_isEdit ? 'Lưu thay đổi' : 'Thêm nhân viên'),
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
