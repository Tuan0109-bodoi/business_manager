/// Lỗi nghiệp vụ có thông điệp thân thiện để hiển thị cho người dùng.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}
