import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/text_utils.dart';
import '../models/employee.dart';
import 'common_widgets.dart';

enum EmployeeAction { edit, delete }

class EmployeeCard extends StatelessWidget {
  const EmployeeCard({
    super.key,
    required this.employee,
    required this.onTap,
    required this.onAction,
  });

  final Employee employee;
  final VoidCallback onTap;
  final ValueChanged<EmployeeAction> onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final avatarColors = [palette.brand, palette.info, palette.purple, palette.warning];
    final color = employee.isActive
        ? avatarColors[employee.code.hashCode.abs() % avatarColors.length]
        : palette.textMuted;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.md, Spacing.xs, Spacing.md),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: color.withValues(alpha: 0.14),
                foregroundColor: color,
                child: Text(
                  TextUtils.initials(employee.fullName),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            employee.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (!employee.isActive) ...[
                          const SizedBox(width: Spacing.sm),
                          StatusBadge(label: 'Đã nghỉ', color: palette.textMuted, icon: Icons.block),
                        ],
                      ],
                    ),
                    Text(
                      employee.position,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodyMedium,
                    ),
                    const SizedBox(height: Spacing.xs),
                    Wrap(
                      spacing: Spacing.md,
                      runSpacing: 2,
                      children: [
                        _Meta(icon: Icons.badge_outlined, text: employee.code),
                        _Meta(icon: Icons.apartment_outlined, text: employee.department),
                        _Meta(icon: Icons.phone_outlined, text: employee.phone),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<EmployeeAction>(
                tooltip: 'Thao tác với ${employee.fullName}',
                icon: Icon(Icons.more_vert, color: palette.textMuted),
                onSelected: onAction,
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: EmployeeAction.edit,
                    child: Row(spacing: Spacing.md, children: [Icon(Icons.edit_outlined, size: 20), Text('Sửa')]),
                  ),
                  const PopupMenuDivider(),
                  PopupMenuItem(
                    value: EmployeeAction.delete,
                    child: Row(
                      spacing: Spacing.md,
                      children: [
                        Icon(Icons.delete_outline, size: 20, color: palette.danger),
                        Text('Xóa', style: TextStyle(color: palette.danger)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final muted = context.palette.textMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: Spacing.xs,
      children: [
        ExcludeSemantics(child: Icon(icon, size: 14, color: muted)),
        Text(text, style: context.text.bodySmall?.copyWith(color: muted)),
      ],
    );
  }
}
