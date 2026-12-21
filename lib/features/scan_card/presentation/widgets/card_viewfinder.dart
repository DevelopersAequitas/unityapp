import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';

/// The frame on the camera for scanning a business card: a landscape
/// rectangle the shape of a card. The camera shows only inside it; the rest of
/// the screen is plain.
class CardViewfinder extends StatelessWidget {
  /// Width over height of a business card.
  static const double aspect = 1.6;

  /// Room kept clear at the top and bottom for the buttons and hint, so the
  /// frame never sits under them.
  final double topInset;
  final double bottomInset;

  /// The frame's shape and size. The QR scanner uses a square.
  final double shape;
  final double widthFactor;
  final double maxWidth;

  const CardViewfinder({
    super.key,
    this.topInset = 0,
    this.bottomInset = 0,
    this.shape = aspect,
    this.widthFactor = 0.86,
    this.maxWidth = 380,
  });

  /// The frame inside a view of [size]: most of the width, centred in the
  /// space left between the top and bottom insets.
  static Rect frameFor(
    Size size, {
    double topInset = 0,
    double bottomInset = 0,
    double shape = aspect,
    double widthFactor = 0.86,
    double maxWidth = 380,
  }) {
    var width = (size.width * widthFactor).clamp(0.0, maxWidth);
    final free = size.height - topInset - bottomInset;
    // On a short screen the frame shrinks rather than touch the buttons.
    if (width / shape > free) width = free * shape;
    final height = width / shape;
    return Rect.fromCenter(
      center: Offset(size.width / 2, topInset + free / 2),
      width: width,
      height: height,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => CustomPaint(
        size: Size(c.maxWidth, c.maxHeight),
        painter: _FramePainter(
          frameFor(
            Size(c.maxWidth, c.maxHeight),
            topInset: topInset,
            bottomInset: bottomInset,
            shape: shape,
            widthFactor: widthFactor,
            maxWidth: maxWidth,
          ),
        ),
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  final Rect frame;

  const _FramePainter(this.frame);

  static const double _radius = 16;
  static const double _arm = 28;

  @override
  void paint(Canvas canvas, Size size) {
    final rounded = RRect.fromRectAndRadius(
      frame,
      const Radius.circular(_radius),
    );
    // A hairline edge, and a thicker bracket in each corner.
    canvas.drawRRect(
      rounded,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColor.primaryBlue.withValues(alpha: 0.35),
    );
    final bracket = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = AppColor.primaryBlue;
    final l = frame.left, t = frame.top, r = frame.right, b = frame.bottom;
    canvas
      ..drawPath(_corner(Offset(l, t), 1, 1), bracket)
      ..drawPath(_corner(Offset(r, t), -1, 1), bracket)
      ..drawPath(_corner(Offset(l, b), 1, -1), bracket)
      ..drawPath(_corner(Offset(r, b), -1, -1), bracket);
  }

  /// One rounded corner bracket. [dx] and [dy] point into the frame.
  Path _corner(Offset at, double dx, double dy) {
    return Path()
      ..moveTo(at.dx, at.dy + dy * _arm)
      ..lineTo(at.dx, at.dy + dy * _radius)
      ..quadraticBezierTo(at.dx, at.dy, at.dx + dx * _radius, at.dy)
      ..lineTo(at.dx + dx * _arm, at.dy);
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.frame != frame;
}

/// Keeps only the part of the camera picture inside the card frame, with the
/// same rounded corners as the frame.
class CardFrameClipper extends CustomClipper<Path> {
  final Rect frame;

  const CardFrameClipper(this.frame);

  @override
  Path getClip(Size size) =>
      Path()
        ..addRRect(RRect.fromRectAndRadius(frame, const Radius.circular(16)));

  @override
  bool shouldReclip(CardFrameClipper old) => old.frame != frame;
}
