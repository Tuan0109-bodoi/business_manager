import 'package:business_manager/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Đăng nhập: báo lỗi khi bỏ trống thông tin', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    await tester.tap(find.byKey(const Key('login_button')));
    await tester.pump();

    expect(find.text('Vui lòng nhập tên đăng nhập'), findsOneWidget);
    expect(find.text('Vui lòng nhập mật khẩu'), findsOneWidget);
  });

  testWidgets('Đăng nhập: báo lỗi khi mật khẩu quá ngắn', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    await tester.enterText(find.byKey(const Key('username_field')), 'admin');
    await tester.enterText(find.byKey(const Key('password_field')), '123');
    await tester.tap(find.byKey(const Key('login_button')));
    await tester.pump();

    expect(find.text('Mật khẩu phải có ít nhất 6 ký tự'), findsOneWidget);
  });

  testWidgets('Đăng nhập: chọn tài khoản demo tự điền thông tin', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    await tester.ensureVisible(find.text('thukho'));
    await tester.tap(find.text('thukho'));
    await tester.pump();

    final username = tester.widget<TextFormField>(find.byKey(const Key('username_field')));
    final password = tester.widget<TextFormField>(find.byKey(const Key('password_field')));
    expect(username.controller?.text, 'thukho');
    expect(password.controller?.text, '123456');
  });
}
