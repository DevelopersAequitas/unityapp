import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_formatters.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/planner_check_in_entity.dart';

class PlannerCheckInRow extends StatelessWidget {
  final PlannerCheckInEntity item;

  const PlannerCheckInRow({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Icon(
            item.isAutomatic ? Icons.sync : Icons.edit_outlined,
            size: 20,
            color: p.textSecondary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.goalName ?? 'Goal',
                  style: AppTypography.bodyLarge.copyWith(
                    fontWeight: FontWeight.w500,
                    color: p.textPrimary,
                  ),
                ),
                Text(
                  [
                    PlannerFormatters.date(item.date, DateTime.now()),
                    if (item.reference != null) item.reference!,
                    if (item.note != null) item.note!,
                  ].join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            item.value == item.value.roundToDouble()
                ? item.value.round().toString()
                : item.value.toString(),
            style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
          ),
        ],
      ),
    );
  }
}
