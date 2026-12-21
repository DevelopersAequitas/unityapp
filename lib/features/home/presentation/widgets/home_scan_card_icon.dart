import 'package:flutter/material.dart';

/// A scan frame with a card inside it: four corner brackets around a small
/// rounded card with a line across it. Drawn to match the other outline icons.
class HomeScanCardIcon extends StatelessWidget {
  final double size;
  final Color color;

  const HomeScanCardIcon({super.key, required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _ScanCardPainter(color),
    );
  }
}

class _ScanCardPainter extends CustomPainter {
  final Color color;

  const _ScanCardPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 24;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * u
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Corner brackets of the frame.
    const a = 4.0, b = 20.0, arm = 5.0;
    Path corner(double x, double y, double dx, double dy) => Path()
      ..moveTo((x + dx * arm) * u, y * u)
      ..lineTo(x * u, y * u)
      ..lineTo(x * u, (y + dy * arm) * u);
    canvas
      ..drawPath(corner(a, a, 1, 1), line)
      ..drawPath(corner(b, a, -1, 1), line)
      ..drawPath(corner(a, b, 1, -1), line)
      ..drawPath(corner(b, b, -1, -1), line);
    // The card, with a line across it.
    final card = RRect.fromRectAndRadius(
      Rect.fromLTWH(8 * u, 9 * u, 8 * u, 6 * u),
      Radius.circular(1.5 * u),
    );
    canvas
      ..drawRRect(card, line..strokeWidth = 1.6 * u)
      ..drawLine(Offset(8 * u, 12 * u), Offset(16 * u, 12 * u), line);
  }

  @override
  bool shouldRepaint(_ScanCardPainter old) => old.color != color;
}
