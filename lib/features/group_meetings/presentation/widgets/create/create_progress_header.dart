import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/group_meeting_draft.dart';

/// One bar per step, filled up to the current one.
class CreateProgressHeader extends StatelessWidget {
  final GroupMeetingStep step;

  const CreateProgressHeader({super.key, required this.step});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final count = GroupMeetingStep.values.length;
    return Semantics(
      label: 'Step ${step.index + 1} of $count',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Row(
          children: [
            for (final s in GroupMeetingStep.values) ...[
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  height: 4,
                  decoration: BoxDecoration(
                    color: s.index <= step.index
                        ? AppColor.primaryBlue
                        : p.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(width: 4),
            ],
            const SizedBox(width: 8),
            Text(
              '${step.index + 1} of $count',
              style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
