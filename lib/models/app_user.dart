/// Vai trò người dùng – dùng để phân quyền chức năng.
enum UserRole {
  admin('admin', 'Quản trị viên'),
  warehouse('warehouse', 'Thủ kho'),
  sales('sales', 'Nhân viên bán hàng');

  const UserRole(this.value, this.label);

  final String value;
  final String label;

  static UserRole fromValue(String? value) => UserRole.values.firstWhere(
        (role) => role.value == value,
        orElse: () => UserRole.sales,
      );

  bool get canManageEmployees => this == UserRole.admin;

  bool get canManageInventory =>
      this == UserRole.admin || this == UserRole.warehouse;

  bool get canSell => this == UserRole.admin || this == UserRole.sales;

  bool get canViewReports => this == UserRole.admin;

  bool get canViewRevenue => this == UserRole.admin || this == UserRole.sales;

  bool get canDeleteOrders => this == UserRole.admin;
}

class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
  });

  final int id;
  final String username;
  final String fullName;
  final UserRole role;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'full_name': fullName,
      'role': role.value,
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'] as int? ?? 0,
      username: map['username'] as String? ?? '',
      fullName: map['full_name'] as String? ?? '',
      role: UserRole.fromValue(map['role'] as String?),
    );
  }
}
