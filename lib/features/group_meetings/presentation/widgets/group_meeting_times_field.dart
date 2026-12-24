import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/group_meeting_params.dart';
import '../utils/group_meeting_format.dart';

/// The times to offer the guests.
class GroupMeetingTimesField extends StatelessWidget {
  final List<DateTime> times;
  final GroupMeetingConfig config;
  final TimeOfDay suggestedTime;
  final ValueChanged<List<DateTime>> onChanged;

  const GroupMeetingTimesField({
    super.key,
    required this.times,
    required this.config,
    this.suggestedTime = const TimeOfDay(hour: 13, minute: 0),
    required this.onChanged,
  });

  Future<void> _pick(BuildContext context, [DateTime? current]) async {
    final now = DateTime.now();
    final start = current != null && current.isAfter(now)
        ? current
        : (times.isEmpty ? now.add(const Duration(days: 1)) : times.last);
    final last = now.add(Duration(days: config.maxDaysAhead));
    final initial = start.isBefore(now)
        ? now
        : (start.isAfter(last) ? last : start);
    final day = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: last,
    );
    if (day == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: current == null && times.isEmpty
          ? suggestedTime
          : TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !context.mounted) return;
    final picked = DateTime(
      day.year,
      day.month,
      day.day,
      time.hour,
      time.minute,
    );
    if (!picked.isAfter(DateTime.now())) {
      AppSnackBar.showError(context, 'Choose a time in the future');
      return;
    }
    onChanged({...times.where((t) => t != current), picked}.toList()..sort());
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final time in times)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 20,
                  color: AppColor.primaryBlue,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => _pick(context, time),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        GroupMeetingFormat.dateTime(time),
                        style: AppTypography.bodyMedium.copyWith(
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove this time',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: p.textSecondary,
                  ),
                  onPressed: () =>
                      onChanged(times.where((t) => t != time).toList()),
                ),
              ],
            ),
          ),
        if (times.length < config.maxTimes)
          TextButton.icon(
            onPressed: () => _pick(context),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: Text(
              times.isEmpty ? 'Add date and time' : 'Add another time',
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColor.primaryBlue,
              padding: EdgeInsets.zero,
            ),
          ),
        if (times.length > 1)
          Text(
            'Your guests mark which times suit them, then you confirm one.',
            style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
      ],
    );
  }
}
