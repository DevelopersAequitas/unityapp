import '../../../planner_milestones/domain/entities/planner_milestone_entity.dart';
import '../../../planner_notes/domain/entities/planner_note_entity.dart';
import '../entities/planner_task_entity.dart';
import 'planner_reminder_scheduler.dart';

/// Turns what a member saved into the alerts that should exist on the phone.
/// Anything already in the past, done or cancelled gives no alert.
class PlannerReminderPlans {
  const PlannerReminderPlans._();

  /// The hour an all-day item or a milestone alerts, as agreed with product.
  static const int dayStartHour = 9;

  static List<PlannerReminderSlot> forTask(
    PlannerTaskEntity task,
    DateTime now,
  ) {
    final due = task.dueAt;
    if (!task.isOpen || due == null) return const [];
    final moment = task.isAllDay
        ? DateTime(due.year, due.month, due.day, dayStartHour)
        : due;
    // Largest offset first, so the earliest alert comes first.
    final offsets = {...task.reminderOffsets}.toList()
      ..sort((a, b) => b.compareTo(a));
    return [
      for (final m in offsets)
        if (moment.subtract(Duration(minutes: m)).isAfter(now))
          PlannerReminderSlot(
            at: moment.subtract(Duration(minutes: m)),
            body: offsetText(m),
          ),
    ];
  }

  static List<PlannerReminderSlot> forNote(
    PlannerNoteEntity note,
    DateTime now,
  ) {
    final at = note.extras.remindAt;
    if (at == null || !at.isAfter(now)) return const [];
    return [PlannerReminderSlot(at: at, body: 'Note reminder')];
  }

  static List<PlannerReminderSlot> forMilestone(
    PlannerMilestoneEntity milestone,
    DateTime now,
  ) {
    if (milestone.isAchieved) return const [];
    final t = milestone.targetDate;
    final days = {...milestone.reminderDays}.toList()..sort();
    final slots = <PlannerReminderSlot>[];
    for (final n in days) {
      final at = DateTime(t.year, t.month, t.day - n, dayStartHour);
      if (!at.isAfter(now)) continue;
      slots.add(
        PlannerReminderSlot(
          at: at,
          body: n == 0
              ? 'Milestone date is today'
              : 'Milestone in $n ${n == 1 ? 'day' : 'days'}',
        ),
      );
    }
    return slots;
  }

  /// "Due now", "Due in 10 minutes", "Due in 1 hour", "Due in 1 day".
  static String offsetText(int minutes) {
    if (minutes <= 0) return 'Due now';
    if (minutes % 1440 == 0) {
      final d = minutes ~/ 1440;
      return 'Due in $d ${d == 1 ? 'day' : 'days'}';
    }
    if (minutes % 60 == 0) {
      final h = minutes ~/ 60;
      return 'Due in $h ${h == 1 ? 'hour' : 'hours'}';
    }
    return 'Due in $minutes minutes';
  }
}
