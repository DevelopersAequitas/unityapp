import 'package:equatable/equatable.dart';
import 'planner_milestone_entity.dart';

/// The three lists in the module map: Key dates, Achievements, Anniversaries.
enum PlannerMilestoneView { keyDates, achievements, anniversaries }

class PlannerMilestonePageEntity extends Equatable {
  final List<PlannerMilestoneEntity> items;
  final int page;
  final bool hasMore;

  const PlannerMilestonePageEntity({
    this.items = const [],
    this.page = 1,
    this.hasMore = false,
  });

  @override
  List<Object?> get props => [items, page, hasMore];
}
