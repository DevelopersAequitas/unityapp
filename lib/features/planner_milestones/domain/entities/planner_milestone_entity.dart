import 'package:equatable/equatable.dart';
import '../../../activity_planner/domain/entities/planner_person_entity.dart';

enum PlannerMilestoneStatus { open, achieved }

/// Finishing the tasks never confirms the outcome. A milestone stays open
/// until the member marks it achieved.
class PlannerMilestoneTaskEntity extends Equatable {
  final String id;
  final String title;
  final bool isDone;

  const PlannerMilestoneTaskEntity({
    required this.id,
    required this.title,
    this.isDone = false,
  });

  PlannerMilestoneTaskEntity copyWith({bool? isDone}) =>
      PlannerMilestoneTaskEntity(
        id: id,
        title: title,
        isDone: isDone ?? this.isDone,
      );

  @override
  List<Object?> get props => [id, title, isDone];
}

class PlannerMilestoneEntity extends Equatable {
  final String id;
  final String title;
  final DateTime targetDate;

  /// Never changes after rescheduling, so the history stays honest.
  final DateTime originalTargetDate;
  final PlannerMilestoneStatus status;
  final String? goalId;
  final String? goalName;
  final PlannerPersonEntity? person;
  final List<int> reminderDays;
  final List<PlannerMilestoneTaskEntity> tasks;
  final bool hasAnniversary;
  final DateTime? nextAnniversary;
  final DateTime? achievedOn;
  final String? evidenceUrl;
  final String? evidenceName;

  const PlannerMilestoneEntity({
    required this.id,
    required this.title,
    required this.targetDate,
    required this.originalTargetDate,
    this.status = PlannerMilestoneStatus.open,
    this.goalId,
    this.goalName,
    this.person,
    this.reminderDays = const [],
    this.tasks = const [],
    this.hasAnniversary = false,
    this.nextAnniversary,
    this.achievedOn,
    this.evidenceUrl,
    this.evidenceName,
  });

  bool get isAchieved => status == PlannerMilestoneStatus.achieved;

  bool isOverdue(DateTime now) =>
      !isAchieved &&
      targetDate.isBefore(DateTime(now.year, now.month, now.day));

  bool get wasRescheduled => targetDate != originalTargetDate;

  int get doneTasks => tasks.where((t) => t.isDone).length;

  PlannerMilestoneEntity withTasks(List<PlannerMilestoneTaskEntity> value) =>
      PlannerMilestoneEntity(
        id: id,
        title: title,
        targetDate: targetDate,
        originalTargetDate: originalTargetDate,
        status: status,
        goalId: goalId,
        goalName: goalName,
        person: person,
        reminderDays: reminderDays,
        tasks: value,
        hasAnniversary: hasAnniversary,
        nextAnniversary: nextAnniversary,
        achievedOn: achievedOn,
        evidenceUrl: evidenceUrl,
        evidenceName: evidenceName,
      );

  @override
  List<Object?> get props => [
    id,
    title,
    targetDate,
    originalTargetDate,
    status,
    goalId,
    goalName,
    person,
    reminderDays,
    tasks,
    hasAnniversary,
    nextAnniversary,
    achievedOn,
    evidenceUrl,
    evidenceName,
  ];
}
