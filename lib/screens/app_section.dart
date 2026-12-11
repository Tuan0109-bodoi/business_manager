import 'package:flutter/material.dart';

import '../models/app_user.dart';

/// Các phân hệ chính của ứng dụng (mục điều hướng).
enum AppSection {
  dashboard('Tổng quan', 'Bức tranh hoạt động kinh doanh hôm nay', Icons.space_dashboard_outlined, Icons.space_dashboard),
  inventory('Kho hàng', 'Theo dõi nhập, xuất và tồn kho', Icons.inventory_2_outlined, Icons.inventory_2),
  employees('Nhân sự', 'Hồ sơ nhân viên theo phòng ban', Icons.groups_outlined, Icons.groups),
  sales('Bán hàng', 'Tạo và quản lý hóa đơn bán hàng', Icons.point_of_sale_outlined, Icons.point_of_sale),
  reports('Báo cáo', 'Thống kê doanh thu theo ngày và tháng', Icons.insights_outlined, Icons.insights);

  const AppSection(this.label, this.description, this.icon, this.selectedIcon);

  final String label;
  final String description;
  final IconData icon;
  final IconData selectedIcon;

  /// Danh sách phân hệ mà vai trò được phép truy cập.
  static List<AppSection> availableFor(UserRole role) => [
        AppSection.dashboard,
        AppSection.inventory,
        if (role.canManageEmployees) AppSection.employees,
        if (role.canSell) AppSection.sales,
        if (role.canViewReports) AppSection.reports,
      ];
}
