import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_choice_chips.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_picker_button.dart';
import '../../bloc/planner_goal_editor_bloc.dart';
import '../../bloc/planner_goal_editor_event.dart';
import '../../bloc/planner_goal_editor_state.dart';
import '../../utils/planner_goal_formatters.dart';

/// Weekly check-in: a weekday and a time, for example Monday at 9 am.
class PlannerGoalCheckInSection extends StatelessWidget {
  const PlannerGoalCheckInSection({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PlannerGoalEditorBloc>();
    return BlocBuilder<PlannerGoalEditorBloc, PlannerGoalEditorState>(
      buildWhen: (a, b) =>
          a.checkInWeekday != b.checkInWeekday ||
          a.checkInMinutes != b.checkInMinutes,
      builder: (context, s) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PlannerChoiceChips<int?>(
            options: const [null, 1, 2, 3, 4, 5, 6, 7],
            isSelected: (d) => d == s.checkInWeekday,
            label: (d) => d == null
                ? 'None'
                : PlannerGoalFormatters.weekday(d).substring(0, 3),
            onTap: (d) => bloc.add(
              GoalCheckInChanged(weekday: d, minutes: s.checkInMinutes),
            ),
          ),
          if (s.checkInWeekday != null) ...[
            const SizedBox(height: 8),
            PlannerPickerButton(
              icon: Icons.schedule_outlined,
              text:
                  'Every ${PlannerGoalFormatters.weekday(s.checkInWeekday!)} at ${PlannerGoalFormatters.minutes(s.checkInMinutes)}',
              onTap: () async {
                final t = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay(
                    hour: s.checkInMinutes ~/ 60,
                    minute: s.checkInMinutes % 60,
                  ),
                );
                if (t != null) {
                  bloc.add(
                    GoalCheckInChanged(
                      weekday: s.checkInWeekday,
                      minutes: t.hour * 60 + t.minute,
                    ),
                  );
                }
              },
            ),
          ],
        ],
      ),
    );
  }
}
