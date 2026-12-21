import '../entities/planner_note_page_entity.dart';
import '../repositories/planner_notes_repository.dart';

class GetPlannerNotesUseCase {
  final PlannerNotesRepository repository;

  const GetPlannerNotesUseCase(this.repository);

  Future<PlannerNotePageEntity> call({
    required PlannerNoteFilter filter,
    String query = '',
    int page = 1,
  }) {
    return repository.getNotes(filter: filter, query: query, page: page);
  }
}
