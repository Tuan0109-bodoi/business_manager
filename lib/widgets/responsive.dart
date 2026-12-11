import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class Breakpoints {
  Breakpoints._();

  static const double tablet = 600;
  static const double desktop = 1100;
}

extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;

  bool get isMobile => screenWidth < Breakpoints.tablet;

  bool get isDesktop => screenWidth >= Breakpoints.desktop;
}

/// Danh sách tự động chuyển từ ListView (di động) sang lưới nhiều cột
/// (tablet/máy tính) dựa trên chiều rộng khả dụng.
class ResponsiveItemList extends StatelessWidget {
  const ResponsiveItemList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.gridItemHeight = 120,
    this.maxItemWidth = 560,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double gridItemHeight;
  final double maxItemWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Chừa khoảng trống dưới cùng để nút nổi (FAB) không che mục cuối.
        final padding = EdgeInsets.fromLTRB(Spacing.lg, Spacing.xs, Spacing.lg, 96 + MediaQuery.paddingOf(context).bottom);
        if (constraints.maxWidth < Breakpoints.tablet) {
          return ListView.separated(
            padding: padding,
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: itemCount,
            separatorBuilder: (_, _) => const SizedBox(height: Spacing.sm),
            itemBuilder: itemBuilder,
          );
        }
        return GridView.builder(
          padding: padding,
          physics: const AlwaysScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: maxItemWidth,
            mainAxisExtent: gridItemHeight,
            crossAxisSpacing: Spacing.lg,
            mainAxisSpacing: Spacing.lg,
          ),
          itemCount: itemCount,
          itemBuilder: itemBuilder,
        );
      },
    );
  }
}

/// Hiển thị các ô nhập liệu theo hàng ngang khi đủ rộng, ngược lại xếp dọc.
class ResponsiveFieldRow extends StatelessWidget {
  const ResponsiveFieldRow({super.key, required this.children, this.breakpoint = 560});

  final List<Widget> children;
  final double breakpoint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < breakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Spacing.lg,
            children: children,
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Spacing.lg,
          children: [for (final child in children) Expanded(child: child)],
        );
      },
    );
  }
}
