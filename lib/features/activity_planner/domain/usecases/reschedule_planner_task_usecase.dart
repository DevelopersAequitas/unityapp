import '../entities/planner_task_entity.dart';
import '../repositories/planner_repository.dart';

class ReschedulePlannerTaskUseCase {
  final PlannerRepository repository;

  const ReschedulePlannerTaskUseCase(this.repository);

  Future<PlannerTaskEntity> call(
    String id,
    DateTime dueAt, {
    required bool isAllDay,
  }) => repository.rescheduleTask(id, dueAt, isAllDay: isAllDay);
}
