import '../../domain/entities/planner_task_details.dart';
import '../../domain/entities/planner_task_entity.dart';

/// Display strings for planner values. Pure formatting, no business rules.
class PlannerFormatters {
  const PlannerFormatters._();

  static const List<int> reminderOptions = [0, 10, 30, 60, 1440];

  static const _weekdays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun', //
  ];
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String date(DateTime d, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = day.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    final base =
        '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';
    return d.year == now.year ? base : '$base ${d.year}';
  }

  static String time(DateTime d) {
    final hour = d.hour == 0 ? 12 : (d.hour > 12 ? d.hour - 12 : d.hour);
    final minute = d.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${d.hour >= 12 ? 'PM' : 'AM'}';
  }

  static String due(PlannerTaskEntity task, DateTime now) {
    final due = task.dueAt;
    if (due == null) return 'No due date';
    final day = date(due, now);
    return task.isAllDay ? '$day · All day' : '$day · ${time(due)}';
  }

  static String fullDate(DateTime d) =>
      '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';

  static String reminder(int minutes) {
    if (minutes == 0) return 'At due time';
    if (minutes % 1440 == 0) return '${minutes ~/ 1440} day before';
    if (minutes % 60 == 0) return '${minutes ~/ 60} hr before';
    return '$minutes min before';
  }

  static String priority(PlannerTaskPriority p) => switch (p) {
    PlannerTaskPriority.low => 'Low',
    PlannerTaskPriority.medium => 'Medium',
    PlannerTaskPriority.high => 'High',
  };

  static String status(PlannerTaskStatus s) => switch (s) {
    PlannerTaskStatus.todo => 'To do',
    PlannerTaskStatus.inProgress => 'In progress',
    PlannerTaskStatus.waiting => 'Waiting for reply',
    PlannerTaskStatus.completed => 'Completed',
    PlannerTaskStatus.cancelled => 'Cancelled',
  };

  static String repeatFrequency(PlannerRepeatFrequency f) => switch (f) {
    PlannerRepeatFrequency.daily => 'Daily',
    PlannerRepeatFrequency.weekly => 'Weekly',
    PlannerRepeatFrequency.monthly => 'Monthly',
    PlannerRepeatFrequency.yearly => 'Yearly',
  };

  static String weekdayName(int d) => _weekdays[d - 1];

  static String ordinalWeek(int n) =>
      const {1: '1st', 2: '2nd', 3: '3rd', 4: '4th', -1: 'last'}[n] ?? '';

  /// "Weekly on Friday · Ends 12 Feb", "Every 2 weeks".
  static String repeat(PlannerRepeatRule r, DateTime? due, DateTime now) {
    const unit = {
      PlannerRepeatFrequency.daily: 'day',
      PlannerRepeatFrequency.weekly: 'week',
      PlannerRepeatFrequency.monthly: 'month',
      PlannerRepeatFrequency.yearly: 'year',
    };
    final base = r.interval == 1
        ? repeatFrequency(r.frequency)
        : 'Every ${r.interval} ${unit[r.frequency]}s';
    final wd = r.weekday ?? due?.weekday;
    var on = '';
    if (r.frequency == PlannerRepeatFrequency.weekly && wd != null) {
      on = ' on ${_weekdays[wd - 1]}';
    } else if (r.frequency == PlannerRepeatFrequency.monthly && due != null) {
      final n = r.weekOfMonth;
      on = n == null
          ? ' on day ${due.day}'
          : ' on the ${ordinalWeek(n)} ${_weekdays[(wd ?? due.weekday) - 1]}';
    }
    final end = r.endsOn == null ? '' : ' · Ends ${date(r.endsOn!, now)}';
    return '$base$on$end';
  }

  /// Short line under a task: status, subtasks, repeat, people and tags.
  static String taskMeta(PlannerTaskEntity task) {
    final d = task.details;
    final parts = <String>[
      if (task.status != PlannerTaskStatus.todo) status(task.status),
      if (d.subtasks.isNotEmpty)
        '${d.doneSubtasks}/${d.subtasks.length} subtasks',
      if (d.repeat != null) repeatFrequency(d.repeat!.frequency),
      if (task.people.isNotEmpty) task.people.map((e) => e.name).join(', '),
      if (d.tags.isNotEmpty) d.tags.map((t) => '#$t').join(' '),
    ];
    return parts.join(' · ');
  }
}
