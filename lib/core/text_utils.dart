/// Tiện ích xử lý chuỗi tiếng Việt (tìm kiếm không dấu, lấy chữ viết tắt).
class TextUtils {
  TextUtils._();

  static const Map<String, String> _diacriticGroups = {
    'a': 'àáạảãâầấậẩẫăằắặẳẵ',
    'e': 'èéẹẻẽêềếệểễ',
    'i': 'ìíịỉĩ',
    'o': 'òóọỏõôồốộổỗơờớợởỡ',
    'u': 'ùúụủũưừứựửữ',
    'y': 'ỳýỵỷỹ',
    'd': 'đ',
  };

  static final Map<int, String> _diacriticMap = _buildDiacriticMap();

  static Map<int, String> _buildDiacriticMap() {
    final map = <int, String>{};
    _diacriticGroups.forEach((base, chars) {
      for (final rune in chars.runes) {
        map[rune] = base;
      }
    });
    return map;
  }

  /// Chuyển về chữ thường và bỏ dấu: "Nguyễn Văn Đức" → "nguyen van duc".
  static String normalize(String input) {
    final buffer = StringBuffer();
    for (final rune in input.toLowerCase().trim().runes) {
      buffer.write(_diacriticMap[rune] ?? String.fromCharCode(rune));
    }
    return buffer.toString();
  }

  /// Trả về true nếu [query] (không phân biệt dấu, hoa/thường) nằm trong
  /// một trong các [fields]. Query rỗng luôn khớp.
  static bool matches(String query, List<String?> fields) {
    final normalizedQuery = normalize(query);
    if (normalizedQuery.isEmpty) return true;
    return fields.any(
      (field) => field != null && normalize(field).contains(normalizedQuery),
    );
  }

  /// Lấy chữ viết tắt từ họ tên: "Nguyễn Văn An" → "VA".
  static String initials(String fullName) {
    final parts =
        fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[parts.length - 2][0] + parts.last[0]).toUpperCase();
  }
}
