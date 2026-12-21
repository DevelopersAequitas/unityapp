import 'planner_milestone_detail_event.dart';

class MilestoneAchieveDateChanged extends PlannerMilestoneDetailEvent {
  final DateTime date;

  const MilestoneAchieveDateChanged(this.date);

  @override
  List<Object?> get props => [date];
}

class MilestoneAchieveAnniversaryToggled extends PlannerMilestoneDetailEvent {
  const MilestoneAchieveAnniversaryToggled();
}

class MilestoneEvidencePicked extends PlannerMilestoneDetailEvent {
  final String? path;
  final String? name;

  const MilestoneEvidencePicked(this.path, this.name);

  @override
  List<Object?> get props => [path, name];
}

class MilestoneAchieved extends PlannerMilestoneDetailEvent {
  const MilestoneAchieved();
}
