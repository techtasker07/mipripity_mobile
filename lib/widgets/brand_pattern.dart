import 'package:flutter/material.dart';

import '../config/theme.dart';

class BrandPatternBackground extends StatelessWidget {
  final Color color;
  final Widget? child;

  const BrandPatternBackground({
    super.key,
    this.color = AppTheme.primaryColor,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const CustomPaint(painter: BrandPatternPainter()),
          if (child != null) child!,
        ],
      ),
    );
  }
}

class BrandPatternPainter extends CustomPainter {
  const BrandPatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0xFF23C7FF).withValues(alpha: 0.12)
      ..strokeWidth = 1;
    final orbitPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final dotPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;

    final yLines = [
      size.height * 0.16,
      size.height * 0.38,
      size.height * 0.62,
      size.height * 0.82,
    ];
    for (var i = 0; i < yLines.length; i++) {
      final y = yLines[i];
      canvas.drawLine(
        Offset(-12, y),
        Offset(size.width + 18, y + (i.isEven ? 18 : -14)),
        linePaint,
      );
    }

    final points = [
      Offset(size.width * 0.18, size.height * 0.26),
      Offset(size.width * 0.43, size.height * 0.56),
      Offset(size.width * 0.72, size.height * 0.32),
      Offset(size.width * 0.88, size.height * 0.72),
    ];

    for (final point in points) {
      canvas.drawCircle(point, 2.2, dotPaint);
      canvas.drawCircle(point, 6.2, orbitPaint);
    }

    final washPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(size.width * 0.94, size.height * 0.10),
      size.shortestSide * 0.42,
      washPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
