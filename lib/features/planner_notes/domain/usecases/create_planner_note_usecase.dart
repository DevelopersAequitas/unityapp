import '../entities/planner_note_entity.dart';
import '../entities/save_planner_note_params.dart';
import '../repositories/planner_notes_repository.dart';

class CreatePlannerNoteUseCase {
  final PlannerNotesRepository repository;

  const CreatePlannerNoteUseCase(this.repository);

  Future<PlannerNoteEntity> call(SavePlannerNoteParams params) {
    return repository.createNote(params);
  }
}
