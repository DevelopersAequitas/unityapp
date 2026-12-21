import 'package:equatable/equatable.dart';
import 'planner_person_entity.dart';
import 'planner_task_details.dart';

enum PlannerTaskPriority { low, medium, high }

enum PlannerTaskStatus { todo, inProgress, waiting, completed, cancelled }

class PlannerTaskEntity extends Equatable {
  final String id;
  final String title;
  final String? description;

  /// Local due date. When [isAllDay] is true only the calendar day matters.
  final DateTime? dueAt;
  final bool isAllDay;
  final PlannerTaskPriority priority;
  final PlannerTaskStatus status;

  /// Minutes before [dueAt] at which the member is alerted.
  final List<int> reminderOffsets;
  final List<PlannerPersonEntity> people;
  final DateTime? completedAt;
  final PlannerTaskDetails details;

  /// Set by the server when it knows. Null means it does not say, and the
  /// app works it out from the people and the title.
  final bool? isFollowUp;

  const PlannerTaskEntity({
    required this.id,
    required this.title,
    this.description,
    this.dueAt,
    this.isAllDay = false,
    this.priority = PlannerTaskPriority.medium,
    this.status = PlannerTaskStatus.todo,
    this.reminderOffsets = const [],
    this.people = const [],
    this.completedAt,
    this.details = const PlannerTaskDetails(),
    this.isFollowUp,
  });

  bool get isOpen =>
      status != PlannerTaskStatus.completed &&
      status != PlannerTaskStatus.cancelled;

  /// A task is overdue once its due moment has passed and it is still open.
  /// All-day tasks become overdue only after their day has ended.
  bool isOverdue(DateTime now) {
    final due = dueAt;
    if (!isOpen || due == null) return false;
    if (isAllDay) {
      final endOfDay = DateTime(due.year, due.month, due.day + 1);
      return !now.isBefore(endOfDay);
    }
    return due.isBefore(now);
  }

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    dueAt,
    isAllDay,
    priority,
    status,
    reminderOffsets,
    people,
    completedAt,
    details,
    isFollowUp,
  ];
}
