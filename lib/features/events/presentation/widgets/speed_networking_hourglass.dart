import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_color.dart';

/// Sand runs through, the glass turns over, and it starts again. The glass and
/// its full bulb are symmetric, so the end of a turn looks exactly like the
/// start of the next pour and the loop has no jump.
class SpeedNetworkingHourglass extends StatefulWidget {
  const SpeedNetworkingHourglass({super.key});

  @override
  State<SpeedNetworkingHourglass> createState() =>
      _SpeedNetworkingHourglassState();
}

class _SpeedNetworkingHourglassState extends State<SpeedNetworkingHourglass>
    with SingleTickerProviderStateMixin {
  /// Half-way through a pour, for phones that ask for less motion.
  static const double _stillFrame = 0.4;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = _stillFrame;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(painter: _HourglassPainter(_controller)),
  );
}

/// Drawn on a 100 x 100 grid: caps at 10 and 81, neck at 50.
class _HourglassPainter extends CustomPainter {
  _HourglassPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  static const double _pourShare = 0.84;
  static const double _neck = 50;
  static const double _bulb = 31;

  static final Paint _frame = Paint()..color = AppColor.primaryBlue;
  static final Paint _glass = Paint()..color = AppColor.badgeBlueBg;
  static final Paint _sand = Paint()..color = AppColor.primaryPink;
  static final Paint _outline = Paint()
    ..color = AppColor.primaryBlue
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4
    ..strokeJoin = StrokeJoin.round;

  static final Path _body = Path()
    ..moveTo(30, 19)
    ..lineTo(30, 28)
    ..quadraticBezierTo(30, 42, 50, 50)
    ..quadraticBezierTo(30, 58, 30, 72)
    ..lineTo(30, 81)
    ..lineTo(70, 81)
    ..lineTo(70, 72)
    ..quadraticBezierTo(70, 58, 50, 50)
    ..quadraticBezierTo(70, 42, 70, 28)
    ..lineTo(70, 19)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final value = progress.value;
    final pour = math.min(value / _pourShare, 1.0);
    final turn = math.max((value - _pourShare) / (1 - _pourShare), 0.0);

    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    canvas.translate(50, 50);
    canvas.rotate(Curves.easeInOut.transform(turn) * math.pi);
    canvas.translate(-50, -50);

    canvas.drawPath(_body, _glass);
    canvas.save();
    canvas.clipPath(_body);
    _paintSand(canvas, pour);
    canvas.restore();
    canvas.drawPath(_body, _outline);
    _paintCap(canvas, 10);
    _paintCap(canvas, 81);
    canvas.restore();
  }

  void _paintCap(Canvas canvas, double top) => canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(22, top, 56, 9),
      const Radius.circular(3),
    ),
    _frame,
  );

  /// The two surfaces stay equally far from the neck, so what leaves the top is
  /// what arrives below. They move faster near the neck, where it is narrow.
  void _paintSand(Canvas canvas, double pour) {
    final distance = _bulb * math.pow(1 - pour, 0.6);
    final top = _neck - distance;
    final bottom = _neck + distance;
    final slope = 5 * math.sin(math.pi * pour);

    // The upper surface sinks in the middle; the lower one heaps up.
    canvas.drawPath(_surface(top, top + slope, _neck), _sand);
    canvas.drawPath(_surface(bottom + slope, bottom - slope, 81), _sand);
    if (pour > 0 && pour < 1) {
      canvas.drawRect(Rect.fromLTRB(48.5, _neck - 4, 51.5, bottom), _sand);
    }
  }

  /// Sand from a surface, given at the glass and in the middle, down to [base].
  Path _surface(double edge, double middle, double base) => Path()
    ..moveTo(30, edge)
    ..quadraticBezierTo(50, 2 * middle - edge, 70, edge)
    ..lineTo(70, base)
    ..lineTo(30, base)
    ..close();

  @override
  bool shouldRepaint(_HourglassPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
