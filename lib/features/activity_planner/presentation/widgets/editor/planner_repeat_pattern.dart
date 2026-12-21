import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_repeat_math.dart';
import '../../../domain/entities/planner_task_details.dart';
import '../../bloc/planner_task_editor_bloc.dart';
import '../../bloc/planner_task_editor_event.dart';
import '../../utils/planner_formatters.dart';
import '../../utils/planner_palette.dart';
import 'planner_choice_chips.dart';
import 'planner_field_label.dart';

/// Which day a weekly or monthly task lands on. Choosing a day moves the due
/// date to the next matching date, so the rule and the date never disagree.
class PlannerRepeatPattern extends StatelessWidget {
  final PlannerRepeatRule rule;
  final DateTime due;
  final ValueChanged<PlannerRepeatRule> onChanged;

  const PlannerRepeatPattern({
    super.key,
    required this.rule,
    required this.due,
    required this.onChanged,
  });

  static const _days = [1, 2, 3, 4, 5, 6, 7];
  static const _weeks = [1, 2, 3, 4, -1];

  @override
  Widget build(BuildContext context) {
    switch (rule.frequency) {
      case PlannerRepeatFrequency.weekly:
        return _column(context, 'Repeat on', [_weekdayChips(context)]);
      case PlannerRepeatFrequency.monthly:
        final byWeekday = rule.weekOfMonth != null;
        return _column(context, 'Repeat on', [
          PlannerChoiceChips<bool>(
            options: const [false, true],
            isSelected: (v) => v == byWeekday,
            label: (v) => v ? 'A weekday' : 'Day ${due.day} of the month',
            onTap: (v) => _apply(
              context,
              rule.copyWith(
                weekOfMonth: () =>
                    v ? PlannerRepeatMath.weekOfMonth(due) : null,
                weekday: () => v ? due.weekday : null,
              ),
            ),
          ),
          if (byWeekday) ...[
            const SizedBox(height: 12),
            PlannerChoiceChips<int>(
              options: _weeks,
              isSelected: (n) => n == rule.weekOfMonth,
              label: PlannerFormatters.ordinalWeek,
              onTap: (n) =>
                  _apply(context, rule.copyWith(weekOfMonth: () => n)),
            ),
            const SizedBox(height: 12),
            _weekdayChips(context),
          ],
        ]);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _weekdayChips(BuildContext context) => PlannerChoiceChips<int>(
    options: _days,
    isSelected: (d) => d == (rule.weekday ?? due.weekday),
    label: PlannerFormatters.weekdayName,
    onTap: (d) => _apply(context, rule.copyWith(weekday: () => d)),
  );

  Widget _column(BuildContext context, String title, List<Widget> kids) {
    final p = PlannerPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PlannerFieldLabel(title),
        ...kids,
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'Next: ${PlannerFormatters.fullDate(PlannerRepeatMath.align(due, rule))}',
            style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
        ),
      ],
    );
  }

  void _apply(BuildContext context, PlannerRepeatRule next) {
    final bloc = context.read<PlannerTaskEditorBloc>();
    final aligned = PlannerRepeatMath.align(due, next);
    bloc.add(PlannerEditorDueChanged(aligned, isAllDay: bloc.state.isAllDay));
    onChanged(next);
  }
}
