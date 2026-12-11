import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Bảng màu ngữ nghĩa (semantic tokens) cho từng chế độ sáng/tối.
/// Phong cách: Flat Design – slate (công nghiệp) + emerald (tồn kho/tăng trưởng).
/// Mọi cặp chữ/nền đều đạt tương phản ≥ 4.5:1 (WCAG AA).
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.textPrimary,
    required this.textMuted,
    required this.brand,
    required this.onBrand,
    required this.sidebar,
    required this.sidebarText,
    required this.sidebarActive,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.purple,
  });

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color textPrimary;
  final Color textMuted;
  final Color brand;
  final Color onBrand;
  final Color sidebar;
  final Color sidebarText;
  final Color sidebarActive;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;
  final Color purple;

  static const light = AppPalette(
    background: Color(0xFFF8FAFC), // slate-50
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF1F5F9), // slate-100
    border: Color(0xFFE2E8F0), // slate-200
    textPrimary: Color(0xFF0F172A), // slate-900 – 17.9:1
    textMuted: Color(0xFF475569), // slate-600 – 7.6:1
    brand: Color(0xFF047857), // emerald-700 – chữ trắng 5.5:1
    onBrand: Color(0xFFFFFFFF),
    sidebar: Color(0xFF0F172A),
    sidebarText: Color(0xFFCBD5E1), // slate-300 trên slate-900 – 12:1
    sidebarActive: Color(0xFF34D399), // emerald-400
    success: Color(0xFF047857),
    warning: Color(0xFFB45309), // amber-700 – 5.0:1
    danger: Color(0xFFDC2626), // red-600 – 4.8:1
    info: Color(0xFF1D4ED8), // blue-700
    purple: Color(0xFF6D28D9), // violet-700
  );

  static const dark = AppPalette(
    background: Color(0xFF0B1120),
    surface: Color(0xFF151E2E),
    surfaceMuted: Color(0xFF1E293B), // slate-800
    border: Color(0xFF2B3A52),
    textPrimary: Color(0xFFF1F5F9), // slate-100
    textMuted: Color(0xFF9FB0C7), // ~7:1 trên surface
    brand: Color(0xFF34D399), // emerald-400
    onBrand: Color(0xFF022C22),
    sidebar: Color(0xFF070C17),
    sidebarText: Color(0xFFCBD5E1),
    sidebarActive: Color(0xFF34D399),
    success: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFF87171),
    info: Color(0xFF60A5FA),
    purple: Color(0xFFA78BFA),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceMuted: mix(surfaceMuted, other.surfaceMuted),
      border: mix(border, other.border),
      textPrimary: mix(textPrimary, other.textPrimary),
      textMuted: mix(textMuted, other.textMuted),
      brand: mix(brand, other.brand),
      onBrand: mix(onBrand, other.onBrand),
      sidebar: mix(sidebar, other.sidebar),
      sidebarText: mix(sidebarText, other.sidebarText),
      sidebarActive: mix(sidebarActive, other.sidebarActive),
      success: mix(success, other.success),
      warning: mix(warning, other.warning),
      danger: mix(danger, other.danger),
      info: mix(info, other.info),
      purple: mix(purple, other.purple),
    );
  }
}

extension AppThemeContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>() ?? AppPalette.light;

  TextTheme get text => Theme.of(this).textTheme;

  /// Thời lượng chuyển động – bằng 0 khi người dùng bật "giảm chuyển động".
  Duration motion(Duration normal) =>
      MediaQuery.maybeDisableAnimationsOf(this) ?? false ? Duration.zero : normal;
}

/// Token khoảng cách (nhịp 4/8dp) và bo góc dùng chung.
class Spacing {
  Spacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const double radius = 12;
  static const double radiusSm = 8;

  /// Lề ngang thích ứng theo chiều rộng.
  static double gutter(double width) => width < 600 ? 16 : 24;
}

/// Hệ số định dạng số có chữ số đều nhau (bảng, thống kê).
const tabularFigures = [FontFeature.tabularFigures()];

class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(Brightness.light, AppPalette.light);

  static ThemeData get dark => _build(Brightness.dark, AppPalette.dark);

  static ThemeData _build(Brightness brightness, AppPalette p) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF047857),
      brightness: brightness,
    ).copyWith(
      primary: p.brand,
      onPrimary: p.onBrand,
      secondary: brightness == Brightness.light ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
      error: p.danger,
      surface: p.surface,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textMuted,
      outline: p.border,
      outlineVariant: p.border,
      surfaceContainerLowest: p.surface,
      surfaceContainerLow: p.surface,
      surfaceContainer: p.surface,
      surfaceContainerHigh: p.surface,
      surfaceContainerHighest: p.surfaceMuted,
    );

    // Be Vietnam Pro: thiết kế riêng cho tiếng Việt, hiển thị dấu chuẩn.
    final base = ThemeData(brightness: brightness).textTheme;
    final textTheme = GoogleFonts.beVietnamProTextTheme(base).apply(
      bodyColor: p.textPrimary,
      displayColor: p.textPrimary,
    );

    final radius = BorderRadius.circular(Spacing.radius);
    final smallRadius = BorderRadius.circular(Spacing.radiusSm);
    OutlineInputBorder inputBorder(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: smallRadius,
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      dividerColor: p.border,
      extensions: [p],
      visualDensity: VisualDensity.standard,
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        foregroundColor: p.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        shape: Border(bottom: BorderSide(color: p.border)),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: p.border)),
      ),
      dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        labelStyle: TextStyle(color: p.textMuted),
        hintStyle: TextStyle(color: p.textMuted),
        prefixIconColor: p.textMuted,
        suffixIconColor: p.textMuted,
        border: inputBorder(p.border),
        enabledBorder: inputBorder(p.border),
        focusedBorder: inputBorder(p.brand, 2),
        errorBorder: inputBorder(p.danger),
        focusedErrorBorder: inputBorder(p.danger, 2),
        disabledBorder: inputBorder(p.border.withValues(alpha: 0.5)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: smallRadius),
          textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          foregroundColor: p.textPrimary,
          side: BorderSide(color: p.border),
          shape: RoundedRectangleBorder(borderRadius: smallRadius),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 44), foregroundColor: p.brand),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.brand,
        foregroundColor: p.onBrand,
        elevation: 2,
        highlightElevation: 4,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.brand.withValues(alpha: 0.14),
        side: BorderSide(color: p.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        labelStyle: textTheme.labelLarge?.copyWith(color: p.textPrimary),
        checkmarkColor: p.brand,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: p.surface,
          selectedBackgroundColor: p.brand.withValues(alpha: 0.14),
          selectedForegroundColor: p.brand,
          foregroundColor: p.textMuted,
          side: BorderSide(color: p.border),
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(borderRadius: smallRadius),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.brand.withValues(alpha: 0.16),
        elevation: 0,
        height: 68,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(color: states.contains(WidgetState.selected) ? p.brand : p.textMuted),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected) ? p.brand : p.textMuted,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titleTextStyle: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: smallRadius, side: BorderSide(color: p.border)),
      ),
      listTileTheme: ListTileThemeData(iconColor: p.textMuted),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: brightness == Brightness.light ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0),
          borderRadius: smallRadius,
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: brightness == Brightness.light ? Colors.white : const Color(0xFF0F172A),
        ),
        waitDuration: const Duration(milliseconds: 300),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.brand),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.onBrand : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.brand : null,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: smallRadius),
      ),
    );
  }
}
