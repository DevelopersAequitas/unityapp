import 'package:equatable/equatable.dart';
import 'planner_task_entity.dart';

enum PlannerTaskFilter { open, completed, all }

class PlannerTaskPageEntity extends Equatable {
  final List<PlannerTaskEntity> items;
  final int page;
  final bool hasMore;

  const PlannerTaskPageEntity({
    this.items = const [],
    this.page = 1,
    this.hasMore = false,
  });

  @override
  List<Object?> get props => [items, page, hasMore];
}
