import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../bloc/planner_capture_cubit.dart';
import '../capture/planner_capture_models.dart';
import '../utils/planner_formatters.dart';
import '../utils/planner_palette.dart';
import 'planner_capture_when.dart';
import 'planner_compact_chips.dart';

/// What was understood from the text, ready to check and change before saving.
class PlannerCaptureReview extends StatelessWidget {
  const PlannerCaptureReview({super.key});

  static const _names = {
    PlannerCaptureType.task: 'Task',
    PlannerCaptureType.note: 'Note',
    PlannerCaptureType.reminder: 'Reminder',
    PlannerCaptureType.goal: 'Goal',
    PlannerCaptureType.milestone: 'Milestone',
  };

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final cubit = context.read<PlannerCaptureCubit>();
    return BlocBuilder<PlannerCaptureCubit, PlannerCaptureState>(
      builder: (context, s) => AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        alignment: Alignment.topCenter,
        child: s.title.isEmpty
            ? const SizedBox(width: double.infinity)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),
                  Text(
                    s.isGuess
                        ? 'Not sure what this is. Pick a type, or save it as a note.'
                        : 'Saving as ${_names[s.type]!.toLowerCase()}. Change it if that is not right.',
                    style: AppTypography.bodySmall.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                  PlannerCompactChips<PlannerCaptureType>(
                    options: PlannerCaptureType.values,
                    isSelected: (t) => t == s.type,
                    label: (t) => _names[t]!,
                    onTap: cubit.typeChosen,
                  ),
                  if (s.usesDate) PlannerCaptureWhen(state: s),
                  if (s.usesPriority)
                    PlannerCompactChips<PlannerTaskPriority>(
                      options: PlannerTaskPriority.values,
                      isSelected: (o) => o == s.priority,
                      label: PlannerFormatters.priority,
                      onTap: cubit.priorityChosen,
                    ),
                ],
              ),
      ),
    );
  }
}
