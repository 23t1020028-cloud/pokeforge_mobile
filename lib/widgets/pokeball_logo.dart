import 'package:flutter/material.dart';

/// Logo chính thức của ứng dụng PokéForge (hiển thị từ asset `assets/images/app_logo.png`,
/// có fallback sang CustomPainter nếu chạy trong môi trường test độc lập).
class PokeballLogo extends StatelessWidget {
  final double size;

  const PokeballLogo({super.key, this.size = 28});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: Image.asset(
        'assets/images/app_logo.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: _PokeballPainter()),
        ),
      ),
    );
  }
}

class _PokeballPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final strokeW = size.width * 0.08;

    final topPaint = Paint()..color = const Color(0xFFEF4444);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - strokeW / 2),
      3.14159265,
      3.14159265,
      true,
      topPaint,
    );

    final bottomPaint = Paint()..color = Colors.white;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - strokeW / 2),
      0,
      3.14159265,
      true,
      bottomPaint,
    );

    final borderPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW;

    canvas.drawCircle(center, radius - strokeW / 2, borderPaint);
    canvas.drawLine(
      Offset(strokeW / 2, center.dy),
      Offset(size.width - strokeW / 2, center.dy),
      borderPaint,
    );

    final outerBtn = radius * 0.30;
    canvas.drawCircle(
      center,
      outerBtn,
      Paint()..color = const Color(0xFF1E293B),
    );
    canvas.drawCircle(center, outerBtn * 0.62, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
