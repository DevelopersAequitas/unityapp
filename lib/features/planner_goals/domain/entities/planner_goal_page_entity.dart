import 'package:equatable/equatable.dart';
import 'planner_goal_entity.dart';

class PlannerGoalPageEntity extends Equatable {
  final List<PlannerGoalEntity> items;
  final int page;
  final bool hasMore;

  const PlannerGoalPageEntity({
    this.items = const [],
    this.page = 1,
    this.hasMore = false,
  });

  @override
  List<Object?> get props => [items, page, hasMore];
}
