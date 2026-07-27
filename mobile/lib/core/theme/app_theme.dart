import 'package:flutter/material.dart';

/// CoupleSync / Closer brand palette (from logo).
class AppColors {
  static const coral = Color(0xFFE85D4A);
  static const rose = Color(0xFFD6334A);
  static const peach = Color(0xFFF9A66C);
  static const cream = Color(0xFFFFF8F5);
  static const charcoal = Color(0xFF333B44);
  static const slate = Color(0xFF5C6570);
  static const surfaceDark = Color(0xFF1A1F26);
  static const cardDark = Color(0xFF242B34);
  static const glassLight = Color(0xF8FFFFFF);
  static const glassDark = Color(0xE8242B34);
}

class AppTheme {
  static ThemeData light() => _base(Brightness.light);
  static ThemeData dark() => _base(Brightness.dark);

  static TextTheme _textTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final primary = isDark ? Colors.white : AppColors.charcoal;
    final secondary = isDark ? Colors.white70 : AppColors.slate;

    return TextTheme(
      headlineLarge: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.2, color: primary),
      headlineMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, height: 1.22, color: primary),
      headlineSmall: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.25, color: primary),
      titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.3, color: primary),
      titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.35, color: primary),
      titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.35, color: primary),
      bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, height: 1.45, color: primary),
      bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, height: 1.45, color: primary),
      bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, height: 1.4, color: secondary),
      labelLarge: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, height: 1.25, color: primary),
      labelMedium: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, height: 1.2, color: secondary),
      labelSmall: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, height: 1.15, color: secondary),
    );
  }

  static ThemeData _base(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.coral,
      brightness: brightness,
      primary: AppColors.coral,
      secondary: AppColors.peach,
      surface: isDark ? AppColors.surfaceDark : AppColors.cream,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      scaffoldBackgroundColor: isDark ? AppColors.surfaceDark : AppColors.cream,
      textTheme: _textTheme(brightness),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: isDark ? Colors.white : AppColors.charcoal,
        titleTextStyle: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          height: 1.2,
          color: isDark ? Colors.white : AppColors.charcoal,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: isDark ? AppColors.cardDark : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        margin: EdgeInsets.zero,
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 0),
        minVerticalPadding: 4,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.cardDark : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outline.withValues(alpha: 0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outline.withValues(alpha: 0.25)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.coral, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: TextStyle(fontSize: 14, height: 1.2, color: scheme.onSurfaceVariant),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundColor: AppColors.coral,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, height: 1.2),
        ),
      ),
      chipTheme: ChipThemeData(
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          height: 1.2,
          color: isDark ? Colors.white : AppColors.charcoal,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStateProperty.all(
            const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.15),
          ),
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }

  static LinearGradient heroGradient(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const LinearGradient(
        colors: [Color(0xFF2A1F24), Color(0xFF1A1F26), Color(0xFF1E2420)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    }
    return const LinearGradient(
      colors: [Color(0xFFFFECE6), Color(0xFFFFF8F5), Color(0xFFFFF0E4), Color(0xFFFFE8D6)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: [0.0, 0.35, 0.7, 1.0],
    );
  }

  static LinearGradient accentGradient = const LinearGradient(
    colors: [AppColors.rose, AppColors.coral, AppColors.peach],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static BoxDecoration glassCard(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      color: isDark ? AppColors.glassDark : AppColors.glassLight,
      border: Border.all(
        color: (isDark ? Colors.white : AppColors.coral).withValues(alpha: isDark ? 0.08 : 0.12),
      ),
      boxShadow: [
        BoxShadow(
          color: AppColors.coral.withValues(alpha: isDark ? 0.08 : 0.06),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }
}
