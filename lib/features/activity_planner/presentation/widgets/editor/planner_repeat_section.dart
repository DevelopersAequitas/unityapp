import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/app_date_picker_dialog.dart';
import '../../../domain/entities/planner_task_details.dart';
import '../../bloc/planner_task_editor_bloc.dart';
import '../../utils/planner_formatters.dart';
import '../../utils/planner_palette.dart';
import 'planner_choice_chips.dart';
import 'planner_details_scope.dart';
import 'planner_field_label.dart';
import 'planner_interval_stepper.dart';
import 'planner_picker_button.dart';
import 'planner_repeat_pattern.dart';

/// Repeat needs a due date: the rule says how the date moves after each
/// completion.
class PlannerRepeatSection extends StatelessWidget {
  const PlannerRepeatSection({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final due = context.select<PlannerTaskEditorBloc, DateTime?>(
      (b) => b.state.dueAt,
    );
    return PlannerDetailsScope(
      changed: (a, b) => a.repeat != b.repeat,
      builder: (context, d, update) {
        final rule = d.repeat;
        final now = DateTime.now();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PlannerFieldLabel('Repeat'),
            PlannerChoiceChips<PlannerRepeatFrequency?>(
              options: const [null, ...PlannerRepeatFrequency.values],
              isSelected: (f) => f == rule?.frequency,
              label: (f) =>
                  f == null ? 'Never' : PlannerFormatters.repeatFrequency(f),
              onTap: (f) => update(
                d.copyWith(
                  repeat: () => f == null
                      ? null
                      : (rule ?? PlannerRepeatRule(frequency: f)).copyWith(
                          frequency: f,
                          weekday: () => null,
                          weekOfMonth: () => null,
                        ),
                ),
              ),
            ),
            if (rule != null) ...[
              if (due != null)
                PlannerRepeatPattern(
                  rule: rule,
                  due: due,
                  onChanged: (r) => update(d.copyWith(repeat: () => r)),
                ),
              PlannerIntervalStepper(
                interval: rule.interval,
                onChanged: (v) => update(
                  d.copyWith(repeat: () => rule.copyWith(interval: v)),
                ),
              ),
              PlannerPickerButton(
                icon: Icons.event_busy_outlined,
                text: rule.endsOn == null
                    ? 'Never ends'
                    : 'Ends ${PlannerFormatters.date(rule.endsOn!, now)}',
                onTap: () async {
                  final picked = await AppDatePickerDialog.show(
                    context,
                    initialDate: rule.endsOn ?? due ?? now,
                    firstDate: due ?? now,
                    lastDate: DateTime(now.year + 10),
                    title: 'Repeat ends',
                  );
                  if (picked != null) {
                    update(
                      d.copyWith(
                        repeat: () => rule.copyWith(endsOn: () => picked),
                      ),
                    );
                  }
                },
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  due == null
                      ? 'Add a due date so Peers knows when it repeats.'
                      : PlannerFormatters.repeat(rule, due, now),
                  style: AppTypography.bodySmall.copyWith(
                    color: due == null ? p.danger : p.textSecondary,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
