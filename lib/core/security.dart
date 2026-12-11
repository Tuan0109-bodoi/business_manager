import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Băm mật khẩu bằng SHA-256 để không lưu mật khẩu dạng văn bản thô.
String hashPassword(String rawPassword) =>
    sha256.convert(utf8.encode(rawPassword)).toString();
