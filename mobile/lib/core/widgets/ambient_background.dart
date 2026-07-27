import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Soft gradient + floating orbs for a warm, premium couple-app feel.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(gradient: AppTheme.heroGradient(context)),
        ),
        IgnorePointer(
          child: CustomPaint(
            painter: _OrbPainter(isDark: isDark),
            size: Size.infinite,
          ),
        ),
        child,
      ],
    );
  }
}

class _OrbPainter extends CustomPainter {
  _OrbPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    void orb(Offset center, double radius, Color color) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
          stops: const [0.0, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    final coral = AppColors.coral.withValues(alpha: isDark ? 0.22 : 0.28);
    final peach = AppColors.peach.withValues(alpha: isDark ? 0.16 : 0.35);
    final rose = AppColors.rose.withValues(alpha: isDark ? 0.12 : 0.2);

    orb(Offset(size.width * 0.88, size.height * 0.06), size.width * 0.42, coral);
    orb(Offset(size.width * -0.08, size.height * 0.22), size.width * 0.38, peach);
    orb(Offset(size.width * 0.72, size.height * 0.78), size.width * 0.45, rose);
    orb(Offset(size.width * 0.12, size.height * 0.92), size.width * 0.28, peach.withValues(alpha: 0.5));
  }

  @override
  bool shouldRepaint(covariant _OrbPainter oldDelegate) => oldDelegate.isDark != isDark;
}
