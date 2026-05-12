import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

class ScaleUtils {
  static double scaleByHeight(BuildContext context, double value) {
    // Sizer uses percentage of screen height (0-100)
    // If the original design was based on e.g. 812px height (iPhone X)
    // we can calculate the percentage.
    // 100 * (value / 812)
    return (value / 8.12).h;
  }

  static double scaleByWidth(BuildContext context, double value) {
    // 100 * (value / 375)
    return (value / 3.75).w;
  }

  static double fontSize(BuildContext context, double value) {
    return (value / 3.75).sp;
  }
}
