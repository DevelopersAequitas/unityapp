import 'package:equatable/equatable.dart';

abstract class PlannerMilestoneDetailEvent extends Equatable {
  const PlannerMilestoneDetailEvent();

  @override
  List<Object?> get props => [];
}

class MilestoneTaskAdded extends PlannerMilestoneDetailEvent {
  final String title;

  const MilestoneTaskAdded(this.title);

  @override
  List<Object?> get props => [title];
}

class MilestoneTaskToggled extends PlannerMilestoneDetailEvent {
  final String taskId;

  const MilestoneTaskToggled(this.taskId);

  @override
  List<Object?> get props => [taskId];
}

class MilestoneRescheduled extends PlannerMilestoneDetailEvent {
  final DateTime date;

  const MilestoneRescheduled(this.date);

  @override
  List<Object?> get props => [date];
}
