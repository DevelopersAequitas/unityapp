import 'package:flutter/cupertino.dart'
    show CupertinoDatePicker, CupertinoDatePickerMode;
import 'package:flutter/material.dart';
import 'discussion_action_style.dart';

Future<T?> discussionSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (c) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Builder(builder: builder),
        ),
      ),
    ),
  );
}

class DiscussionChoice extends StatelessWidget {
  const DiscussionChoice({
    super.key,
    required this.title,
    required this.options,
    required this.value,
    required this.onChanged,
    this.leading,
    this.fieldDecoration,
  });
  final String title;
  final String? value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;
  final Widget? leading;
  final InputDecoration? fieldDecoration;

  @override
  Widget build(BuildContext context) {
    Future<void> open() async {
      final selected = await discussionSheet<String>(
        context: context,
        builder: (c) => ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(title, style: Theme.of(c).textTheme.titleLarge),
            ),
            for (final option in options.entries)
              ListTile(
                title: Text(option.value),
                selected: option.key == value,
                trailing: option.key == value ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(c, option.key),
              ),
          ],
        ),
      );
      if (context.mounted && selected != null) onChanged(selected);
    }

    final decoration = fieldDecoration;
    if (decoration != null) {
      return Semantics(
        button: true,
        child: InkWell(
          onTap: open,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: decoration.copyWith(
              labelText: title,
              suffixIcon: const Icon(Icons.expand_more_rounded),
            ),
            child: Text(
              options[value] ?? 'Select',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
      );
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: leading,
      title: Text(title),
      subtitle: Text(options[value] ?? 'Select'),
      trailing: const Icon(Icons.chevron_right),
      onTap: open,
    );
  }
}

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
          Text('Schedule discussion', style: Theme.of(c).textTheme.titleLarge),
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
