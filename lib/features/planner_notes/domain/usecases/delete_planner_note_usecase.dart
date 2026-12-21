import '../repositories/planner_notes_repository.dart';

class DeletePlannerNoteUseCase {
  final PlannerNotesRepository repository;

  const DeletePlannerNoteUseCase(this.repository);

  Future<void> call(String id) => repository.deleteNote(id);
}
