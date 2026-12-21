import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../utils/planner_palette.dart';

class PlannerAllDayRow extends StatelessWidget {
  final bool isAllDay;
  final ValueChanged<bool> onToggle;
  final VoidCallback onClear;

  const PlannerAllDayRow({
    super.key,
    required this.isAllDay,
    required this.onToggle,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'All day',
              style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
            ),
          ),
          Switch(value: isAllDay, onChanged: onToggle),
          TextButton(
            onPressed: onClear,
            style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
            child: Text(
              'Clear',
              style: AppTypography.bodyLarge.copyWith(color: p.danger),
            ),
          ),
        ],
      ),
    );
  }
}
