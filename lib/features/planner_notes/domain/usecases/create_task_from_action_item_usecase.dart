import '../../../activity_planner/domain/entities/planner_task_entity.dart';
import '../repositories/planner_notes_repository.dart';

class CreateTaskFromActionItemUseCase {
  final PlannerNotesRepository repository;

  const CreateTaskFromActionItemUseCase(this.repository);

  Future<PlannerTaskEntity> call(String noteId, String itemId) {
    return repository.createTaskFromActionItem(noteId, itemId);
  }
}
