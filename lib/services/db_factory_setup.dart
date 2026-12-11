// Chọn cách khởi tạo SQLite theo nền tảng:
// - Web: SQLite chạy bằng WebAssembly (lưu trong IndexedDB của trình duyệt).
// - Windows/macOS/Linux: SQLite qua FFI.
// - Android/iOS: dùng plugin sqflite mặc định.
export 'db_factory_setup_io.dart' if (dart.library.js_interop) 'db_factory_setup_web.dart';
