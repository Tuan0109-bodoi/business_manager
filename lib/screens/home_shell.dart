import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../core/text_utils.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/theme_controller.dart';
import '../widgets/common_widgets.dart';
import '../widgets/responsive.dart';
import 'app_section.dart';
import 'dashboard/dashboard_screen.dart';
import 'employees/employee_list_screen.dart';
import 'inventory/inventory_screen.dart';
import 'login_screen.dart';
import 'reports/report_screen.dart';
import 'sales/sales_order_list_screen.dart';

/// Khung chính sau khi đăng nhập.
/// - Di động (< 600): AppBar + thanh điều hướng dưới.
/// - Tablet: thanh bên thu gọn (biểu tượng + nhãn nhỏ).
/// - Máy tính (≥ 1100): thanh bên mở rộng có logo, menu và thông tin người dùng.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.user});

  final AppUser user;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final List<AppSection> _sections = AppSection.availableFor(widget.user.role);
  int _index = 0;
  bool _inventoryLowStockOnly = false;

  // Tăng mỗi lần chuyển tab để màn hình được tạo lại và tải dữ liệu mới nhất.
  int _pageVersion = 0;

  void _select(int index, {bool lowStockOnly = false}) {
    setState(() {
      _index = index;
      _inventoryLowStockOnly = lowStockOnly;
      _pageVersion++;
    });
  }

  void _goTo(AppSection section, {bool lowStockOnly = false}) {
    final index = _sections.indexOf(section);
    if (index >= 0) _select(index, lowStockOnly: lowStockOnly);
  }

  Widget _buildPage(AppSection section) {
    final user = widget.user;
    return switch (section) {
      AppSection.dashboard => DashboardScreen(
          user: user,
          onNavigate: _goTo,
          onShowLowStock: () => _goTo(AppSection.inventory, lowStockOnly: true),
        ),
      AppSection.inventory => InventoryScreen(user: user, initialLowStockOnly: _inventoryLowStockOnly),
      AppSection.employees => EmployeeListScreen(user: user),
      AppSection.sales => SalesOrderListScreen(user: user),
      AppSection.reports => const ReportScreen(),
    };
  }

  Future<void> _logout() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Đăng xuất',
      message: 'Bạn có chắc muốn đăng xuất khỏi ứng dụng?',
      confirmText: 'Đăng xuất',
      icon: Icons.logout,
    );
    if (!confirmed || !mounted) return;
    await AuthService().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final section = _sections[_index];
    final page = AnimatedSwitcher(
      duration: context.motion(const Duration(milliseconds: 220)),
      switchInCurve: Curves.easeOut,
      child: KeyedSubtree(
        key: ValueKey('${section.name}-$_pageVersion'),
        child: _buildPage(section),
      ),
    );

    if (width < Breakpoints.tablet) {
      return Scaffold(
        appBar: AppBar(
          title: Text(section.label),
          actions: [
            const ThemeModeButton(),
            _UserMenu(user: widget.user, onLogout: _logout, compact: true),
            const SizedBox(width: Spacing.sm),
          ],
        ),
        body: page,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          destinations: [
            for (final s in _sections)
              NavigationDestination(icon: Icon(s.icon), selectedIcon: Icon(s.selectedIcon), label: s.label),
          ],
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          _Sidebar(
            sections: _sections,
            selectedIndex: _index,
            extended: width >= Breakpoints.desktop,
            user: widget.user,
            onSelected: _select,
            onLogout: _logout,
          ),
          Expanded(
            child: Column(
              children: [
                _TopBar(section: section, user: widget.user, onLogout: _logout),
                Expanded(child: page),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.section, required this.user, required this.onLogout});

  final AppSection section;
  final AppUser user;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.surface,
      child: Container(
        height: 76,
        padding: const EdgeInsets.symmetric(horizontal: Spacing.xl),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: palette.border))),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(section.label, style: context.text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  Text(
                    '${section.description} · ${Formatters.date(DateTime.now())}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall?.copyWith(color: palette.textMuted),
                  ),
                ],
              ),
            ),
            const ThemeModeButton(),
            const SizedBox(width: Spacing.sm),
            _UserMenu(user: user, onLogout: onLogout),
          ],
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.sections,
    required this.selectedIndex,
    required this.extended,
    required this.user,
    required this.onSelected,
    required this.onLogout,
  });

  final List<AppSection> sections;
  final int selectedIndex;
  final bool extended;
  final AppUser user;
  final ValueChanged<int> onSelected;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AnimatedContainer(
      duration: context.motion(const Duration(milliseconds: 200)),
      width: extended ? 248 : 88,
      color: palette.sidebar,
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Logo
            SizedBox(
              height: 76,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: extended ? Spacing.lg + 4 : 0),
                child: Row(
                  mainAxisAlignment: extended ? MainAxisAlignment.start : MainAxisAlignment.center,
                  children: [
                    const AppLogo(size: 40),
                    if (extended) ...[
                      const SizedBox(width: Spacing.md),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'BizManager',
                              style: context.text.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'Quản lý doanh nghiệp',
                              style: context.text.labelSmall?.copyWith(color: palette.sidebarText),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Divider(color: Colors.white.withValues(alpha: 0.08)),
            const SizedBox(height: Spacing.md),
            if (extended)
              Padding(
                padding: const EdgeInsets.fromLTRB(Spacing.xl, 0, Spacing.xl, Spacing.sm),
                child: Text(
                  'MENU',
                  style: context.text.labelSmall?.copyWith(
                    color: palette.sidebarText.withValues(alpha: 0.7),
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            for (var i = 0; i < sections.length; i++)
              _SidebarItem(
                section: sections[i],
                selected: i == selectedIndex,
                extended: extended,
                onTap: () => onSelected(i),
              ),
            const Spacer(),
            Divider(color: Colors.white.withValues(alpha: 0.08)),
            Padding(
              padding: const EdgeInsets.all(Spacing.md),
              child: extended
                  ? Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: palette.sidebarActive.withValues(alpha: 0.2),
                          foregroundColor: palette.sidebarActive,
                          child: Text(TextUtils.initials(user.fullName), style: const TextStyle(fontSize: 13)),
                        ),
                        const SizedBox(width: Spacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.bodyMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                              ),
                              Text(
                                user.role.label,
                                style: context.text.labelSmall?.copyWith(color: palette.sidebarText),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Đăng xuất',
                          onPressed: onLogout,
                          icon: Icon(Icons.logout, color: palette.sidebarText),
                        ),
                      ],
                    )
                  : IconButton(
                      tooltip: 'Đăng xuất',
                      onPressed: onLogout,
                      icon: Icon(Icons.logout, color: palette.sidebarText),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.section,
    required this.selected,
    required this.extended,
    required this.onTap,
  });

  final AppSection section;
  final bool selected;
  final bool extended;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final foreground = selected ? palette.sidebarActive : palette.sidebarText;
    final background = selected ? Colors.white.withValues(alpha: 0.08) : Colors.transparent;

    final content = extended
        ? Row(
            children: [
              Icon(selected ? section.selectedIcon : section.icon, color: foreground, size: 22),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Text(
                  section.label,
                  style: context.text.bodyMedium?.copyWith(
                    color: selected ? Colors.white : palette.sidebarText,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (selected) Container(width: 6, height: 6, decoration: BoxDecoration(color: foreground, shape: BoxShape.circle)),
            ],
          )
        : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 2,
            children: [
              Icon(selected ? section.selectedIcon : section.icon, color: foreground, size: 22),
              Text(
                section.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelSmall?.copyWith(
                  color: selected ? Colors.white : palette.sidebarText,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          );

    return Semantics(
      button: true,
      selected: selected,
      label: section.label,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: 2),
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(Spacing.radiusSm + 2),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(Spacing.radiusSm + 2),
            hoverColor: Colors.white.withValues(alpha: 0.05),
            child: SizedBox(
              height: extended ? 48 : 60,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: extended ? Spacing.md : Spacing.xs),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Logo ứng dụng (khối vuông emerald + biểu tượng).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF059669),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(Icons.business_center_rounded, color: Colors.white, size: size * 0.55),
    );
  }
}

/// Nút chuyển chế độ Sáng / Tối / Theo hệ thống.
class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key});

  static const _options = [
    (ThemeMode.light, 'Giao diện sáng', Icons.light_mode_outlined),
    (ThemeMode.dark, 'Giao diện tối', Icons.dark_mode_outlined),
    (ThemeMode.system, 'Theo hệ thống', Icons.brightness_auto_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance,
      builder: (context, mode, _) {
        final current = _options.firstWhere((o) => o.$1 == mode);
        return PopupMenuButton<ThemeMode>(
          tooltip: 'Chế độ giao diện: ${current.$2}',
          icon: Icon(current.$3),
          position: PopupMenuPosition.under,
          onSelected: ThemeController.instance.setMode,
          itemBuilder: (_) => [
            for (final (value, label, icon) in _options)
              CheckedPopupMenuItem(
                value: value,
                checked: value == mode,
                child: Row(spacing: Spacing.md, children: [Icon(icon, size: 20), Text(label)]),
              ),
          ],
        );
      },
    );
  }
}

class _UserMenu extends StatelessWidget {
  const _UserMenu({required this.user, required this.onLogout, this.compact = false});

  final AppUser user;
  final VoidCallback onLogout;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return PopupMenuButton<String>(
      tooltip: 'Tài khoản ${user.fullName}',
      position: PopupMenuPosition.under,
      onSelected: (value) {
        if (value == 'logout') onLogout();
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(user.fullName, style: TextStyle(fontWeight: FontWeight.w700, color: palette.textPrimary)),
            subtitle: Text('${user.username} · ${user.role.label}', style: TextStyle(color: palette.textMuted)),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'logout',
          child: Row(
            spacing: Spacing.md,
            children: [Icon(Icons.logout, color: palette.danger), const Text('Đăng xuất')],
          ),
        ),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: Spacing.xs),
        decoration: compact
            ? null
            : BoxDecoration(
                border: Border.all(color: palette.border),
                borderRadius: BorderRadius.circular(Spacing.radius),
              ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: Spacing.sm,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: palette.brand.withValues(alpha: 0.14),
              foregroundColor: palette.brand,
              child: Text(TextUtils.initials(user.fullName), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
            if (!compact)
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.fullName, style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  Text(user.role.label, style: context.text.labelSmall?.copyWith(color: palette.textMuted)),
                ],
              ),
            Icon(Icons.expand_more, size: 18, color: palette.textMuted),
          ],
        ),
      ),
    );
  }
}
