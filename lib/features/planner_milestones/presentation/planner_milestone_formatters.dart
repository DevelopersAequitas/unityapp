import '../domain/entities/planner_milestone_entity.dart';
import '../domain/entities/planner_milestone_page_entity.dart';

class PlannerMilestoneFormatters {
  const PlannerMilestoneFormatters._();

  static const List<int> reminderOptions = [0, 1, 3, 7, 14];

  static String reminder(int days) {
    if (days == 0) return 'On the day';
    if (days == 1) return '1 day before';
    if (days % 7 == 0) {
      final weeks = days ~/ 7;
      return weeks == 1 ? '1 week before' : '$weeks weeks before';
    }
    return '$days days before';
  }

  static String view(PlannerMilestoneView v) {
    switch (v) {
      case PlannerMilestoneView.keyDates:
        return 'Key dates';
      case PlannerMilestoneView.achievements:
        return 'Achievements';
      case PlannerMilestoneView.anniversaries:
        return 'Anniversaries';
    }
  }

  static String tasks(PlannerMilestoneEntity m) => m.tasks.isEmpty
      ? 'No tasks yet'
      : '${m.doneTasks} of ${m.tasks.length} tasks';

  static String emptyMessage(PlannerMilestoneView v) {
    switch (v) {
      case PlannerMilestoneView.keyDates:
        return 'No key dates yet. Add a checkpoint you are working toward.';
      case PlannerMilestoneView.achievements:
        return 'Achieved milestones appear here.';
      case PlannerMilestoneView.anniversaries:
        return 'Turn on an anniversary when you close a milestone.';
    }
  }
}
