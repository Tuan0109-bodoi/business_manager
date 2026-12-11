import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/validators.dart';
import '../services/auth_service.dart';
import '../widgets/common_widgets.dart';
import 'home_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.authService});

  final AuthService? authService;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  late final AuthService _authService = widget.authService ?? AuthService();

  bool _obscurePassword = true;
  bool _loading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      final user = await _authService.login(
        _usernameController.text.trim(),
        _passwordController.text,
      );
      if (!mounted) return;
      if (user == null) {
        showAppSnackBar(context, 'Tên đăng nhập hoặc mật khẩu không chính xác!', isError: true);
        return;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => HomeShell(user: user)),
      );
    } catch (e) {
      if (mounted) showAppSnackBar(context, 'Không thể đăng nhập: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fillDemoAccount(String username) {
    setState(() {
      _usernameController.text = username;
      _passwordController.text = '123456';
    });
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 960;

    final formPanel = SafeArea(
      child: Stack(
        children: [
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.xl, vertical: Spacing.xxl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: _buildForm(showLogo: !isWide),
              ),
            ),
          ),
          const Positioned(top: Spacing.sm, right: Spacing.sm, child: ThemeModeButton()),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: context.palette.surface,
      body: isWide
          ? Row(
              children: [
                const Expanded(flex: 5, child: _BrandPanel()),
                Expanded(flex: 4, child: formPanel),
              ],
            )
          : formPanel,
    );
  }

  Widget _buildForm({required bool showLogo}) {
    final palette = context.palette;
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showLogo) ...[
              const Align(alignment: Alignment.centerLeft, child: AppLogo(size: 52)),
              const SizedBox(height: Spacing.xl),
            ],
            Semantics(
              header: true,
              child: Text(
                'Chào mừng trở lại',
                style: context.text.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
              ),
            ),
            const SizedBox(height: Spacing.xs),
            Text(
              'Đăng nhập để quản lý kho, nhân sự và bán hàng',
              style: context.text.bodyMedium?.copyWith(color: palette.textMuted),
            ),
            const SizedBox(height: Spacing.xxl),
            TextFormField(
              key: const Key('username_field'),
              controller: _usernameController,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.username],
              decoration: const InputDecoration(
                labelText: 'Tên đăng nhập',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: Validators.username,
            ),
            const SizedBox(height: Spacing.lg),
            TextFormField(
              key: const Key('password_field'),
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(
                labelText: 'Mật khẩu',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                  icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              validator: Validators.password,
              onFieldSubmitted: (_) => _handleLogin(),
            ),
            const SizedBox(height: Spacing.xl),
            FilledButton(
              key: const Key('login_button'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: _loading ? null : _handleLogin,
              child: _loading
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: palette.onBrand),
                    )
                  : const Text('Đăng nhập'),
            ),
            const SizedBox(height: Spacing.xxl),
            Row(
              children: [
                const Expanded(child: Divider()),
                Flexible(
                  flex: 4,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
                    child: Text(
                      'Tài khoản demo · mật khẩu 123456',
                      textAlign: TextAlign.center,
                      style: context.text.labelMedium?.copyWith(color: palette.textMuted),
                    ),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: Spacing.lg),
            Row(
              spacing: Spacing.sm,
              children: [
                for (final (username, role, icon) in const [
                  ('admin', 'Quản trị', Icons.admin_panel_settings_outlined),
                  ('thukho', 'Thủ kho', Icons.inventory_2_outlined),
                  ('banhang', 'Bán hàng', Icons.point_of_sale_outlined),
                ])
                  Expanded(
                    child: _DemoAccountButton(
                      username: username,
                      role: role,
                      icon: icon,
                      selected: _usernameController.text == username,
                      onTap: () => _fillDemoAccount(username),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DemoAccountButton extends StatelessWidget {
  const _DemoAccountButton({
    required this.username,
    required this.role,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String username;
  final String role;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Dùng tài khoản demo $username, vai trò $role',
      excludeSemantics: true,
      child: Material(
        color: selected ? palette.brand.withValues(alpha: 0.1) : palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Spacing.radiusSm + 2),
          side: BorderSide(color: selected ? palette.brand : palette.border, width: selected ? 1.5 : 1),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Spacing.radiusSm + 2),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Spacing.md, horizontal: Spacing.xs),
            child: Column(
              spacing: 2,
              children: [
                Icon(icon, size: 22, color: selected ? palette.brand : palette.textMuted),
                Text(username, style: context.text.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
                Text(role, style: context.text.labelSmall?.copyWith(color: palette.textMuted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    const features = [
      (Icons.inventory_2_outlined, 'Kho hàng thông minh', 'Nhập, xuất, tồn kho và cảnh báo hết hàng tự động'),
      (Icons.groups_outlined, 'Quản lý nhân sự', 'Hồ sơ nhân viên tập trung theo phòng ban'),
      (Icons.point_of_sale_outlined, 'Bán hàng nhanh', 'Tạo hóa đơn trong vài giây, tự động trừ kho'),
      (Icons.insights_outlined, 'Báo cáo trực quan', 'Theo dõi doanh thu theo ngày, theo tháng'),
    ];
    const muted = Color(0xFF94A3B8);

    return Container(
      color: const Color(0xFF0F172A),
      child: Stack(
        children: [
          // Hoạ tiết hình học trang trí (flat, không đổ bóng).
          Positioned(
            right: -120,
            top: -120,
            child: Container(
              width: 360,
              height: 360,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF34D399).withValues(alpha: 0.12), width: 48),
              ),
            ),
          ),
          Positioned(
            left: -60,
            bottom: -80,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF1E293B).withValues(alpha: 0.8),
              ),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(56),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const AppLogo(size: 48),
                        const SizedBox(width: Spacing.md),
                        Text(
                          'BizManager',
                          style: context.text.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 48),
                    Text(
                      'Quản lý doanh nghiệp\ngọn gàng trong một ứng dụng',
                      style: context.text.displaySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: Spacing.lg),
                    Text(
                      'Giải pháp cho doanh nghiệp vừa và nhỏ: kho hàng, nhân sự, bán hàng và báo cáo.',
                      style: context.text.bodyLarge?.copyWith(color: muted, height: 1.6),
                    ),
                    const SizedBox(height: 40),
                    for (final (icon, title, description) in features)
                      Padding(
                        padding: const EdgeInsets.only(bottom: Spacing.xl),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF34D399).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(icon, color: const Color(0xFF34D399), size: 22),
                            ),
                            const SizedBox(width: Spacing.lg),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: context.text.titleSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(description, style: context.text.bodyMedium?.copyWith(color: muted)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
