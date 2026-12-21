import 'package:equatable/equatable.dart';
import 'planner_person_entity.dart';
import 'planner_task_details.dart';
import 'planner_task_entity.dart';

/// Which occurrences a change to a repeating task applies to.
enum PlannerRepeatScope { thisOne, future }

/// Input for creating or editing a task. Only [title] is required.
class SavePlannerTaskParams extends Equatable {
  final String title;
  final String? description;
  final DateTime? dueAt;
  final bool isAllDay;
  final PlannerTaskPriority priority;
  final PlannerTaskStatus status;
  final List<int> reminderOffsets;
  final List<String> personIds;

  /// People from the phone or typed by hand. They have no Peers id.
  final List<PlannerPersonEntity> externalPeople;
  final PlannerTaskDetails details;
  final PlannerRepeatScope scope;

  /// Whether the task is a follow-up. Null leaves it to the server.
  final bool? isFollowUp;

  const SavePlannerTaskParams({
    required this.title,
    this.description,
    this.dueAt,
    this.isAllDay = false,
    this.priority = PlannerTaskPriority.medium,
    this.status = PlannerTaskStatus.todo,
    this.reminderOffsets = const [],
    this.personIds = const [],
    this.externalPeople = const [],
    this.details = const PlannerTaskDetails(),
    this.scope = PlannerRepeatScope.thisOne,
    this.isFollowUp,
  });

  @override
  List<Object?> get props => [
    title,
    description,
    dueAt,
    isAllDay,
    priority,
    status,
    reminderOffsets,
    personIds,
    externalPeople,
    details,
    scope,
    isFollowUp,
  ];
}
