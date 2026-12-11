import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_theme.dart';
import 'models/app_user.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'services/db_factory_setup.dart';
import 'services/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setupDatabaseFactory();
  await ThemeController.instance.load();

  AppUser? user;
  try {
    user = await AuthService().restoreSession();
  } catch (e) {
    debugPrint('Không thể khôi phục phiên đăng nhập: $e');
  }

  runApp(BusinessManagerApp(initialUser: user));
}

class BusinessManagerApp extends StatelessWidget {
  const BusinessManagerApp({super.key, this.initialUser});

  final AppUser? initialUser;

  @override
  Widget build(BuildContext context) {
    final user = initialUser;
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance,
      builder: (context, mode, _) => MaterialApp(
        title: 'Quản lý Doanh nghiệp',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        locale: const Locale('vi'),
        supportedLocales: const [Locale('vi'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: user == null ? const LoginScreen() : HomeShell(user: user),
      ),
    );
  }
}
