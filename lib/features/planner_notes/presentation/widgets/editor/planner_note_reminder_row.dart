import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/app_date_picker_dialog.dart';
import '../../../../activity_planner/presentation/utils/planner_formatters.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../../activity_planner/presentation/widgets/editor/planner_picker_button.dart';

/// "Remind me about this note": a date, then a time. Clear removes it.
class PlannerNoteReminderRow extends StatelessWidget {
  final DateTime? remindAt;
  final ValueChanged<DateTime?> onChanged;

  const PlannerNoteReminderRow({
    super.key,
    required this.remindAt,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final at = remindAt;
    return Row(
      children: [
        Expanded(
          child: PlannerPickerButton(
            icon: Icons.notifications_none_outlined,
            text: at == null
                ? 'Remind me'
                : '${PlannerFormatters.date(at, DateTime.now())} · ${PlannerFormatters.time(at)}',
            onTap: () => _pick(context, at),
          ),
        ),
        if (at != null)
          TextButton(
            onPressed: () => onChanged(null),
            style: TextButton.styleFrom(minimumSize: const Size(44, 48)),
            child: Text(
              'Clear',
              style: AppTypography.bodyLarge.copyWith(color: p.danger),
            ),
          ),
      ],
    );
  }

  Future<void> _pick(BuildContext context, DateTime? current) async {
    final now = DateTime.now();
    final day = await AppDatePickerDialog.show(
      context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
      title: 'Remind me on',
    );
    if (day == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      helpText: 'Remind me at',
      initialTime: TimeOfDay(
        hour: current?.hour ?? 9,
        minute: current?.minute ?? 0,
      ),
    );
    if (time == null) return;
    onChanged(DateTime(day.year, day.month, day.day, time.hour, time.minute));
  }
}
