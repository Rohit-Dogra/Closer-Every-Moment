import 'package:flutter/material.dart';

class AppTheme {
  static const _rose = Color(0xFFFF8FA3);
  static const _peach = Color(0xFFFFD6CC);
  static const _lavender = Color(0xFFB8A4FF);
  static const _deep = Color(0xFF2D1B3D);

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _lavender,
        brightness: Brightness.light,
        primary: _lavender,
        secondary: _rose,
        surface: const Color(0xFFFFF7FB),
      ),
      fontFamily: 'Roboto',
    );
    return base.copyWith(
      scaffoldBackgroundColor: const Color(0xFFFFF5F8),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: _deep,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        color: Colors.white.withValues(alpha: 0.92),
      ),
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: _peach,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
        ),
      ),
    );
  }

  static LinearGradient get heroGradient => const LinearGradient(
        colors: [Color(0xFFFFE0EC), Color(0xFFE8DEFF), Color(0xFFFFD6CC)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
}
