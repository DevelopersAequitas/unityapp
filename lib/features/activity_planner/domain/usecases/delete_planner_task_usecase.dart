import '../repositories/planner_repository.dart';

class DeletePlannerTaskUseCase {
  final PlannerRepository repository;

  const DeletePlannerTaskUseCase(this.repository);

  Future<void> call(String id) => repository.deleteTask(id);
}
