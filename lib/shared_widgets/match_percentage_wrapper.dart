import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'dart:math' as math;

class MatchPercentageWrapper extends StatelessWidget {
  final Widget child;
  final double percentage;
  final Color? color;
  final double strokeWidth;

  const MatchPercentageWrapper({
    super.key,
    required this.child,
    required this.percentage,
    this.color,
    this.strokeWidth = 2.0,
  });

  @override
  Widget build(BuildContext context) {
    if (percentage <= 0) return child;

    final activeColor = color ?? AppColor.primary;

    return CustomPaint(
      painter: _PercentagePainter(
        percentage: percentage,
        color: activeColor,
        strokeWidth: strokeWidth,
      ),
      child: Padding(padding: EdgeInsets.all(0), child: child),
    );
  }
}

class _PercentagePainter extends CustomPainter {
  final double percentage;
  final Color color;
  final double strokeWidth;

  _PercentagePainter({
    required this.percentage,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    // Decrease radius slightly to be tighter around the child
    final radius = (math.min(size.width, size.height) / 2) - 1.0;

    // Background circle (optional, very light)
    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    double sweepAngle = (percentage / 100) * 2 * math.pi;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2, // Start from top
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _PercentagePainter oldDelegate) {
    return oldDelegate.percentage != percentage ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
