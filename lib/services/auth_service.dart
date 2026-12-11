import 'package:shared_preferences/shared_preferences.dart';

import '../core/security.dart';
import '../models/app_user.dart';
import 'database_helper.dart';

/// Xác thực tài khoản và lưu phiên đăng nhập bằng SharedPreferences.
class AuthService {
  AuthService({DatabaseHelper? db}) : _db = db ?? DatabaseHelper.instance;

  static const String _sessionKey = 'session_user_id';

  final DatabaseHelper _db;

  /// Trả về người dùng nếu đúng tài khoản/mật khẩu, ngược lại trả về null.
  Future<AppUser?> login(String username, String password) async {
    final db = await _db.database;
    final rows = await db.query(
      'users',
      where: 'username = ? AND password_hash = ?',
      whereArgs: [username.trim().toLowerCase(), hashPassword(password)],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final user = AppUser.fromMap(rows.first);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_sessionKey, user.id);
    return user;
  }

  /// Khôi phục phiên đăng nhập trước đó (nếu có).
  Future<AppUser?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt(_sessionKey);
    if (userId == null) return null;

    final db = await _db.database;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [userId], limit: 1);
    if (rows.isEmpty) {
      await prefs.remove(_sessionKey);
      return null;
    }
    return AppUser.fromMap(rows.first);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }
}
