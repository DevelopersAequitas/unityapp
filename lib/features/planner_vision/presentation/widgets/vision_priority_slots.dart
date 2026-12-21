import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_side_bar_card.dart';

import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/vision_entities.dart';

/// The four annual slots. Filled slots open their plan.
class VisionPrioritySlots extends StatelessWidget {
  final VisionBoardEntity board;
  final ValueChanged<VisionPriorityEntity> onOpen;

  const VisionPrioritySlots({
    super.key,
    required this.board,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var slot = 1; slot <= 4; slot++)
          _slot(p, slot, board.inSlot(slot)),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${board.priorities.length} of 4 selected. Replace a priority to add another. Unselected ideas stay on the board.',
            style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
        ),
      ],
    );
  }

  Widget _slot(PlannerPalette p, int slot, VisionPriorityEntity? priority) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PlannerSideBarCard(
        accent: priority == null ? p.textDisabled : p.accent,
        onTap: priority == null ? null : () => onOpen(priority),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Text(
                '0$slot',
                style: AppTypography.bodyLarge.copyWith(color: p.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: priority == null
                    ? Text(
                        'Empty slot',
                        style: AppTypography.bodyLarge.copyWith(
                          color: p.textDisabled,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            priority.ideaTitle,
                            style: AppTypography.bodyLarge.copyWith(
                              fontWeight: FontWeight.w500,
                              color: p.textPrimary,
                            ),
                          ),
                          if (priority.firstStep.isNotEmpty)
                            Text(
                              priority.firstStep,
                              style: AppTypography.bodySmall.copyWith(
                                color: p.textSecondary,
                              ),
                            ),
                        ],
                      ),
              ),
              if (priority != null)
                Icon(Icons.chevron_right, size: 20, color: p.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
