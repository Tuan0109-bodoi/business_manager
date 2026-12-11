class Employee {
  const Employee({
    this.id,
    required this.code,
    required this.fullName,
    required this.position,
    required this.department,
    required this.phone,
    this.email = '',
    required this.salary,
    required this.startDate,
    this.isActive = true,
  });

  final int? id;
  final String code;
  final String fullName;
  final String position;
  final String department;
  final String phone;
  final String email;
  final double salary;
  final DateTime startDate;
  final bool isActive;

  Employee copyWith({
    int? id,
    String? code,
    String? fullName,
    String? position,
    String? department,
    String? phone,
    String? email,
    double? salary,
    DateTime? startDate,
    bool? isActive,
  }) {
    return Employee(
      id: id ?? this.id,
      code: code ?? this.code,
      fullName: fullName ?? this.fullName,
      position: position ?? this.position,
      department: department ?? this.department,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      salary: salary ?? this.salary,
      startDate: startDate ?? this.startDate,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'code': code,
      'full_name': fullName,
      'position': position,
      'department': department,
      'phone': phone,
      'email': email,
      'salary': salary,
      'start_date': startDate.toIso8601String(),
      'is_active': isActive ? 1 : 0,
    };
  }

  factory Employee.fromMap(Map<String, dynamic> map) {
    return Employee(
      id: map['id'] as int?,
      code: map['code'] as String? ?? '',
      fullName: map['full_name'] as String? ?? '',
      position: map['position'] as String? ?? '',
      department: map['department'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      email: map['email'] as String? ?? '',
      salary: (map['salary'] as num?)?.toDouble() ?? 0,
      startDate:
          DateTime.tryParse(map['start_date'] as String? ?? '') ?? DateTime.now(),
      isActive: (map['is_active'] as int? ?? 1) == 1,
    );
  }
}
