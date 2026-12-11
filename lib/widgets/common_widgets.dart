import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Thông báo nhanh ở cuối màn hình (kèm biểu tượng để không chỉ dựa vào màu).
void showAppSnackBar(BuildContext context, String message, {bool isError = false}) {
  final palette = context.palette;
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      backgroundColor: isError ? palette.danger : const Color(0xFF0F172A),
      duration: Duration(seconds: isError ? 4 : 3),
      content: Row(
        spacing: Spacing.md,
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: isError ? Colors.white : const Color(0xFF34D399),
          ),
          Expanded(child: Text(message, style: const TextStyle(color: Colors.white))),
        ],
      ),
    ),
  );
}

/// Hộp thoại xác nhận trước các thao tác quan trọng (xóa, hủy, đăng xuất...).
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmText = 'Xác nhận',
  String cancelText = 'Hủy',
  bool isDestructive = false,
  IconData? icon,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final palette = dialogContext.palette;
      final color = isDestructive ? palette.danger : palette.brand;
      return AlertDialog(
        icon: Container(
          padding: const EdgeInsets.all(Spacing.md),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: Icon(
            icon ?? (isDestructive ? Icons.warning_amber_rounded : Icons.help_outline),
            color: color,
            size: 28,
          ),
        ),
        title: Text(title, textAlign: TextAlign.center),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Text(message, style: TextStyle(color: palette.textMuted, height: 1.5)),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(Spacing.xl, 0, Spacing.xl, Spacing.xl),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(cancelText),
          ),
          FilledButton(
            style: isDestructive
                ? FilledButton.styleFrom(backgroundColor: palette.danger, foregroundColor: Colors.white)
                : null,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(confirmText),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

/// Giới hạn chiều rộng nội dung và lề ngang thích ứng trên màn hình lớn.
class PageContainer extends StatelessWidget {
  const PageContainer({super.key, required this.child, this.maxWidth = 1400});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, required this.color, this.icon});

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: Spacing.xs,
        children: [
          if (icon != null) ExcludeSemantics(child: Icon(icon, size: 14, color: color)),
          Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600, height: 1.3),
          ),
        ],
      ),
    );
  }
}

/// Ô vuông bo góc chứa biểu tượng (dùng trong thẻ, danh sách).
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, required this.color, this.size = 44});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Spacing.radiusSm + 2),
      ),
      child: ExcludeSemantics(child: Icon(icon, color: color, size: size * 0.5)),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.message, this.icon = Icons.inbox_outlined, this.action});

  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Spacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: Spacing.md,
          children: [
            Container(
              padding: const EdgeInsets.all(Spacing.lg + 4),
              decoration: BoxDecoration(color: palette.surfaceMuted, shape: BoxShape.circle),
              child: Icon(icon, size: 40, color: palette.textMuted),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: context.text.bodyLarge?.copyWith(color: palette.textMuted, height: 1.5),
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.cloud_off_outlined,
      message: message,
      action: onRetry == null
          ? null
          : FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Thử lại')),
    );
  }
}

/// Chọn hiển thị: đang tải / lỗi / rỗng / nội dung.
class AsyncStateView extends StatelessWidget {
  const AsyncStateView({
    super.key,
    required this.loading,
    required this.error,
    required this.isEmpty,
    required this.child,
    this.onRetry,
    this.emptyMessage = 'Không có dữ liệu',
    this.emptyIcon = Icons.inbox_outlined,
  });

  final bool loading;
  final String? error;
  final bool isEmpty;
  final Widget child;
  final VoidCallback? onRetry;
  final String emptyMessage;
  final IconData emptyIcon;

