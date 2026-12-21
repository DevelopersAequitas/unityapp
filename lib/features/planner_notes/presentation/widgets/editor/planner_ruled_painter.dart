import 'package:flutter/material.dart';
import 'planner_note_paper.dart';

/// Notebook lines, the left margin rule, and a dot in the margin for the
/// first line of every paragraph (each Enter starts a new one).
class PlannerRuledPainter extends CustomPainter {
  final Color line;
  final Color margin;
  final Color dot;

  /// Height of one written line, already scaled by the phone's text size.
  final double lineHeight;
  final String text;
  final TextStyle textStyle;
  final StrutStyle strut;
  final TextScaler scaler;

  const PlannerRuledPainter({
    required this.line,
    required this.margin,
    required this.dot,
    required this.lineHeight,
    required this.text,
    required this.textStyle,
    required this.strut,
    required this.scaler,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rule = Paint()
      ..color = line
      ..strokeWidth = 1;
    for (var y = lineHeight * 6 / 7; y < size.height; y += lineHeight) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rule);
    }
    const ruleX = PlannerNotePaper.margin - 8;
    canvas.drawLine(
      const Offset(ruleX, 0),
      Offset(ruleX, size.height),
      Paint()
        ..color = margin
        ..strokeWidth = 1,
    );
    _paintDots(canvas, size);
  }

  void _paintDots(Canvas canvas, Size size) {
    if (text.isEmpty) return;
    final paint = Paint()..color = dot;
    final ring = Paint()
      ..color = dot.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final width = size.width - PlannerNotePaper.margin;
    var top = 0.0;
    for (final paragraph in text.split('\n')) {
      final tp = TextPainter(
        text: TextSpan(text: paragraph, style: textStyle),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        strutStyle: strut,
      )..layout(maxWidth: width);
      final lines = tp.computeLineMetrics().length.clamp(1, 1 << 20);
      // Centre on the first line of the paragraph, a little above its baseline.
      // A blank line has no measured lines, so fall back to where its
      // baseline would be.
      final metrics = tp.computeLineMetrics();
      final baseline = metrics.isEmpty
          ? lineHeight * 0.7
          : metrics.first.baseline;
      final y = top + baseline - textStyle.fontSize! * 0.32;
      const x = (PlannerNotePaper.margin - 8) / 2;
      canvas.drawCircle(Offset(x, y), 4.5, ring);
      canvas.drawCircle(Offset(x, y), 2.2, paint);
      top += lines * lineHeight;
      tp.dispose();
    }
  }

  @override
  bool shouldRepaint(PlannerRuledPainter old) =>
      old.line != line ||
      old.margin != margin ||
      old.lineHeight != lineHeight ||
      old.text != text;
}
