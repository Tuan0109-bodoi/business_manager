import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/app_user.dart';
import '../../models/employee.dart';
import '../../services/employee_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/employee_card.dart';
import '../../widgets/responsive.dart';
import 'employee_form_screen.dart';

class EmployeeListScreen extends StatefulWidget {
  const EmployeeListScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<EmployeeListScreen> createState() => _EmployeeListScreenState();
}

class _EmployeeListScreenState extends State<EmployeeListScreen> {
  final _service = EmployeeService();

  List<Employee> _employees = const [];
  List<String> _departments = const [];
  String _query = '';
  String? _department;
  bool _activeOnly = false;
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
      final employees = await _service.getEmployees(
        query: _query,
        department: _department,
        activeOnly: _activeOnly,
      );
      final departments = await _service.getDepartments();
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _employees = employees;
        _departments = departments;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _loading = false;
        _error = 'Không thể tải danh sách nhân viên.\n$e';
      });
    }
  }

  Future<void> _openForm([Employee? employee]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EmployeeFormScreen(employee: employee)),
    );
    if (saved == true) await _load();
  }

  Future<void> _delete(Employee employee) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Xóa nhân viên',
      message: 'Bạn có chắc muốn xóa nhân viên "${employee.fullName}" (${employee.code})?\n'
          'Thao tác này không thể hoàn tác.',
      confirmText: 'Xóa',
      isDestructive: true,
    );
    if (!confirmed) return;
    try {
      await _service.deleteEmployee(employee.id!);
      if (!mounted) return;
      showAppSnackBar(context, 'Đã xóa nhân viên "${employee.fullName}"');
      await _load();
    } catch (e) {
      if (mounted) showAppSnackBar(context, 'Không thể xóa: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.lg, Spacing.lg, Spacing.xs),
            child: AppSearchField(
              hintText: 'Tìm theo tên, mã NV, số điện thoại, email...',
              onChanged: (value) {
                _query = value;
                _load();
              },
            ),
          ),
          FilterChipBar(
            children: [
              FilterChip(
                label: const Text('Đang làm việc'),
                selected: _activeOnly,
                onSelected: (value) {
                  setState(() => _activeOnly = value);
                  _load();
                },
              ),
              const SizedBox(height: 24, child: VerticalDivider()),
              ChoiceChip(
                label: const Text('Tất cả phòng ban'),
                selected: _department == null,
                onSelected: (_) {
                  setState(() => _department = null);
                  _load();
                },
              ),
              for (final department in _departments)
                ChoiceChip(
                  label: Text(department),
                  selected: _department == department,
                  onSelected: (_) {
                    setState(() => _department = department);
                    _load();
                  },
                ),
            ],
          ),
          ResultSummary(text: '${_employees.length} nhân viên'),
          Expanded(
            child: AsyncStateView(
              loading: _loading,
              error: _error,
              isEmpty: _employees.isEmpty,
              onRetry: _load,
              emptyMessage: 'Không tìm thấy nhân viên phù hợp',
              emptyIcon: Icons.badge_outlined,
              child: RefreshIndicator(
                onRefresh: _load,
                child: ResponsiveItemList(
                  itemCount: _employees.length,
                  gridItemHeight: 124,
                  itemBuilder: (context, index) {
                    final employee = _employees[index];
                    return EmployeeCard(
                      employee: employee,
                      onTap: () => _openForm(employee),
                      onAction: (action) => switch (action) {
                        EmployeeAction.edit => _openForm(employee),
                        EmployeeAction.delete => _delete(employee),
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Thêm nhân viên'),
      ),
    );
  }
}
