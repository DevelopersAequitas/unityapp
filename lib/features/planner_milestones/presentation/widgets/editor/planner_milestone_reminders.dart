import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../bloc/planner_milestone_editor_bloc.dart';
import '../../bloc/planner_milestone_editor_event.dart';
import '../../bloc/planner_milestone_editor_state.dart';
import '../../planner_milestone_formatters.dart';

/// Step 1 finished: reminders (for example one week and one day before) and
/// the optional yearly anniversary.
class PlannerMilestoneReminders extends StatelessWidget {
  const PlannerMilestoneReminders({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerMilestoneEditorBloc>();
    return BlocBuilder<PlannerMilestoneEditorBloc, PlannerMilestoneEditorState>(
      buildWhen: (a, b) =>
          a.reminderDays != b.reminderDays ||
          a.hasAnniversary != b.hasAnniversary,
      builder: (context, s) {
        return PlannerSectionCard(
          title: 'Reminders',
          icon: Icons.notifications_none_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final d in PlannerMilestoneFormatters.reminderOptions)
                    FilterChip(
                      label: Text(
                        PlannerMilestoneFormatters.reminder(d),
                        style: AppTypography.bodySmall.copyWith(
                          fontWeight: FontWeight.w500,
                          color: s.reminderDays.contains(d)
                              ? p.accent
                              : p.textSecondary,
                        ),
                      ),
                      selected: s.reminderDays.contains(d),
                      showCheckmark: false,
                      backgroundColor: p.surface,
                      selectedColor: p.accent.withValues(alpha: 0.1),
                      side: BorderSide(
                        color: s.reminderDays.contains(d) ? p.accent : p.border,
                      ),
                      shape: const StadiumBorder(),
                      onSelected: (_) => bloc.add(MilestoneReminderToggled(d)),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: s.hasAnniversary,
                onChanged: (_) => bloc.add(const MilestoneAnniversaryToggled()),
                title: Text(
                  'Remember every year',
                  style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
                ),
                subtitle: Text(
                  'Adds an anniversary after you mark it achieved.',
                  style: AppTypography.bodySmall.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
