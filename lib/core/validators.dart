import 'formatters.dart';

/// Các hàm kiểm tra hợp lệ dữ liệu đầu vào dùng cho TextFormField.validator.
class Validators {
  Validators._();

  static final RegExp _phone = RegExp(r'^(0|\+84)(3|5|7|8|9)\d{8}$');
  static final RegExp _email = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');
  static final RegExp _code = RegExp(r'^[A-Za-z0-9_-]{2,20}$');
  static final RegExp _digit = RegExp(r'\d');

  static String? Function(String?) required(String fieldName) {
    return (value) => (value == null || value.trim().isEmpty)
        ? '$fieldName không được để trống'
        : null;
  }

  static String? username(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Vui lòng nhập tên đăng nhập';
    if (text.length < 3) return 'Tên đăng nhập phải có ít nhất 3 ký tự';
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Vui lòng nhập mật khẩu';
    if (text.length < 6) return 'Mật khẩu phải có ít nhất 6 ký tự';
    return null;
  }

  /// Mã định danh (mã hàng, mã nhân viên): 2–20 ký tự chữ, số, "-" hoặc "_".
  static String? code(String? value, String fieldName) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return '$fieldName không được để trống';
    if (!_code.hasMatch(text)) {
      return '$fieldName chỉ gồm 2–20 ký tự chữ, số, "-" hoặc "_"';
    }
    return null;
  }

  static String? personName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Họ tên không được để trống';
    if (text.length < 2) return 'Họ tên quá ngắn';
    if (_digit.hasMatch(text)) return 'Họ tên không được chứa chữ số';
    return null;
  }

  static String? phone(String? value, {bool isRequired = true}) {
    final text = value?.trim().replaceAll(' ', '') ?? '';
    if (text.isEmpty) {
      return isRequired ? 'Số điện thoại không được để trống' : null;
    }
    if (!_phone.hasMatch(text)) {
      return 'Số điện thoại không hợp lệ (VD: 0901234567)';
    }
    return null;
  }

  static String? email(String? value, {bool isRequired = false}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return isRequired ? 'Email không được để trống' : null;
    if (!_email.hasMatch(text)) return 'Email không hợp lệ';
    return null;
  }

  static String? money(String? value, String fieldName, {bool allowZero = false}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName không được để trống';
    }
    final number = Formatters.parseMoney(value);
    if (number == null) return '$fieldName không hợp lệ';
    if (number < 0 || (!allowZero && number == 0)) {
      return '$fieldName phải lớn hơn 0';
    }
    if (number > 1e12) return '$fieldName quá lớn';
    return null;
  }

  static String? integer(String? value, String fieldName, {int min = 0, int? max}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName không được để trống';
    }
    final number = int.tryParse(value.trim());
    if (number == null) return '$fieldName phải là số nguyên';
    if (number < min) return '$fieldName phải lớn hơn hoặc bằng $min';
    if (max != null && number > max) return '$fieldName không được vượt quá $max';
    return null;
  }
}
