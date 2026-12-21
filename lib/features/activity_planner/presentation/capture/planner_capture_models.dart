import '../../domain/entities/planner_task_entity.dart';

enum PlannerCaptureType { task, note, goal, milestone, reminder }

/// What the capture box understood from the words typed. Nothing here is a
/// guess the member cannot see: every part is shown and can be changed.
class PlannerCaptureResult {
  final PlannerCaptureType type;

  /// True when the words or a date pointed to the type. False means the text
  /// gave no clue and the member should choose.
  final bool isSure;
  final String title;

  /// A date and time the text named, or null when it named none.
  final DateTime? when;
  final bool hasTime;
  final PlannerTaskPriority priority;

  const PlannerCaptureResult({
    required this.type,
    required this.isSure,
    required this.title,
    this.when,
    this.hasTime = false,
    this.priority = PlannerTaskPriority.medium,
  });

  static const empty = PlannerCaptureResult(
    type: PlannerCaptureType.note,
    isSure: false,
    title: '',
  );
}

/// How a capture ended. Goals and milestones need more than one line, so they
/// continue in their own editor, filled in with what was typed.
class PlannerCaptureOutcome {
  final PlannerCaptureType type;
  final String title;
  final DateTime? when;

  /// Milestone reminders, in days before.
  final List<int> reminderDays;

  /// True when the item was already saved. False means open its editor.
  final bool saved;

  const PlannerCaptureOutcome({
    required this.type,
    required this.title,
    this.when,
    this.reminderDays = const [],
    required this.saved,
  });
}

/// What the member set with the quick options under the text box: a date, a
/// reminder, a priority, and for notes a pin or meeting layout. It is carried
/// into the review sheet when the line needs a second look.
class PlannerCaptureOptions {
  final DateTime? when;
  final bool hasTime;
  final PlannerTaskPriority? priority;

  /// Task reminder, in minutes before it is due.
  final int? reminderMinutes;

  /// Milestone reminder, in days before.
  final int? reminderDays;
  final bool pinned;
  final bool meeting;

  const PlannerCaptureOptions({
    this.when,
    this.hasTime = false,
    this.priority,
    this.reminderMinutes,
    this.reminderDays,
    this.pinned = false,
    this.meeting = false,
  });

  static const none = PlannerCaptureOptions();
}