  @override
  Widget build(BuildContext context) {
    final Widget content;
    final errorMessage = error;
    if (loading) {
      content = const Center(key: ValueKey('loading'), child: CircularProgressIndicator());
    } else if (errorMessage != null) {
      content = ErrorView(key: const ValueKey('error'), message: errorMessage, onRetry: onRetry);
    } else if (isEmpty) {
      content = EmptyState(key: const ValueKey('empty'), message: emptyMessage, icon: emptyIcon);
    } else {
      content = KeyedSubtree(key: const ValueKey('content'), child: child);
    }
    return AnimatedSwitcher(duration: context.motion(const Duration(milliseconds: 200)), child: content);
  }
}

/// Thẻ có tiêu đề dùng để nhóm nội dung.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.icon,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? trailing;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg + 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  IconTile(icon: icon!, color: palette.brand, size: 36),
                  const SizedBox(width: Spacing.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(title, style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      ),
                      if (subtitle != null)
                        Text(subtitle!, style: context.text.bodySmall?.copyWith(color: palette.textMuted)),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: Spacing.lg),
            child,
          ],
        ),
      ),
    );
  }
}

/// Ô thống kê (KPI) trên Dashboard / Báo cáo.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.caption,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final String? caption;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: onTap != null,
      label: '$label: $value${caption == null ? '' : ', $caption'}',
      excludeSemantics: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              // Vạch màu nhấn ở cạnh trái – nhận diện nhanh loại chỉ số.
              Positioned(left: 0, top: 0, bottom: 0, child: Container(width: 4, color: color)),
              Padding(
                padding: const EdgeInsets.fromLTRB(Spacing.lg + 4, Spacing.lg, Spacing.lg, Spacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodyMedium?.copyWith(
                              color: palette.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        IconTile(icon: icon, color: color, size: 36),
                      ],
                    ),
                    const SizedBox(height: Spacing.sm),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        style: context.text.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: tabularFigures,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                    if (caption != null)
                      Row(
                        spacing: Spacing.xs,
                        children: [
                          Flexible(
                            child: Text(
                              caption!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.bodySmall?.copyWith(color: palette.textMuted),
                            ),
                          ),
                          if (onTap != null) Icon(Icons.arrow_forward, size: 14, color: palette.textMuted),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hàng chip lọc cuộn ngang.
class FilterChipBar extends StatelessWidget {
  const FilterChipBar({super.key, required this.children, this.padding});

  final List<Widget> children;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding ?? const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.xs),
      child: Row(spacing: Spacing.sm, children: children),
    );
  }
}

/// Thanh tìm kiếm có nút xóa nhanh.
class AppSearchField extends StatefulWidget {
  const AppSearchField({super.key, required this.hintText, required this.onChanged});

  final String hintText;
  final ValueChanged<String> onChanged;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    setState(() {});
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: widget.hintText,
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(tooltip: 'Xóa tìm kiếm', icon: const Icon(Icons.close), onPressed: _clear),
      ),
      onChanged: (value) {
        setState(() {});
        widget.onChanged(value);
      },
    );
  }
}

/// Dòng tóm tắt kết quả phía trên danh sách.
class ResultSummary extends StatelessWidget {
  const ResultSummary({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.xs, Spacing.lg, Spacing.sm),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: context.text.bodyMedium?.copyWith(color: context.palette.textMuted, fontFeatures: tabularFigures),
        ),
      ),
    );
  }
}

/// Ô nhập có menu gợi ý các giá trị đã có (danh mục, phòng ban...).
class SuggestionTextField extends StatelessWidget {
  const SuggestionTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.suggestions,
    this.icon,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final List<String> suggestions;
  final IconData? icon;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon == null ? null : Icon(icon),
        suffixIcon: suggestions.isEmpty
            ? null
            : PopupMenuButton<String>(
                tooltip: 'Chọn giá trị có sẵn',
                icon: const Icon(Icons.arrow_drop_down),
                onSelected: (value) => controller.text = value,
                itemBuilder: (_) => [
                  for (final s in suggestions) PopupMenuItem(value: s, child: Text(s)),
                ],
              ),
      ),
      validator: validator,
    );
  }
}
