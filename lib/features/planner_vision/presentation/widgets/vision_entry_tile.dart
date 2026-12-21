import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_side_bar_card.dart';

import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/vision_entities.dart';

class VisionEntryTile extends StatelessWidget {
  final VisionEntryEntity entry;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback? onDraftGoal;

  const VisionEntryTile({
    super.key,
    required this.entry,
    required this.onTap,
    required this.onDelete,
    this.onDraftGoal,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final timeline = entry.kind == VisionEntryKind.timeline;
    final title = timeline
        ? entry.field('period')
        : entry.field('proud_moment');
    final lines = timeline
        ? [
            entry.field('milestone'),
            entry.field('achievement'),
            entry.field('obstacle'),
          ]
        : [entry.field('lesson'), entry.field('would_change')];
    return PlannerSideBarCard(
      accent: p.accent,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.bodyLarge.copyWith(
                    fontWeight: FontWeight.w500,
                    color: p.textPrimary,
                  ),
                ),
                for (final l in lines.where((l) => l.isNotEmpty))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      l,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                if (onDraftGoal != null)
                  TextButton(
                    onPressed: onDraftGoal,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      padding: EdgeInsets.zero,
                    ),
                    child: Text(
                      'Draft a goal: ${entry.field('next_step')}',
                      style: AppTypography.bodySmall.copyWith(color: p.accent),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            tooltip: 'Delete',
            onPressed: onDelete,
            icon: Icon(Icons.delete_outline, size: 20, color: p.textSecondary),
          ),
        ],
      ),
    );
  }
}
