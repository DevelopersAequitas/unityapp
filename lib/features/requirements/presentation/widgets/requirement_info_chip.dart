import 'package:flutter/material.dart';
import 'package:unity/theme/typography/app_typography.dart';

class RequirementInfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const RequirementInfoChip({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(label, style: AppTypography.labelMedium.medium.withColor(color)),
        ],
      ),
    );
  }
}
