import 'package:flutter/material.dart';
import 'package:unity/theme/typography/app_typography.dart';

class StatusBadge extends StatelessWidget {
  final bool isPaid;
  final String status;
  const StatusBadge({super.key, required this.isPaid, required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isPaid
            ? Colors.green.withValues(alpha: 0.1)
            : Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: AppTypography.labelMedium.copyWith(
          color: isPaid ? Colors.green : Colors.orange,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
