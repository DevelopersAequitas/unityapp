import 'package:flutter/material.dart';

class HighlightDefinition {
  final IconData icon;
  final String title;
  final List<Color> gradientColors;
  final VoidCallback onTap;
  final bool locked;

  const HighlightDefinition({
    required this.icon,
    required this.title,
    required this.gradientColors,
    required this.onTap,
    this.locked = false,
  });
}
