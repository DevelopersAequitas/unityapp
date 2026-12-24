import 'package:flutter/cupertino.dart'
    show CupertinoDatePicker, CupertinoDatePickerMode;
import 'package:flutter/material.dart';
import 'discussion_action_style.dart';
import 'discussion_sheet.dart';

Future<DateTime?> discussionSchedule(BuildContext context, DateTime? current) {
  final now = DateTime.now();
  final initial = current != null && current.isAfter(now)
      ? current
      : now.add(const Duration(minutes: 15));
  var day = DateUtils.dateOnly(initial);
  var time = TimeOfDay.fromDateTime(initial);
  final limit = now.add(const Duration(days: 365));
  return discussionSheet<DateTime>(
    context: context,
    builder: (c) => SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Schedule GD', style: Theme.of(c).textTheme.titleLarge),
          CalendarDatePicker(
            firstDate: DateUtils.dateOnly(now),
            lastDate: day.isAfter(limit) ? day : limit,
            initialDate: day,
            onDateChanged: (v) => day = v,
          ),
          SizedBox(
            height: 160,
            child: CupertinoDatePicker(
              mode: CupertinoDatePickerMode.time,
              initialDateTime: initial,
              use24hFormat: MediaQuery.alwaysUse24HourFormatOf(c),
              onDateTimeChanged: (v) => time = TimeOfDay.fromDateTime(v),
            ),
          ),
          FilledButton(
            style: discussionActionStyle,
            onPressed: () => Navigator.pop(
              c,
              DateTime(day.year, day.month, day.day, time.hour, time.minute),
            ),
            child: const Text('Set date and time'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
        ],
      ),
    ),
  );
}
