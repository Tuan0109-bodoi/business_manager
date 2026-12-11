import 'package:intl/intl.dart';

/// Định dạng tiền tệ, số và ngày tháng theo kiểu Việt Nam.
class Formatters {
  Formatters._();

  static final NumberFormat _currency =
      NumberFormat.currency(locale: 'vi_VN', symbol: '₫', decimalDigits: 0);
  static final NumberFormat _number = NumberFormat.decimalPattern('vi_VN');
  static final DateFormat _date = DateFormat('dd/MM/yyyy');
  static final DateFormat _dateTime = DateFormat('dd/MM/yyyy HH:mm');

  static String currency(num value) => _currency.format(value);

  static String number(num value) => _number.format(value);

  static String date(DateTime value) => _date.format(value);

  static String dateTime(DateTime value) => _dateTime.format(value);

  /// Rút gọn số tiền lớn: 1.500.000 → "1,5 tr".
  static String compactCurrency(num value) {
    final abs = value.abs();
    if (abs >= 1e9) return '${_oneDecimal(value / 1e9)} tỷ';
    if (abs >= 1e6) return '${_oneDecimal(value / 1e6)} tr';
    if (abs >= 1e3) return '${_oneDecimal(value / 1e3)}k';
    return value.toStringAsFixed(0);
  }

  static String _oneDecimal(num value) {
    final text = value.toStringAsFixed(1);
    if (text.endsWith('.0')) return text.substring(0, text.length - 2);
    return text.replaceAll('.', ',');
  }

  /// Chuyển chuỗi người dùng nhập ("1.500.000", "1500000 ₫") thành số.
  static double? parseMoney(String? input) {
    if (input == null) return null;
    final cleaned = input.replaceAll(RegExp(r'[.,\s₫đ]'), '');
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }

  /// Giá trị tiền hiển thị trong ô nhập liệu (không có dấu phân cách).
  static String moneyInput(num value) => value.toStringAsFixed(0);
}
