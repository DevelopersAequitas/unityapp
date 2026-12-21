import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_side_bar_card.dart';

import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/vision_entities.dart';

class VisionIdeaTile extends StatelessWidget {
  final VisionEntryEntity idea;
  final VisionPriorityEntity? priority;
  final VoidCallback onEdit;
  final VoidCallback onMakePriority;
  final VoidCallback onDelete;

  const VisionIdeaTile({
    super.key,
    required this.idea,
    required this.priority,
    required this.onEdit,
    required this.onMakePriority,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return PlannerSideBarCard(
      accent: priority == null ? p.textDisabled : p.accent,
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onEdit,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    idea.field('title'),
                    style: AppTypography.bodyLarge.copyWith(
                      fontWeight: FontWeight.w500,
                      color: p.textPrimary,
                    ),
                  ),
                  if (idea.field('outcome').isNotEmpty)
                    Text(
                      idea.field('outcome'),
                      style: AppTypography.bodySmall.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                  if (priority != null)
                    Text(
                      'Priority ${priority!.slot}',
                      style: AppTypography.bodySmall.copyWith(color: p.accent),
                    ),
                ],
              ),
            ),
          ),
          if (priority == null)
            TextButton(
              onPressed: onMakePriority,
              style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
              child: Text(
                'Make priority',
                style: AppTypography.bodySmall.copyWith(color: p.accent),
              ),
            ),
          IconButton(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            tooltip: 'Delete idea',
            onPressed: onDelete,
            icon: Icon(Icons.delete_outline, size: 20, color: p.textSecondary),
          ),
        ],
      ),
    );
  }
}
