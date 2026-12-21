import '../entities/planner_note_entity.dart';
import '../entities/save_planner_note_params.dart';
import '../repositories/planner_notes_repository.dart';

class UpdatePlannerNoteUseCase {
  final PlannerNotesRepository repository;

  const UpdatePlannerNoteUseCase(this.repository);

  Future<PlannerNoteEntity> call(String id, SavePlannerNoteParams params) {
    return repository.updateNote(id, params);
  }
}
