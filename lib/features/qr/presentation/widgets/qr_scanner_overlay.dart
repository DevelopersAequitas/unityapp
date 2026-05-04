import 'package:flutter/material.dart';

class QrScannerOverlayShape extends ShapeBorder {
  final Color borderColor;
  final double borderWidth;
  final Color overlayColor;
  final double borderRadius;
  final double borderLength;
  final double cutOutSize;

  const QrScannerOverlayShape({
    this.borderColor = Colors.red,
    this.borderWidth = 3.0,
    this.overlayColor = const Color.fromRGBO(0, 0, 0, 80),
    this.borderRadius = 0,
    this.borderLength = 40,
    this.cutOutSize = 250,
  });

  @override
  EdgeInsetsGeometry get dimensions => const EdgeInsets.all(10.0);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(getOuterPath(rect), Offset.zero);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    Path getLeftTopPath(Rect rect) {
      return Path()
        ..moveTo(rect.left, rect.bottom)
        ..lineTo(rect.left, rect.top)
        ..lineTo(rect.right, rect.top);
    }

    return getLeftTopPath(rect)
      ..lineTo(rect.right, rect.bottom)
      ..lineTo(rect.left, rect.bottom)
      ..lineTo(rect.left, rect.top);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final width = rect.width;
    final height = rect.height;
    final borderOffset = borderWidth / 2;
    final mBorderLength = borderLength > cutOutSize / 2 + borderOffset
        ? cutOutSize / 2 + borderOffset
        : borderLength;
    final mCutOutSize = cutOutSize;

    final backgroundPaint = Paint()
      ..color = overlayColor
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth
      ..strokeCap = StrokeCap.round;

    final boxPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.fill
      ..blendMode = BlendMode.dstOut;

    final cutOutRect = Rect.fromLTWH(
      rect.left + width / 2 - mCutOutSize / 2,
      rect.top + height / 2 - mCutOutSize / 2,
      mCutOutSize,
      mCutOutSize,
    );

    canvas
      ..saveLayer(rect, backgroundPaint)
      ..drawRect(rect, backgroundPaint)
      
      // Draw corners
      // Top left
      ..drawPath(
        Path()
          ..moveTo(cutOutRect.left, cutOutRect.top + mBorderLength)
          ..lineTo(cutOutRect.left, cutOutRect.top + borderRadius)
          ..arcToPoint(Offset(cutOutRect.left + borderRadius, cutOutRect.top),
              radius: Radius.circular(borderRadius))
          ..lineTo(cutOutRect.left + mBorderLength, cutOutRect.top),
        borderPaint,
      )
      // Top right
      ..drawPath(
        Path()
          ..moveTo(cutOutRect.right - mBorderLength, cutOutRect.top)
          ..lineTo(cutOutRect.right - borderRadius, cutOutRect.top)
          ..arcToPoint(Offset(cutOutRect.right, cutOutRect.top + borderRadius),
              radius: Radius.circular(borderRadius))
          ..lineTo(cutOutRect.right, cutOutRect.top + mBorderLength),
        borderPaint,
      )
      // Bottom left
      ..drawPath(
        Path()
          ..moveTo(cutOutRect.left, cutOutRect.bottom - mBorderLength)
          ..lineTo(cutOutRect.left, cutOutRect.bottom - borderRadius)
          ..arcToPoint(Offset(cutOutRect.left + borderRadius, cutOutRect.bottom),
              radius: Radius.circular(borderRadius))
          ..lineTo(cutOutRect.left + mBorderLength, cutOutRect.bottom),
        borderPaint,
      )
      // Bottom right
      ..drawPath(
        Path()
          ..moveTo(cutOutRect.right - mBorderLength, cutOutRect.bottom)
          ..lineTo(cutOutRect.right - borderRadius, cutOutRect.bottom)
          ..arcToPoint(Offset(cutOutRect.right, cutOutRect.bottom - borderRadius),
              radius: Radius.circular(borderRadius))
          ..lineTo(cutOutRect.right, cutOutRect.bottom - mBorderLength),
        borderPaint,
      )

      ..drawRRect(
        RRect.fromRectAndRadius(cutOutRect, Radius.circular(borderRadius)),
        boxPaint,
      )
      ..restore();
  }

  @override
  ShapeBorder scale(double t) {
    return QrScannerOverlayShape(
      borderColor: borderColor,
      borderWidth: borderWidth,
      overlayColor: overlayColor,
    );
  }
}
